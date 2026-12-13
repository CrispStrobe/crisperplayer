import 'dart:async';
import 'dart:convert';
import 'dart:io';

import 'package:crisp_storage/crisp_storage.dart' as shared;
import 'package:crypto/crypto.dart';
import 'package:http/http.dart' as http;

import 'server_book.dart';
import 'stream_locator.dart';

export 'server_book.dart';

/// A normal Jellyfin user account (CP-07), browsed by item ids: `/` lists the
/// user's book, music and folder libraries, and every deeper segment is a
/// child item, down to the audio items of a book or album.
///
/// The password signs in (`Users/AuthenticateByName`); the access token
/// stays in memory and is renewed by signing in again if the server revokes
/// it. Requests authenticate with `Authorization: MediaBrowser …, Token=`
/// and stream URLs with `ApiKey=`, the forms Jellyfin 12 accepts (it
/// rejects the older `X-Emby-Token` header and `api_key` parameter).
/// Streams are the original files (`static=true`), so seeking works on the
/// real bytes. Downloads follow the account's download permission.
class JellyfinClient implements AppServerClient {
  static const pageSize = 200;
  static const maxItems = 10000;
  static final _id = RegExp(r'^[A-Fa-f0-9]{32}$');

  /// Library kinds that can hold audio; video and photo libraries are hidden.
  static const _audioLibraries = {'books', 'music', 'audiobooks', 'mixed'};

  final Uri base;
  final String username;
  final String secret;
  final http.Client _http;
  final Duration timeout;
  final String _device;
  String? _token;
  String? _userId;
  bool _closed = false;

  JellyfinClient({
    required Uri base,
    required this.username,
    required this.secret,
    http.Client? client,
    this.timeout = const Duration(seconds: 30),
  }) : base = base.replace(
         path: '${base.path.replaceFirst(RegExp(r'/+$'), '')}/',
       ),
       // One stable device per server account, so sign-ins replace each
       // other in the server's device list instead of piling up.
       _device = sha256
           .convert(utf8.encode('crisperplayer:$base:$username'))
           .toString()
           .substring(0, 32),
       _http = client ?? http.Client();

  @override
  void close() {
    _closed = true;
    _http.close();
  }

  String _authorization([String? token]) =>
      'MediaBrowser Client="CrisperPlayer", Device="CrisperPlayer", '
      'DeviceId="$_device", Version="1"'
      '${token == null ? '' : ', Token="$token"'}';

  Uri _url(String path, [Map<String, String>? query]) => base
      .resolve(path)
      .replace(queryParameters: query?.isEmpty ?? true ? null : query);

  Future<void> _login() async {
    if (_closed) throw const shared.RemoteException('Connection closed.');
    if (username.isEmpty) {
      throw const shared.RemoteException(
        'Enter the Jellyfin username and password.',
      );
    }
    final response = await _http
        .post(
          _url('Users/AuthenticateByName'),
          headers: {
            'Content-Type': 'application/json',
            'Authorization': _authorization(),
          },
          body: jsonEncode({'Username': username, 'Pw': secret}),
        )
        .timeout(timeout);
    if (response.statusCode == 401 || response.statusCode == 403) {
      throw const shared.RemoteException(
        'Jellyfin did not accept the username or password.',
      );
    }
    _check(response.statusCode);
    final body = _json(response.bodyBytes);
    final token = body is Map ? body['AccessToken'] : null;
    final user = body is Map ? body['User'] : null;
    final id = user is Map ? user['Id'] : null;
    if (token is! String || token.isEmpty || id is! String) {
      throw const shared.RemoteException(
        'Jellyfin sent no session. Check the server address.',
      );
    }
    _token = token;
    _userId = id;
  }

  Future<String> _session() async {
    if (_token == null) await _login();
    return _token!;
  }

  Future<http.StreamedResponse> _send(
    Uri Function() url, {
    String method = 'GET',
    Object? json,
  }) async {
    if (_closed) throw const shared.RemoteException('Connection closed.');
    for (var attempt = 0; ; attempt++) {
      final token = await _session();
      final request = http.Request(method, url())
        ..headers['Authorization'] = _authorization(token);
      if (json != null) {
        request
          ..headers['Content-Type'] = 'application/json'
          ..body = jsonEncode(json);
      }
      final response = await _http.send(request).timeout(timeout);
      if (response.statusCode != 401) return response;
      await response.stream.drain<void>();
      if (attempt > 0) {
        throw const shared.RemoteException(
          'Jellyfin ended the session. Check the account.',
        );
      }
      // Revoked (signed out from the server's device list): sign in again.
      _token = null;
    }
  }

  Future<Object?> _getJson(String path, [Map<String, String>? query]) async {
    final response = await _send(
      () => _url(path, {...?query, 'userId': ?_userId}),
    );
    final bytes = await response.stream.toBytes();
    _check(response.statusCode);
    return _json(bytes);
  }

