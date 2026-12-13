import 'dart:async';
import 'dart:convert';
import 'dart:io';

import 'package:crisp_storage/crisp_storage.dart' as shared;
import 'package:http/http.dart' as http;

import 'server_book.dart';
import 'stream_locator.dart';

export 'server_book.dart';

/// A normal Audiobookshelf user account, browsed like a folder tree:
/// `/` lists book libraries, `/<library>` its books (fetched in pages),
/// `/<library>/<item>` the book's audio files in track order.
///
/// With a username, the password logs in (`POST /login`) and the one-hour
/// access token is refreshed with the rotating refresh token, or by logging
/// in again. Without a username, the secret is an API key or legacy token
/// sent as `Authorization: Bearer`. Tokens live only in memory; the password
/// or key stays in the platform credential store with the connection.
class AudiobookshelfClient implements AppServerClient {
  static const pageSize = 100;
  static final _id = RegExp(r'^[A-Za-z0-9_-]{1,64}$');

  final Uri base;
  final String username;
  final String secret;
  final http.Client _http;
  final Duration timeout;
  String? _access;
  String? _refresh;
  bool _closed = false;

  AudiobookshelfClient({
    required Uri base,
    required this.username,
    required this.secret,
    http.Client? client,
    this.timeout = const Duration(seconds: 30),
  }) : base = base.replace(
         path: '${base.path.replaceFirst(RegExp(r'/+$'), '')}/',
       ),
       _http = client ?? http.Client();

  @override
  void close() {
    _closed = true;
    _http.close();
  }

  Uri _url(String path, [Map<String, String>? query]) => base
      .resolve(path)
      .replace(queryParameters: query?.isEmpty ?? true ? null : query);

  Future<String> _token() async {
    if (username.isEmpty) return secret;
    if (_access == null) await _login();
    return _access!;
  }

  Future<void> _login() async {
    final response = await _http
        .post(
          _url('login'),
          headers: {
            'Content-Type': 'application/json',
            'x-return-tokens': 'true',
          },
          body: jsonEncode({'username': username, 'password': secret}),
        )
        .timeout(timeout);
    if (response.statusCode == 401 || response.statusCode == 403) {
      throw const shared.RemoteException(
        'Audiobookshelf did not accept the username or password.',
      );
    }
    _check(response.statusCode);
    final user = _json(response.bodyBytes);
    final u = user is Map ? user['user'] : null;
    final token = u is Map ? (u['accessToken'] ?? u['token']) : null;
    if (token is! String || token.isEmpty) {
      throw const shared.RemoteException(
        'Audiobookshelf sent no session token. Update the server to 2.26 '
        'or later, or use an API key.',
      );
    }
    _access = token;
    _refresh = u is Map && u['refreshToken'] is String
        ? u['refreshToken'] as String
        : null;
  }

  /// Rotates the session; falls back to logging in again.
  Future<void> _renew() async {
    final refresh = _refresh;
    _access = null;
    if (refresh != null) {
      try {
        final response = await _http
            .post(_url('auth/refresh'), headers: {'x-refresh-token': refresh})
            .timeout(timeout);
        if (response.statusCode == 200) {
          final body = _json(response.bodyBytes);
          final u = body is Map ? body['user'] : null;
          if (u is Map && u['accessToken'] is String) {
            _access = u['accessToken'] as String;
            _refresh = u['refreshToken'] is String
                ? u['refreshToken'] as String
                : refresh;
            return;
          }
        }
      } on Exception {
        // Log in again below.
      }
    }
    _refresh = null;
    await _login();
  }

  Future<http.StreamedResponse> _send(
    Uri url, {
    String method = 'GET',
    Object? json,
  }) async {
    if (_closed) throw const shared.RemoteException('Connection closed.');
    for (var attempt = 0; ; attempt++) {
      final request = http.Request(method, url)
        ..headers['Authorization'] = 'Bearer ${await _token()}';
      if (json != null) {
        request
          ..headers['Content-Type'] = 'application/json'
          ..body = jsonEncode(json);
      }
      final response = await _http.send(request).timeout(timeout);
      if (response.statusCode != 401) return response;
      await response.stream.drain<void>();
      if (username.isEmpty) {
        throw const shared.RemoteException(
          'Audiobookshelf did not accept the API key. It may have been '
          'revoked or expired.',
        );
      }
      if (attempt > 0) {
        throw const shared.RemoteException(
          'Audiobookshelf ended the session. Check the account.',
        );
      }
      await _renew();
    }
  }

