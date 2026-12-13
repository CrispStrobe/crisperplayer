import 'dart:async';
import 'dart:convert';

import 'package:crypto/crypto.dart';
import 'package:http/http.dart' as http;

import '../server/credential_store.dart';

/// Which catalog answered a podcast search.
enum PodcastSource {
  apple('Apple Podcasts'),
  podcastIndex('Podcast Index');

  final String label;
  const PodcastSource(this.label);
}

/// One show from a directory. Episodes come from [feedUrl], the publisher's
/// own RSS feed, never from the directory.
class DirectoryPodcast {
  final String id;
  final PodcastSource source;
  final String title;
  final String author;
  final Uri feedUrl;
  final String artworkUrl;
  final List<String> genres;
  final String language;
  final String description;
  final int episodeCount;
  final bool explicit;

  /// The show's page on the directory (Apple only), for "open in".
  final String pageUrl;

  const DirectoryPodcast({
    required this.id,
    required this.source,
    required this.title,
    required this.feedUrl,
    this.author = '',
    this.artworkUrl = '',
    this.genres = const [],
    this.language = '',
    this.description = '',
    this.episodeCount = 0,
    this.explicit = false,
    this.pageUrl = '',
  });

  static Uri? _feed(Object? value) {
    if (value is! String) return null;
    final uri = Uri.tryParse(value.trim());
    if (uri == null ||
        !{'http', 'https'}.contains(uri.scheme) ||
        uri.host.isEmpty ||
        uri.userInfo.isNotEmpty) {
      return null;
    }
    return uri;
  }

  static String _https(Object? value) {
    if (value is! String) return '';
    final uri = Uri.tryParse(value.trim());
    return uri != null &&
            uri.scheme == 'https' &&
            uri.host.isNotEmpty &&
            uri.userInfo.isEmpty
        ? uri.toString()
        : '';
  }

  static String _text(Object? value) =>
      value is String ? value.replaceAll(RegExp(r'\s+'), ' ').trim() : '';

  /// An iTunes Search API result, or null without a usable feed.
  static DirectoryPodcast? fromApple(Map<String, dynamic> json) {
    final feed = _feed(json['feedUrl']);
    final title = _text(json['collectionName']);
    final id = json['collectionId'];
    if (feed == null || title.isEmpty || id is! int) return null;
    return DirectoryPodcast(
      id: '$id',
      source: PodcastSource.apple,
      title: title,
      author: _text(json['artistName']),
      feedUrl: feed,
      artworkUrl: _https(json['artworkUrl600'] ?? json['artworkUrl100']),
      genres: [
        for (final g in json['genres'] is List ? json['genres'] as List : [])
          if (g is String && g != 'Podcasts') g,
      ],
      episodeCount: json['trackCount'] is int ? json['trackCount'] as int : 0,
      explicit: json['collectionExplicitness'] == 'explicit',
      pageUrl: _https(json['collectionViewUrl']),
    );
  }

  /// A Podcast Index feed object, or null when dead or without a feed.
  static DirectoryPodcast? fromPodcastIndex(Map<String, dynamic> json) {
    final feed = _feed(json['url']);
    final title = _text(json['title']);
    final id = json['id'];
    if (feed == null || title.isEmpty || id is! int) return null;
    if (json['dead'] == 1) return null;
    final categories = json['categories'];
    return DirectoryPodcast(
      id: '$id',
      source: PodcastSource.podcastIndex,
      title: title,
      author: _text(json['author'] ?? json['ownerName']),
      feedUrl: feed,
      artworkUrl: _https(json['artwork'] ?? json['image']),
      genres: categories is Map
          ? [for (final v in categories.values) '$v']
          : const [],
      language: _text(json['language']),
      description: _text(json['description']),
      episodeCount: json['episodeCount'] is int
          ? json['episodeCount'] as int
          : 0,
      explicit: json['explicit'] == true,
    );
  }
}