  static Object? _json(List<int> bytes) {
    try {
      return jsonDecode(utf8.decode(bytes, allowMalformed: true));
    } on FormatException {
      throw const shared.RemoteException('Jellyfin sent an unreadable answer.');
    }
  }

  static void _check(int status) {
    if (status == 404) {
      throw const shared.RemoteException('Not found on the Jellyfin server.');
    }
    if (status != 200 && status != 204) {
      throw shared.RemoteException('Jellyfin answered HTTP $status.');
    }
  }

  static List<String> _segments(String path) {
    final parts = [
      for (final s in path.split('/'))
        if (s.isNotEmpty) s,
    ];
    if (parts.length > 12 || parts.any((s) => !_id.hasMatch(s))) {
      throw const FormatException('Invalid Jellyfin path.');
    }
    return parts;
  }

  static String _text(Object? value) =>
      value == null ? '' : '$value'.replaceAll(RegExp(r'\s+'), ' ').trim();

  static List<Map> _items(Object? body) {
    final items = body is Map ? body['Items'] : null;
    return items is List
        ? [
            for (final i in items)
              if (i is Map) i,
          ]
        : const [];
  }

  /// All children of [parent], in disc/track order, fetched in pages.
  Future<List<Map>> _children(String parent) async {
    final all = <Map>[];
    while (all.length < maxItems) {
      final body = await _getJson('Items', {
        'parentId': parent,
        'sortBy': 'ParentIndexNumber,IndexNumber,SortName',
        'fields': 'MediaSources',
        'enableUserData': 'true',
        'startIndex': '${all.length}',
        'limit': '$pageSize',
      });
      final page = _items(body);
      all.addAll(page);
      final total = body is Map && body['TotalRecordCount'] is int
          ? body['TotalRecordCount'] as int
          : all.length;
      if (page.isEmpty || all.length >= total) break;
    }
    return all;
  }

  static bool _isAudio(Map item) =>
      item['MediaType'] == 'Audio' && item['IsFolder'] != true;

  static String _fileName(Map item) {
    final sources = item['MediaSources'];
    final container = sources is List && sources.isNotEmpty
        ? _text((sources.first as Map)['Container']).toLowerCase()
        : '';
    final suffix = RegExp(r'^[a-z0-9]{1,5}$').hasMatch(container)
        ? container
        : 'mp3';
    final title = _text(item['Name']).isEmpty
        ? _text(item['Id'])
        : _text(item['Name']).replaceAll(RegExp(r'[/\\]'), '-');
    final number = item['IndexNumber'];
    final track = number is num
        ? '${number.toInt().toString().padLeft(2, '0')} '
        : '';
    return '$track$title.$suffix';
  }

  static int? _size(Map item) {
    final sources = item['MediaSources'];
    if (sources is! List || sources.isEmpty) return null;
    final size = (sources.first as Map)['Size'];
    return size is int ? size : null;
  }

  @override
  Future<List<shared.RemoteEntry>> browse(String path) async {
    final parts = _segments(path);
    if (_userId == null) await _login();
    if (parts.isEmpty) {
      final views = _items(await _getJson('UserViews'));
      return [
        for (final v in views)
          if (_id.hasMatch(_text(v['Id'])) &&
              (v['CollectionType'] == null ||
                  _audioLibraries.contains(v['CollectionType'])))
            shared.RemoteEntry(
              '/${_text(v['Id'])}',
              _text(v['Name']).isEmpty ? 'Library' : _text(v['Name']),
              'folder',
            ),
      ];
    }
    final prefix = '/${parts.join('/')}';
    return [
      for (final item in await _children(parts.last))
        if (_id.hasMatch(_text(item['Id'])))
          if (item['IsFolder'] == true)
            shared.RemoteEntry(
              '$prefix/${_text(item['Id'])}',
              _text(item['Name']).isEmpty ? 'Untitled' : _text(item['Name']),
              'folder',
            )
          else if (_isAudio(item))
            shared.RemoteEntry(
              '$prefix/${_text(item['Id'])}',
              _fileName(item),
              'file',
              size: _size(item),
            ),
    ];
  }

  @override
  Future<List<shared.RemoteEntry>> tracks(String path) async =>
      (await browse(path)).where((e) => e.type == 'file').toList();

  @override
  Future<List<StreamTrack>> streamTracks(String path) async {
    final parts = _segments(path);
    if (parts.isEmpty) throw const FormatException('Not a book path.');
    if (_userId == null) await _login();
    final prefix = '/${parts.join('/')}';
    return [
      for (final item in await _children(parts.last))
        if (_id.hasMatch(_text(item['Id'])) && _isAudio(item))
          (
            path: '$prefix/${_text(item['Id'])}',
            name: _fileName(item),
            duration: item['RunTimeTicks'] is int
                ? Duration(microseconds: (item['RunTimeTicks'] as int) ~/ 10)
                : null,
          ),
    ];
  }

