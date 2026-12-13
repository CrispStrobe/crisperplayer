import 'dart:async';
import 'dart:convert';
import 'dart:io';

import 'package:drift/drift.dart';
import 'package:http/http.dart' as http;

import '../db/app_database.dart';
import '../library_service.dart';
import '../podcast/podcast_feed.dart';
import '../transfer/direct_audio_import.dart';

class LibriVoxException implements Exception {
  final String message;
  const LibriVoxException(this.message);
  @override
  String toString() => message;
}

class LibriVoxPerson {
  final String firstName;
  final String lastName;
  final String born;
  final String died;
  const LibriVoxPerson(this.firstName, this.lastName, this.born, this.died);

  String get name => [firstName, lastName].where((s) => s.isNotEmpty).join(' ');

  static LibriVoxPerson fromJson(Map<String, dynamic> json) => LibriVoxPerson(
    '${json['first_name'] ?? ''}'.trim(),
    '${json['last_name'] ?? ''}'.trim(),
    '${json['dob'] ?? ''}'.trim(),
    '${json['dod'] ?? ''}'.trim(),
  );
}

class LibriVoxSection {
  final int number;
  final String title;
  final List<String> readers;
  final Duration duration;
  const LibriVoxSection(this.number, this.title, this.readers, this.duration);
}

/// One LibriVox project, from the catalog API with `extended=1`.
class LibriVoxBook {
  final String id;
  final String title;
  final String description;
  final String language;
  final String copyrightYear;
  final List<LibriVoxPerson> authors;
  final List<LibriVoxPerson> translators;
  final List<LibriVoxSection> sections;
  final Uri? catalogUrl;
  final Uri? rssUrl;
  final Duration duration;

  const LibriVoxBook({
    required this.id,
    required this.title,
    this.description = '',
    this.language = '',
    this.copyrightYear = '',
    this.authors = const [],
    this.translators = const [],
    this.sections = const [],
    this.catalogUrl,
    this.rssUrl,
    this.duration = Duration.zero,
  });

  String get authorNames => authors.map((a) => a.name).join(', ');

  /// Distinct readers in section order.
  List<String> get readers => {for (final s in sections) ...s.readers}.toList();

  static Uri? _https(Object? value) {
    final uri = Uri.tryParse('${value ?? ''}'.trim());
    if (uri == null ||
        !{'http', 'https'}.contains(uri.scheme) ||
        uri.host.isEmpty ||
        uri.userInfo.isNotEmpty) {
      return null;
    }
    return uri.replace(scheme: 'https');
  }

  static LibriVoxBook? fromJson(Map<String, dynamic> json) {
    final id = '${json['id'] ?? ''}'.trim();
    final title = '${json['title'] ?? ''}'.replaceAll(RegExp(r'\s+'), ' ');
    if (!RegExp(r'^\d{1,9}$').hasMatch(id) || title.trim().isEmpty) {
      return null;
    }
    List<LibriVoxPerson> people(Object? list) => [
      if (list is List)
        for (final item in list)
          if (item is Map) LibriVoxPerson.fromJson(item.cast()),
    ];
    final sections = <LibriVoxSection>[
      if (json['sections'] is List)
        for (final s in json['sections'] as List)
          if (s is Map)
            LibriVoxSection(
              int.tryParse('${s['section_number']}') ?? 0,
              '${s['title'] ?? ''}'.trim(),
              [
                if (s['readers'] is List)
                  for (final r in s['readers'] as List)
                    if (r is Map && '${r['display_name'] ?? ''}'.isNotEmpty)
                      '${r['display_name']}'.trim(),
              ],
              Duration(seconds: int.tryParse('${s['playtime']}') ?? 0),
            ),
    ]..sort((a, b) => a.number.compareTo(b.number));
    return LibriVoxBook(
      id: id,
      title: title.trim(),
      description: '${json['description'] ?? ''}'
          .replaceAll(RegExp(r'<[^>]*>'), ' ')
          .replaceAll(RegExp(r'\s+'), ' ')
          .trim(),
      language: '${json['language'] ?? ''}'.trim(),
      copyrightYear: '${json['copyright_year'] ?? ''}'.trim(),
      authors: people(json['authors']),
      translators: people(json['translators']),
      sections: sections,
      catalogUrl: _https(json['url_librivox']),
      rssUrl: _https(json['url_rss']),
      duration: Duration(
        seconds: json['totaltimesecs'] is int
            ? json['totaltimesecs'] as int
            : 0,
      ),
    );
  }
}

enum LibriVoxField {
  title('Title'),
  author('Author last name');

  final String label;
  const LibriVoxField(this.label);
}

/// The LibriVox catalog API (https://librivox.org/api/info). Requests are
/// serialized at least [minInterval] apart, a 429/503 `Retry-After` is
/// honored once, and identical searches are cached for ten minutes.
class LibriVoxClient {
  static const pageSize = 25;
  static const _base = 'https://librivox.org/api/feed/audiobooks/';