  Future<Object?> _getJson(String path, [Map<String, String>? query]) async {
    final response = await _send(_url(path, query));
    final bytes = await response.stream.toBytes();
    _check(response.statusCode);
    return _json(bytes);
  }

  /// The account's progress for a book item (`/<library>/<item>`), in book
  /// time; null when it has none.
  Future<({Duration position, bool finished, DateTime updated})?> progress(
    String itemPath,
  ) async {
    final parts = _segments(itemPath);
    if (parts.length != 2) throw const FormatException('Not a book path.');
    final response = await _send(_url('api/me/progress/${parts[1]}'));
    final bytes = await response.stream.toBytes();
    if (response.statusCode == 404) return null;
    _check(response.statusCode);
    final json = _json(bytes);
    if (json is! Map || json['currentTime'] is! num) return null;
    return (
      position: Duration(
        milliseconds: ((json['currentTime'] as num) * 1000).round(),
      ),
      finished: json['isFinished'] == true,
      updated: DateTime.fromMillisecondsSinceEpoch(
        (json['lastUpdate'] as num?)?.toInt() ?? 0,
      ),
    );
  }

  /// Sets the account's progress for a book item, in book time.
  Future<void> setProgress(
    String itemPath, {
    required Duration position,
    required Duration duration,
    required bool finished,
  }) async {
    final parts = _segments(itemPath);
    if (parts.length != 2) throw const FormatException('Not a book path.');
    final seconds = duration.inMilliseconds / 1000;
    final response = await _send(
      _url('api/me/progress/${parts[1]}'),
      method: 'PATCH',
      json: {
        'currentTime': position.inMilliseconds / 1000,
        'duration': seconds,
        'progress': seconds <= 0
            ? 0
            : (position.inMilliseconds / 1000 / seconds).clamp(0, 1),
        'isFinished': finished,
      },
    );
    await response.stream.drain<void>();
    _check(response.statusCode);
  }

  /// Uploads one finished listening session for the account's statistics.
  /// The server stores it by [id] and sets (does not add) its listening time,
  /// so sending the same session again never counts the time twice.
  Future<void> syncSession({
    required String id,
    required String itemPath,
    required String title,
    required String author,
    required Duration bookDuration,
    required Duration start,
    required Duration end,
    required Duration listened,
    required DateTime startedAt,
    required DateTime updatedAt,
  }) async {
    final parts = _segments(itemPath);
    if (parts.length != 2) throw const FormatException('Not a book path.');
    String two(int n) => n.toString().padLeft(2, '0');
    final day = updatedAt.toLocal();
    const days = [
      'Monday',
      'Tuesday',
      'Wednesday',
      'Thursday',
      'Friday',
      'Saturday',
      'Sunday',
    ];
    final response = await _send(
      _url('api/session/local'),
      method: 'POST',
      json: {
        'id': id,
        'libraryItemId': parts[1],
        'mediaType': 'book',
        'displayTitle': title,
        'displayAuthor': author,
        'duration': bookDuration.inMilliseconds / 1000,
        'playMethod': 3, // local
        'mediaPlayer': 'CrisperPlayer',
        'startTime': start.inMilliseconds / 1000,
        'currentTime': end.inMilliseconds / 1000,
        'timeListening': listened.inMilliseconds / 1000,
        'startedAt': startedAt.millisecondsSinceEpoch,
        'updatedAt': updatedAt.millisecondsSinceEpoch,
        'date': '${day.year}-${two(day.month)}-${two(day.day)}',
        'dayOfWeek': days[day.weekday - 1],
      },
    );
    await response.stream.drain<void>();
    _check(response.statusCode);
  }

  static void _check(int status) {
    if (status == 403) {
      throw const shared.RemoteException(
        'This Audiobookshelf account is not allowed to do that.',
      );
    }
    if (status == 404) {
      throw const shared.RemoteException('Not found on the server.');
    }
    if (status < 200 || status >= 300) {
      throw shared.RemoteException('Audiobookshelf answered HTTP $status.');
    }
  }

