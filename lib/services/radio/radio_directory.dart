import 'dart:async';
import 'dart:convert';
import 'dart:io';
import 'dart:math' as math;

import 'package:http/http.dart' as http;

import 'station_playlist.dart';

/// One station returned by the community directory.
class DirectoryStation {
  final String uuid;
  final String name;

  /// The resolved stream (playlists and redirects already followed by the
  /// directory), falling back to the submitted link.
  final Uri streamUrl;
  final String homepage;
  final List<String> tags;
  final String countryCode;
  final String language;
  final String codec;
  final int bitrate;
  final bool hls;

  /// The station's own logo (HTTPS), or empty. Loaded only on request.
  final String logoUrl;

  const DirectoryStation({
    required this.uuid,
    required this.name,
    required this.streamUrl,
    this.homepage = '',
    this.tags = const [],
    this.countryCode = '',
    this.language = '',
    this.codec = '',
    this.bitrate = 0,
    this.hls = false,
    this.logoUrl = '',
  });

  /// Lower-case spoken languages ("german,english" lists several).
  List<String> get languages => [
    for (final l in language.toLowerCase().split(','))
      if (l.trim().isNotEmpty) l.trim(),
  ];

  /// Keeps a logo address only when it is a plain HTTPS URL.
  static String safeLogo(String value) {
    final uri = Uri.tryParse(value.trim());
    if (uri == null ||
        uri.scheme != 'https' ||
        uri.host.isEmpty ||
        uri.userInfo.isNotEmpty ||
        value.length > 300) {
      return '';
    }
    return value.trim();
  }

  /// Returns null for rows without a usable HTTP(S) stream.
  static DirectoryStation? fromJson(Map<String, dynamic> json) {
    final uuid = json['stationuuid'];
    final name = json['name'];
    if (uuid is! String || uuid.isEmpty || name is! String) return null;
    final title = name.trim().replaceAll(RegExp(r'\s+'), ' ');
    if (title.isEmpty) return null;
    Uri? url;
    for (final candidate in [json['url_resolved'], json['url']]) {
      if (candidate is! String || candidate.trim().isEmpty) continue;
      try {
        url = StationPlaylist.parseStreamUrl(candidate);
        break;
      } on StationLinkException {
        continue;
      }
    }
    if (url == null) return null;
    String text(String key) =>
        (json[key] is String ? json[key] as String : '').trim();
    final homepage = Uri.tryParse(text('homepage'));
    return DirectoryStation(
      uuid: uuid,
      name: title,
      streamUrl: url,
      homepage:
          homepage != null &&
              (homepage.scheme == 'https' || homepage.scheme == 'http') &&
              homepage.userInfo.isEmpty
          ? homepage.toString()
          : '',
      tags: text('tags')
          .split(',')
          .map((tag) => tag.trim())
          .where((tag) => tag.isNotEmpty)
          .take(8)
          .toList(),
      countryCode: text('countrycode').toUpperCase(),
      language: text('language'),
      codec: text('codec'),
      bitrate: json['bitrate'] is int ? json['bitrate'] as int : 0,
      hls: json['hls'] == 1 || json['hls'] == true,
      logoUrl: safeLogo(text('favicon')),
    );
  }

  /// "MP3 128 kbps", "AAC", or empty.
  String get format => [
    if (codec.isNotEmpty && codec.toUpperCase() != 'UNKNOWN') codec,
    if (bitrate > 0) '$bitrate kbps',
  ].join(' ');
}

/// How browse results are ordered.
enum StationSort {
  popular('Most played'),
  name('Name'),
  bitrate('Best quality');

  final String label;
  const StationSort(this.label);
}

/// Everything the station gallery can narrow by. Empty means "all".
class StationFilter {
  final String text;
  final String? countryCode;
  final String? language;
  final String? tag;

  /// Minimum bitrate in kbps; 0 means any (stations without a reported
  /// bitrate are then included).
  final int minBitrate;
  final bool httpsOnly;
  final StationSort sort;

  const StationFilter({
    this.text = '',
    this.countryCode,
    this.language,
    this.tag,
    this.minBitrate = 0,
    this.httpsOnly = false,
    this.sort = StationSort.popular,
  });