class PodcastDirectoryException implements Exception {
  final String message;
  const PodcastDirectoryException(this.message);
  @override
  String toString() => message;
}

/// A listener's own Podcast Index API key. Podcast Index asks that
/// credentials stay confidential and never ship in open-source apps, so the
/// app has none of its own: each listener can register for a free key.
class PodcastIndexCredentials {
  final String key;
  final String secret;
  const PodcastIndexCredentials(this.key, this.secret);

  static const storageKey = 'crisperplayer.podcastindex';

  static Future<PodcastIndexCredentials?> load(
    ServerCredentialStore store,
  ) async {
    final raw = await store.read();
    if (raw == null || raw.isEmpty) return null;
    try {
      final map = jsonDecode(raw);
      if (map is Map && map['key'] is String && map['secret'] is String) {
        final c = PodcastIndexCredentials(map['key'], map['secret']);
        return c.key.isEmpty || c.secret.isEmpty ? null : c;
      }
    } on FormatException {
      // Treated as absent.
    }
    return null;
  }

  Future<void> save(ServerCredentialStore store) =>
      store.write(jsonEncode({'key': key.trim(), 'secret': secret.trim()}));

  /// The signed headers of one request (sha1 of key, secret and time).
  Map<String, String> headers(DateTime now) {
    final date = '${now.toUtc().millisecondsSinceEpoch ~/ 1000}';
    return {
      'X-Auth-Key': key,
      'X-Auth-Date': date,
      'Authorization': sha1.convert(utf8.encode('$key$secret$date')).toString(),
    };
  }
}

/// Searches podcast directories. Requests are serialized at least
/// [minInterval] apart and identical searches are cached for ten minutes.
/// Only the search text (and the chosen country or language) is sent.
class PodcastDirectory {
  static const pageSize = 50;
  static const maxResponseBytes = 4 * 1024 * 1024;

  final http.Client Function() clientFactory;
  final String userAgent;
  final Duration minInterval;
  final DateTime Function() now;
  final Future<void> Function(Duration) sleep;
  final Future<PodcastIndexCredentials?> Function() credentials;

  final _cache = <String, (DateTime, List<DirectoryPodcast>)>{};
  Future<void> _queue = Future.value();
  DateTime? _last;

  PodcastDirectory({
    http.Client Function()? clientFactory,
    this.userAgent = 'CrisperPlayer',
    this.minInterval = const Duration(milliseconds: 500),
    DateTime Function()? now,
    Future<void> Function(Duration)? sleep,
    Future<PodcastIndexCredentials?> Function()? credentials,
  }) : clientFactory = clientFactory ?? http.Client.new,
       now = now ?? DateTime.now,
       sleep = sleep ?? Future<void>.delayed,
       credentials = credentials ?? (() async => null);

  /// Apple Podcasts search (iTunes Search API, no key). [country] is an
  /// ISO 3166 code for the storefront, which decides ranking and coverage.
  Future<List<DirectoryPodcast>> searchApple(
    String term, {
    String country = 'US',
  }) async {
    final text = term.trim();
    if (text.isEmpty) return const [];
    _checkLength(text);
    final url = Uri.https('itunes.apple.com', '/search', {
      'term': text,
      'media': 'podcast',
      'entity': 'podcast',
      'limit': '$pageSize',
      if (RegExp(r'^[A-Za-z]{2}$').hasMatch(country))
        'country': country.toUpperCase(),
    });
    return _cached(url.toString(), () async {
      final json = await _getJson(url);
      final results = json is Map ? json['results'] : null;
      if (results is! List) throw _unreadable;
      return _distinct([
        for (final r in results)
          if (r is Map<String, dynamic>) ?DirectoryPodcast.fromApple(r),
      ]);
    });
  }