  static Object? _json(List<int> bytes) {
    try {
      return jsonDecode(utf8.decode(bytes, allowMalformed: true));
    } on FormatException {
      throw const shared.RemoteException(
        'Audiobookshelf sent an unreadable answer.',
      );
    }
  }

  static List<String> _segments(String path) {
    final parts = [
      for (final s in path.split('/'))
        if (s.isNotEmpty) s,
    ];
    if (parts.length > 3 || parts.any((s) => !_id.hasMatch(s))) {
      throw const FormatException('Invalid Audiobookshelf path.');
    }
    return parts;
  }

  static String _text(Object? value) =>
      value is String ? value.replaceAll(RegExp(r'\s+'), ' ').trim() : '';

  @override
  Future<List<shared.RemoteEntry>> browse(String path) async {
    final parts = _segments(path);
    switch (parts.length) {
      case 0:
        final json = await _getJson('api/libraries');
        final list = json is Map ? json['libraries'] : null;
        return [
          if (list is List)
            for (final l in list)
              if (l is Map &&
                  l['mediaType'] == 'book' &&
                  l['id'] is String &&
                  _id.hasMatch(l['id'] as String))
                shared.RemoteEntry(
                  '/${l['id']}',
                  _text(l['name']).isEmpty ? 'Library' : _text(l['name']),
                  'folder',
                ),
        ];
      case 1:
        return _books(parts[0]);
      default:
        final item = await _item(parts[1]);
        return [
          for (final f in _audioFiles(item))
            shared.RemoteEntry(
              '/${parts[0]}/${parts[1]}/${f.ino}',
              f.name,
              'file',
              size: f.size,
            ),
        ];
    }
  }

  /// Every book of a library, requested [pageSize] at a time.
  Future<List<shared.RemoteEntry>> _books(String library) async {
    final entries = <shared.RemoteEntry>[];
    for (var page = 0; page < 1000; page++) {
      final json = await _getJson('api/libraries/$library/items', {
        'limit': '$pageSize',
        'page': '$page',
        'sort': 'media.metadata.title',
        'minified': '1',
      });
      final results = json is Map ? json['results'] : null;
      if (results is! List) break;
      for (final r in results) {
        if (r is! Map || r['id'] is! String) continue;
        final id = r['id'] as String;
        if (!_id.hasMatch(id)) continue;
        final media = r['media'];
        final meta = media is Map ? media['metadata'] : null;
        final title = meta is Map ? _text(meta['title']) : '';
        final author = meta is Map ? _text(meta['authorName']) : '';
        entries.add(
          shared.RemoteEntry(
            '/$library/$id',
            [
              title.isEmpty ? 'Untitled' : title,
              if (author.isNotEmpty) author,
            ].join(' — '),
            'folder',
          ),
        );
      }
      final total = json is Map && json['total'] is int
          ? json['total'] as int
          : 0;
      if (results.length < pageSize || entries.length >= total) break;
    }
    return entries;
  }

  Future<Map> _item(String id) async {
    final json = await _getJson('api/items/$id', {'expanded': '1'});
    if (json is! Map) {
      throw const shared.RemoteException(
        'Audiobookshelf sent an unreadable answer.',
      );
    }
    return json;
  }

  @override
  Future<List<StreamTrack>> streamTracks(String path) async {
    final parts = _segments(path);
    if (parts.length < 2) throw const FormatException('Not a book path.');
    final item = await _item(parts[1]);
    return [
      for (final f in _audioFiles(item))
        (
          path: '/${parts[0]}/${parts[1]}/${f.ino}',
          name: f.name,
          duration: f.duration,
        ),
    ];
  }

  /// The original file, which the server serves with HTTP range support.
  /// Password sessions get a freshly renewed access token (valid for the
  /// server's access-token lifetime, one hour by default); an API key is
  /// used as is.
  @override
  Future<Uri> streamUrl(String trackPath) async {
    final parts = _segments(trackPath);
    if (parts.length != 3) throw const FormatException('Not a track path.');
    if (username.isNotEmpty) {
      if (_access == null) {
        await _login();
      } else {
        await _renew();
      }
    }
    return _url('api/items/${parts[1]}/file/${parts[2]}', {
      'token': await _token(),
    });
  }