  List<String> get words => [
    for (final w in text.trim().toLowerCase().split(RegExp(r'\s+')))
      if (w.isNotEmpty) w,
  ];

  StationFilter copyWith({
    String? text,
    String? Function()? countryCode,
    String? Function()? language,
    String? Function()? tag,
    int? minBitrate,
    bool? httpsOnly,
    StationSort? sort,
  }) => StationFilter(
    text: text ?? this.text,
    countryCode: countryCode != null ? countryCode() : this.countryCode,
    language: language != null ? language() : this.language,
    tag: tag != null ? tag() : this.tag,
    minBitrate: minBitrate ?? this.minBitrate,
    httpsOnly: httpsOnly ?? this.httpsOnly,
    sort: sort ?? this.sort,
  );

  @override
  bool operator ==(Object other) =>
      other is StationFilter &&
      other.text == text &&
      other.countryCode == countryCode &&
      other.language == language &&
      other.tag == tag &&
      other.minBitrate == minBitrate &&
      other.httpsOnly == httpsOnly &&
      other.sort == sort;

  @override
  int get hashCode => Object.hash(
    text,
    countryCode,
    language,
    tag,
    minBitrate,
    httpsOnly,
    sort,
  );
}

/// What a directory query matches on.
enum DirectoryField {
  name('Name'),
  tag('Genre or tag'),
  countryCode('Country code'),
  language('Language');

  final String label;
  const DirectoryField(this.label);
}

class RadioDirectoryException implements Exception {
  final String message;
  const RadioDirectoryException(this.message);
  @override
  String toString() => message;
}

/// Client for the community Radio Browser directory (radio-browser.info).
///
/// Follows the service's client guidance: servers are discovered through
/// `all.api.radio-browser.info` instead of hard-coding one, requests fail over
/// to the next server, the User-Agent names the app, and plays started from
/// the directory are reported through `/json/url/{stationuuid}`. Only queries
/// the listener types are sent; nothing from the library is.
class RadioDirectory {
  static const discoveryHost = 'all.api.radio-browser.info';
  static const maxResponseBytes = 4 * 1024 * 1024;
  static const pageSize = 50;

  final http.Client? _client;
  final Future<List<String>> Function() _discover;
  final FutureOr<String> Function() _userAgent;
  String? _agent;
  final Duration timeout;
  final DateTime Function() now;
  final Duration cacheFor;
  List<String>? _servers;
  final _cache = <String, (DateTime, List<DirectoryStation>)>{};

  RadioDirectory({
    this._client,
    Future<List<String>> Function()? discoverServers,
    FutureOr<String> Function()? userAgent,
    this.timeout = const Duration(seconds: 15),
    this.cacheFor = const Duration(minutes: 10),
    DateTime Function()? now,
  }) : _discover = discoverServers ?? _dnsServers,
       _userAgent = userAgent ?? (() => 'CrisperPlayer'),
       now = now ?? DateTime.now;

  /// Reverse-resolves the discovery name's addresses to server host names,
  /// in random order. The discovery name itself is the final fallback.
  static Future<List<String>> _dnsServers() async {
    final hosts = <String>{};
    try {
      final addresses = await InternetAddress.lookup(discoveryHost);
      for (final address in addresses) {
        try {
          final host = (await address.reverse()).host;
          if (host.endsWith('.api.radio-browser.info')) hosts.add(host);
        } on SocketException {
          continue;
        }
      }
    } on SocketException {
      // Fall through to the discovery name, which also serves the API.
    }
    final list = hosts.toList()..shuffle(math.Random());
    return [...list, discoveryHost];
  }

  /// Searches the directory, most-played first, hiding stations the
  /// directory's own checks found broken.
  /// The online counterpart of [RadioCatalogue.query]. Text is matched
  /// against station names by the directory.
  Future<List<DirectoryStation>> query(
    StationFilter filter, {
    int offset = 0,
  }) async {
    final text = filter.text.trim();
    if (text.length > 100) {
      throw const RadioDirectoryException('The search is too long');
    }
    return _stations({
      if (text.isNotEmpty) 'name': text,
      if (filter.countryCode != null)
        'countrycode': filter.countryCode!.toUpperCase(),
      if (filter.language != null) 'language': filter.language!,
      if (filter.tag != null) ...{'tag': filter.tag!, 'tagExact': 'true'},
      if (filter.minBitrate > 0) 'bitrateMin': '${filter.minBitrate}',
      'hidebroken': 'true',
      'order': switch (filter.sort) {
        StationSort.popular => 'clickcount',
        StationSort.name => 'name',
        StationSort.bitrate => 'bitrate',
      },
      'reverse': filter.sort == StationSort.name ? 'false' : 'true',
      'limit': '$pageSize',
      'offset': '${math.max(0, offset)}',
      if (filter.httpsOnly) 'is_https': 'true',
    });
  }