  /// Podcast Index search with the listener's own key; with no text, the
  /// trending shows (optionally in [language], e.g. "de").
  Future<List<DirectoryPodcast>> searchPodcastIndex(
    String term, {
    String language = '',
  }) async {
    final creds = await credentials();
    if (creds == null) {
      throw const PodcastDirectoryException(
        'Add your Podcast Index API key to search it',
      );
    }
    final text = term.trim();
    _checkLength(text);
    final lang = RegExp(r'^[a-z]{2}$').hasMatch(language) ? language : '';
    final url = text.isEmpty
        ? Uri.https('api.podcastindex.org', '/api/1.0/podcasts/trending', {
            'max': '$pageSize',
            if (lang.isNotEmpty) 'lang': lang,
          })
        : Uri.https('api.podcastindex.org', '/api/1.0/search/byterm', {
            'q': text,
            'max': '$pageSize',
          });
    return _cached(url.toString(), () async {
      final json = await _getJson(url, headers: creds.headers(now()));
      final feeds = json is Map ? json['feeds'] : null;
      if (feeds is! List) throw _unreadable;
      final shows = [
        for (final f in feeds)
          if (f is Map<String, dynamic>) ?DirectoryPodcast.fromPodcastIndex(f),
      ];
      return _distinct(
        lang.isEmpty || text.isEmpty
            ? shows
            : shows
                  .where((p) => p.language.toLowerCase().startsWith(lang))
                  .toList(),
      );
    });
  }

  static const _unreadable = PodcastDirectoryException(
    'The directory sent an unreadable answer',
  );

  void _checkLength(String text) {
    if (text.length > 100) {
      throw const PodcastDirectoryException('The search is too long');
    }
  }

  static List<DirectoryPodcast> _distinct(List<DirectoryPodcast> shows) {
    final seen = <String>{};
    return [
      for (final p in shows)
        if (seen.add(p.feedUrl.toString())) p,
    ];
  }

  Future<List<DirectoryPodcast>> _cached(
    String key,
    Future<List<DirectoryPodcast>> Function() fetch,
  ) async {
    final hit = _cache[key];
    if (hit != null && now().difference(hit.$1) < const Duration(minutes: 10)) {
      return hit.$2;
    }
    final result = await fetch();
    _cache[key] = (now(), result);
    if (_cache.length > 50) _cache.remove(_cache.keys.first);
    return result;
  }

  Future<Object?> _getJson(Uri url, {Map<String, String>? headers}) {
    final run = _queue.then((_) => _request(url, headers ?? const {}));
    _queue = run.then((_) {}, onError: (_) {});
    return run;
  }

  Future<Object?> _request(Uri url, Map<String, String> headers) async {
    final last = _last;
    if (last != null) {
      final wait = minInterval - now().difference(last);
      if (wait > Duration.zero) await sleep(wait);
    }
    _last = now();
    final client = clientFactory();
    try {
      final request = http.Request('GET', url)
        ..headers.addAll({'User-Agent': userAgent, ...headers});
      final response = await client
          .send(request)
          .timeout(const Duration(seconds: 20));
      if (response.statusCode == 401 || response.statusCode == 403) {
        throw const PodcastDirectoryException(
          'The directory did not accept the API key',
        );
      }
      if (response.statusCode != 200) {
        throw PodcastDirectoryException(
          'The directory answered with HTTP ${response.statusCode}',
        );
      }
      final bytes = <int>[];
      await for (final chunk in response.stream) {
        bytes.addAll(chunk);
        if (bytes.length > maxResponseBytes) throw _unreadable;
      }
      try {
        return jsonDecode(utf8.decode(bytes, allowMalformed: true));
      } on FormatException {
        throw _unreadable;
      }
    } on TimeoutException {
      throw const PodcastDirectoryException(
        'The directory did not answer in time',
      );
    } on http.ClientException catch (error) {
      throw PodcastDirectoryException(
        'Could not reach the directory: ${error.message}',
      );
    } finally {
      client.close();
    }
  }
}