  static List<({String ino, String name, int? size, Duration? duration})>
  _audioFiles(Map item) {
    final media = item['media'];
    final files = media is Map ? media['audioFiles'] : null;
    if (files is! List) return const [];
    final list =
        [
          for (final f in files)
            if (f is Map &&
                f['ino'] is String &&
                _id.hasMatch(f['ino'] as String) &&
                f['exclude'] != true &&
                f['invalid'] != true)
              f,
        ]..sort(
          (a, b) =>
              ((a['index'] as num?) ?? 0).compareTo((b['index'] as num?) ?? 0),
        );
    return [
      for (final f in list)
        (
          ino: f['ino'] as String,
          name: () {
            final meta = f['metadata'];
            final name = meta is Map ? _text(meta['filename']) : '';
            return name.isEmpty ? '${f['ino']}.mp3' : name;
          }(),
          size: f['metadata'] is Map && (f['metadata'] as Map)['size'] is int
              ? (f['metadata'] as Map)['size'] as int
              : null,
          duration: f['duration'] is num
              ? Duration(milliseconds: ((f['duration'] as num) * 1000).round())
              : null,
        ),
    ];
  }

  @override
  Future<List<shared.RemoteEntry>> tracks(String path) async =>
      (await browse(path)).where((e) => e.type == 'file').toList();

  /// Title, author and chapters of the book at `/<library>/<item>`.
  @override
  Future<ServerBook> book(String path) async {
    final parts = _segments(path);
    if (parts.length < 2) throw const FormatException('Not a book path.');
    final item = await _item(parts[1]);
    final media = item['media'];
    final meta = media is Map ? media['metadata'] : null;
    String names(Object? list) => [
      if (list is List)
        for (final a in list)
          if (a is Map && _text(a['name']).isNotEmpty) _text(a['name']),
    ].join(', ');
    final chapters = <({Duration start, Duration end, String title})>[];
    final raw = media is Map ? media['chapters'] : null;
    if (raw is List) {
      for (final c in raw) {
        if (c is! Map || c['start'] is! num || c['end'] is! num) continue;
        chapters.add((
          start: Duration(milliseconds: ((c['start'] as num) * 1000).round()),
          end: Duration(milliseconds: ((c['end'] as num) * 1000).round()),
          title: _text(c['title']).isEmpty
              ? 'Chapter ${chapters.length + 1}'
              : _text(c['title']),
        ));
      }
      chapters.sort((a, b) => a.start.compareTo(b.start));
    }
    return ServerBook(
      title: meta is Map ? _text(meta['title']) : '',
      author: meta is Map
          ? (names(meta['authors']).isNotEmpty
                ? names(meta['authors'])
                : _text(meta['authorName']))
          : '',
      chapters: chapters,
    );
  }

  /// Downloads one audio file. Accounts without the download permission get
  /// a clear refusal (the server answers 403).
  @override
  Future<void> download(
    String path,
    File output, {
    void Function(int)? onBytes,
    int limit = 64 * 1024 * 1024 * 1024,
  }) async {
    final parts = _segments(path);
    if (parts.length != 3) throw const FormatException('Not a track path.');
    final response = await _send(
      _url('api/items/${parts[1]}/file/${parts[2]}/download'),
    );
    if (response.statusCode == 403) {
      await response.stream.drain<void>();
      throw const shared.RemoteException(
        'This Audiobookshelf account may listen but not download. Ask the '
        'server admin to allow downloads for it.',
      );
    }
    if (response.statusCode != 200) {
      await response.stream.drain<void>();
      _check(response.statusCode);
    }
    final sink = output.openWrite();
    var received = 0;
    try {
      await for (final chunk in response.stream.timeout(timeout)) {
        received += chunk.length;
        if (received > limit) {
          throw const shared.RemoteException('The file is too large.');
        }
        sink.add(chunk);
        onBytes?.call(received);
      }
    } finally {
      await sink.close();
    }
  }
}