  final http.Client Function() _newClient;
  final Duration minInterval;
  final Duration timeout;
  final String userAgent;
  final Future<String> Function()? userAgentResolver;
  final DateTime Function() _now;
  final Future<void> Function(Duration) _sleep;
  final _cache = <String, (DateTime, List<LibriVoxBook>)>{};
  Future<void> _queue = Future.value();
  DateTime? _last;

  LibriVoxClient({
    http.Client Function()? clientFactory,
    this.minInterval = const Duration(seconds: 1),
    this.timeout = const Duration(seconds: 20),
    this.userAgent = 'CrisperPlayer',
    this.userAgentResolver,
    DateTime Function()? now,
    Future<void> Function(Duration)? sleep,
  }) : _newClient = clientFactory ?? http.Client.new,
       _now = now ?? DateTime.now,
       _sleep = sleep ?? Future<void>.delayed;

  /// Title search is a prefix match; author search matches the last name
  /// exactly (the API's own semantics). [language] narrows the page locally,
  /// since the API has no language filter.
  Future<List<LibriVoxBook>> search(
    String query, {
    LibriVoxField field = LibriVoxField.title,
    String language = '',
    int offset = 0,
  }) async {
    final text = query.trim();
    if (text.isEmpty) return const [];
    if (text.length > 100) {
      throw const LibriVoxException('The search is too long');
    }
    final url = Uri.parse(_base).replace(
      queryParameters: {
        field == LibriVoxField.title ? 'title' : 'author':
            field == LibriVoxField.title ? '^$text' : text,
        'format': 'json',
        'extended': '1',
        'limit': '$pageSize',
        'offset': '${offset < 0 ? 0 : offset}',
      },
    );
    final key = url.toString();
    final cached = _cache[key];
    List<LibriVoxBook> books;
    if (cached != null &&
        _now().difference(cached.$1) < const Duration(minutes: 10)) {
      books = cached.$2;
    } else {
      books = await _paced(() => _fetch(url));
      if (_cache.length >= 50) _cache.remove(_cache.keys.first);
      _cache[key] = (_now(), books);
    }
    final lang = language.trim().toLowerCase();
    return lang.isEmpty
        ? books
        : books.where((b) => b.language.toLowerCase() == lang).toList();
  }

  /// Fetches a project's RSS feed (same pacing).
  Future<String> rss(Uri url) => _paced(() async {
    final response = await _send(url);
    return utf8.decode(response, allowMalformed: true);
  });

  Future<T> _paced<T>(Future<T> Function() request) {
    final run = _queue.then((_) async {
      final last = _last;
      if (last != null) {
        final wait = minInterval - _now().difference(last);
        if (wait > Duration.zero) await _sleep(wait);
      }
      try {
        return await request();
      } finally {
        _last = _now();
      }
    });
    _queue = run.then((_) {}, onError: (_) {});
    return run;
  }

  Future<List<LibriVoxBook>> _fetch(Uri url) async {
    final body = await _send(url);
    final Object? json;
    try {
      json = jsonDecode(utf8.decode(body));
    } on FormatException {
      throw const LibriVoxException('LibriVox sent an unreadable answer');
    }
    if (json is! Map) {
      throw const LibriVoxException('LibriVox sent an unreadable answer');
    }
    // "Audiobooks could not be found" is the API's empty result.
    if (json['books'] is! List) return const [];
    return [
      for (final item in json['books'] as List)
        if (item is Map) ?LibriVoxBook.fromJson(item.cast()),
    ];
  }

  Future<List<int>> _send(Uri url, {bool retried = false}) async {
    final client = _newClient();
    try {
      final response = await client
          .send(
            http.Request('GET', url)
              ..headers['User-Agent'] =
                  await userAgentResolver?.call() ?? userAgent,
          )
          .timeout(timeout);
      if ((response.statusCode == 429 || response.statusCode == 503) &&
          !retried) {
        unawaited(response.stream.listen(null).cancel());
        final seconds =
            int.tryParse(response.headers['retry-after'] ?? '') ?? 5;
        await _sleep(Duration(seconds: seconds.clamp(1, 60)));
        return _send(url, retried: true);
      }
      if (response.statusCode != 200) {
        unawaited(response.stream.listen(null).cancel());
        throw LibriVoxException(
          'LibriVox answered with HTTP ${response.statusCode}',
        );
      }
      final bytes = <int>[];
      await for (final chunk in response.stream.timeout(timeout)) {
        bytes.addAll(chunk);
        if (bytes.length > 16 * 1024 * 1024) {
          throw const LibriVoxException('The LibriVox answer is too large');
        }
      }
      return bytes;
    } on LibriVoxException {
      rethrow;
    } on TimeoutException {
      throw const LibriVoxException('LibriVox did not answer in time');
    } catch (error) {
      throw LibriVoxException('LibriVox could not be reached: $error');
    } finally {
      client.close();
    }
  }
}