  Future<List<DirectoryStation>> search(
    String query, {
    DirectoryField field = DirectoryField.name,
    int offset = 0,
    bool httpsOnly = false,
  }) async {
    final text = query.trim();
    if (text.isEmpty) return const [];
    if (text.length > 100) {
      throw const RadioDirectoryException('The search is too long');
    }
    final parameters = <String, String>{
      switch (field) {
        DirectoryField.name => 'name',
        DirectoryField.tag => 'tag',
        DirectoryField.countryCode => 'countrycode',
        DirectoryField.language => 'language',
      }: field == DirectoryField.countryCode
          ? text.toUpperCase()
          : text,
      'hidebroken': 'true',
      'order': 'clickcount',
      'reverse': 'true',
      'limit': '$pageSize',
      'offset': '${math.max(0, offset)}',
      if (httpsOnly) 'is_https': 'true',
    };
    return _stations(parameters);
  }

  Future<List<DirectoryStation>> _stations(
    Map<String, String> parameters,
  ) async {
    final key = Uri(queryParameters: parameters).query;
    final cached = _cache[key];
    if (cached != null && now().difference(cached.$1) < cacheFor) {
      return cached.$2;
    }
    final body = await _get('/json/stations/search', parameters);
    final Object? decoded;
    try {
      decoded = jsonDecode(body);
    } on FormatException {
      throw const RadioDirectoryException(
        'The directory sent an unreadable answer',
      );
    }
    if (decoded is! List) {
      throw const RadioDirectoryException(
        'The directory sent an unreadable answer',
      );
    }
    final seen = <String>{};
    final stations = [
      for (final row in decoded)
        if (row is Map<String, dynamic>)
          if (DirectoryStation.fromJson(row) case final station?)
            if (seen.add(station.uuid)) station,
    ];
    _cache[key] = (now(), stations);
    if (_cache.length > 50) _cache.remove(_cache.keys.first);
    return stations;
  }

  /// Reports a play to the directory's popularity counter. Failures are
  /// ignored; playback never waits for this.
  Future<void> countClick(String stationUuid) async {
    if (!RegExp(r'^[0-9a-fA-F-]{8,64}$').hasMatch(stationUuid)) return;
    try {
      await _get('/json/url/$stationUuid', const {});
    } catch (_) {
      // Best effort only.
    }
  }

  Future<String> _get(String path, Map<String, String> query) async {
    final owned = _client == null;
    final client = _client ?? http.Client();
    try {
      final agent = _agent ??= await _userAgent();
      final servers = _servers ??= await _discover();
      Object? lastError;
      for (final host in servers) {
        final url = Uri.https(host, path, query.isEmpty ? null : query);
        try {
          final request = http.Request('GET', url)
            ..headers['User-Agent'] = agent
            ..headers['Accept'] = 'application/json';
          final response = await client.send(request).timeout(timeout);
          if (response.statusCode != 200) {
            unawaited(response.stream.listen(null).cancel());
            lastError = 'HTTP ${response.statusCode}';
            continue;
          }
          final bytes = <int>[];
          await for (final chunk in response.stream.timeout(timeout)) {
            bytes.addAll(chunk);
            if (bytes.length > maxResponseBytes) {
              throw const RadioDirectoryException(
                'The directory answer is too large',
              );
            }
          }
          return utf8.decode(bytes, allowMalformed: true);
        } on RadioDirectoryException {
          rethrow;
        } catch (error) {
          lastError = error;
        }
      }
      // A later call rediscovers servers in case the set changed.
      _servers = null;
      throw RadioDirectoryException(
        'The station directory is unreachable ($lastError)',
      );
    } finally {
      if (owned) client.close();
    }
  }
}