  /// The original file of one audio item. The URL carries the session
  /// token, so it goes to the player only and is never stored.
  @override
  Future<Uri> streamUrl(String trackPath) async {
    final parts = _segments(trackPath);
    if (parts.isEmpty) throw const FormatException('Not a track path.');
    final token = await _session();
    return _url('Audio/${parts.last}/stream', {
      'static': 'true',
      'ApiKey': token,
    });
  }

  /// Name and artist of a book or album item.
  @override
  Future<ServerBook> book(String path) async {
    final parts = _segments(path);
    if (parts.isEmpty) throw const FormatException('Not a book path.');
    if (_userId == null) await _login();
    final item = await _getJson('Items/${parts.last}');
    if (item is! Map) throw const shared.RemoteException('Unknown item.');
    final artists = item['Artists'];
    var author = _text(item['AlbumArtist']).isNotEmpty
        ? _text(item['AlbumArtist'])
        : artists is List && artists.isNotEmpty
        ? _text(artists.first)
        : '';
    // Book libraries are usually Author/Title folders without tags.
    if (author.isEmpty && parts.length >= 3 && item['Type'] == 'Folder') {
      final parent = await _getJson('Items/${parts[parts.length - 2]}');
      if (parent is Map && parent['Type'] == 'Folder') {
        author = _text(parent['Name']);
      }
    }
    return ServerBook(
      title: _text(item['Name']),
      author: author,
      music: item['Type'] == 'MusicAlbum',
    );
  }

  /// The account's saved position in one audio item, or null if none.
  Future<({Duration position, bool played, DateTime? at})?> userData(
    String trackPath,
  ) async {
    final parts = _segments(trackPath);
    if (parts.isEmpty) throw const FormatException('Not a track path.');
    if (_userId == null) await _login();
    final data = await _getJson('UserItems/${parts.last}/UserData');
    if (data is! Map) return null;
    final ticks = data['PlaybackPositionTicks'];
    final at = DateTime.tryParse(_text(data['LastPlayedDate']));
    if ((ticks is! int || ticks == 0) && data['Played'] != true) return null;
    return (
      position: Duration(microseconds: (ticks is int ? ticks : 0) ~/ 10),
      played: data['Played'] == true,
      at: at,
    );
  }

  /// The account's saved place in every audio item of a book or album, by
  /// item id, read with the children in one paged request.
  Future<Map<String, ({Duration position, bool played, DateTime? at})>>
  positions(String path) async {
    final parts = _segments(path);
    if (parts.isEmpty) throw const FormatException('Not a book path.');
    if (_userId == null) await _login();
    return {
      for (final item in await _children(parts.last))
        if (_isAudio(item) && item['UserData'] is Map)
          _text(item['Id']): (
            position: Duration(
              microseconds:
                  ((item['UserData'] as Map)['PlaybackPositionTicks'] as int? ??
                      0) ~/
                  10,
            ),
            played: (item['UserData'] as Map)['Played'] == true,
            at: DateTime.tryParse(
              _text((item['UserData'] as Map)['LastPlayedDate']),
            ),
          ),
    };
  }

  /// Saves the account's position in one audio item.
  Future<void> setUserData(
    String trackPath, {
    required Duration position,
    required bool played,
    DateTime? at,
  }) async {
    final parts = _segments(trackPath);
    if (parts.isEmpty) throw const FormatException('Not a track path.');
    if (_userId == null) await _login();
    final response = await _send(
      () => _url('UserItems/${parts.last}/UserData', {'userId': _userId!}),
      method: 'POST',
      json: {
        'PlaybackPositionTicks': position.inMicroseconds * 10,
        'Played': played,
        'LastPlayedDate': (at ?? DateTime.now()).toUtc().toIso8601String(),
      },
    );
    await response.stream.drain<void>();
    _check(response.statusCode);
  }

  @override
  Future<void> download(
    String path,
    File output, {
    void Function(int)? onBytes,
    int limit = 64 * 1024 * 1024 * 1024,
  }) async {
    final parts = _segments(path);
    if (parts.isEmpty) throw const FormatException('Not a track path.');
    final response = await _send(() => _url('Items/${parts.last}/Download'));
    if (response.statusCode == 403) {
      await response.stream.drain<void>();
      throw const shared.RemoteException(
        'This Jellyfin account may listen but not download. Ask the server '
        'admin to allow downloads for it, or stream instead.',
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
    if (received == 0) {
      throw const shared.RemoteException('Jellyfin sent an empty file.');
    }
  }
}