/// Imports a LibriVox project as one multi-track book: the project's RSS
/// enclosures in catalog order, downloaded through the managed offline
/// import. A project imports once; repeated or concurrent requests reuse it.
class LibriVoxImporter {
  static const source = 'librivox';

  final AppDatabase db;
  final LibraryService library;
  final LibriVoxClient client;
  final DirectAudioImport Function() _newDownload;
  final Future<Directory> Function() _staging;
  final _running = <String, Future<String>>{};
  DirectAudioImport? _active;
  bool _cancelled = false;

  LibriVoxImporter(
    this.db,
    this.library,
    this.client, {
    DirectAudioImport Function()? download,
    Future<Directory> Function()? staging,
  }) : _newDownload =
           download ??
           (() => DirectAudioImport(library, allowCrossOriginRedirects: true)),
       _staging =
           staging ??
           (() => Directory.systemTemp.createTemp('crisper-librivox-'));

  /// The book a project was imported as, if it still exists.
  Future<String?> importedBook(String id) async {
    final row =
        await (db.select(db.catalogImports)
              ..where((r) => r.source.equals(source) & r.sourceId.equals(id)))
            .getSingleOrNull();
    if (row == null) return null;
    return await db.getBook(row.bookId) == null ? null : row.bookId;
  }

  bool get isRunning => _running.isNotEmpty;

  void cancel() {
    _cancelled = true;
    _active?.cancel();
  }

  Future<String> import(
    LibriVoxBook book, {
    void Function(int section, int sections, int received, int? total)?
    onProgress,
  }) => _running[book.id] ??= _import(book, onProgress).whenComplete(() {
    // Must not return the removed future (whenComplete would await itself).
    _running.remove(book.id);
  });

  Future<String> _import(
    LibriVoxBook book,
    void Function(int section, int sections, int received, int? total)?
    onProgress,
  ) async {
    final existing = await importedBook(book.id);
    if (existing != null) return existing;
    final rss = book.rssUrl;
    if (rss == null) {
      throw const LibriVoxException('This project has no audio feed');
    }
    final feed = PodcastFeed.parse(await client.rss(rss), base: rss);
    final files = feed.episodes;
    if (files.isEmpty) {
      throw const LibriVoxException('This project has no audio files yet');
    }
    _cancelled = false;
    final stage = await _staging();
    try {
      final paths = <String>[];
      for (var i = 0; i < files.length; i++) {
        if (_cancelled) throw const LibriVoxException('Import cancelled');
        final download = _active = _newDownload();
        final label = fileLabel(i + 1, files[i].title);
        final file = await download.downloadTo(
          files[i].enclosure.replace(scheme: 'https').toString(),
          stage,
          label,
          onProgress: (received, total) =>
              onProgress?.call(i + 1, files.length, received, total),
        );
        paths.add(file.path);
      }
      _active = null;
      final bookId = await library.importFiles(
        paths,
        title: book.title,
        author: book.authorNames.isEmpty ? null : book.authorNames,
        preserveOrder: true,
      );
      if (bookId == null) {
        throw const LibriVoxException('The audio could not be imported');
      }
      await db
          .into(db.catalogImports)
          .insertOnConflictUpdate(
            CatalogImportsCompanion.insert(
              source: source,
              sourceId: book.id,
              bookId: bookId,
              catalogUrl: Value(book.catalogUrl?.toString() ?? ''),
              creditsJson: Value(
                jsonEncode({
                  'readers': book.readers,
                  'translators': [for (final t in book.translators) t.name],
                  'language': book.language,
                }),
              ),
              importedAtMs: DateTime.now().millisecondsSinceEpoch,
            ),
          );
      return bookId;
    } finally {
      _active = null;
      await stage.delete(recursive: true);
    }
  }

  /// "003 - Chapter title", safe on every file system. The number keeps
  /// catalog order; the title becomes the track/chapter name.
  static String fileLabel(int number, String title) {
    final clean = title
        .replaceAll(RegExp(r'[\\/:*?"<>|\x00-\x1f]'), ' ')
        .replaceAll(RegExp(r'\s+'), ' ')
        .trim();
    final short = clean.length > 80 ? clean.substring(0, 80).trim() : clean;
    return '${number.toString().padLeft(3, '0')}'
        '${short.isEmpty ? '' : ' - $short'}';
  }
}

/// Shown with every LibriVox title: the recordings are dedicated to the
/// public domain, but the status of the underlying text varies by country.
const libriVoxRightsNote =
    'LibriVox recordings are in the public domain in the USA. The text may '
    'still be protected elsewhere; check the copyright rules where you live.';

String libriVoxAuthorLifespan(LibriVoxPerson person) {
  if (person.born.isEmpty && person.died.isEmpty) return '';
  return '${person.born.isEmpty ? '?' : person.born}–${person.died}';
}
