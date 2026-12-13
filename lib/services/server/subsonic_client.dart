import 'dart:async';
import 'dart:convert';
import 'dart:io';
import 'dart:math';

import 'package:crisp_storage/crisp_storage.dart' as shared;
import 'package:crypto/crypto.dart';
import 'package:http/http.dart' as http;

import 'server_book.dart';
import 'stream_locator.dart';

/// A Subsonic / OpenSubsonic music server (Navidrome, Gonic, Airsonic…),
/// browsed as `/` artists, `/<artist>` albums, `/<artist>/<album>` songs in
/// disc and track order. Albums download as offline music albums.
///
/// With a username, each request carries a fresh salted token
/// (`t = md5(password + salt)`) so the password itself never travels. Without
/// a username, the secret is an OpenSubsonic API key (`apiKey`).
class SubsonicClient implements AppServerClient {
  static const apiVersion = '1.16.1';
  static const clientName = 'CrisperPlayer';
  static final _id = RegExp(r'^[A-Za-z0-9_=-]{1,128}$');

  /// The reserved first segment for playlists: `/_pl/<playlist>/<song>`.
  static const playlists = '_pl';

  final Uri base;
  final String username;
  final String secret;
  final http.Client _http;
  final Duration timeout;
  final Random _random;
  bool _closed = false;

  SubsonicClient({
    required Uri base,
    required this.username,
    required this.secret,
    http.Client? client,
    this.timeout = const Duration(seconds: 30),
    Random? random,
  }) : base = base.replace(
         path: '${base.path.replaceFirst(RegExp(r'/+$'), '')}/',
       ),
       _http = client ?? http.Client(),
       _random = random ?? Random.secure();

  @override
  void close() {
    _closed = true;
    _http.close();
  }

  Uri _url(String method, [Map<String, String> query = const {}]) {
    final auth = <String, String>{};
    if (username.isEmpty) {
      auth['apiKey'] = secret;
    } else {
      final salt = [
        for (var i = 0; i < 12; i++) _random.nextInt(256),
      ].map((b) => b.toRadixString(16).padLeft(2, '0')).join();
      auth
        ..['u'] = username
        ..['t'] = md5.convert(utf8.encode('$secret$salt')).toString()
        ..['s'] = salt;
    }
    return base
        .resolve('rest/$method')
        .replace(
          queryParameters: {
            ...auth,
            'v': apiVersion,
            'c': clientName,
            'f': 'json',
            ...query,
          },
        );
  }

  static Never _fail(Map error) {
    final code = error['code'];
    final message = switch (code) {
      40 => 'The music server did not accept the username or password.',
      41 =>
        'This music server does not support token sign-in. Use an API key '
            'if it offers one.',
      42 || 43 => 'This music server needs a different sign-in method.',
      44 => 'The music server did not accept the API key.',
      50 => 'This account is not allowed to do that on the music server.',
      70 => throw const _NotFound(),
      _ => 'The music server reported an error ($code).',
    };
    throw shared.RemoteException(message);
  }

  static Map _payload(List<int> bytes) {
    Object? json;
    try {
      json = jsonDecode(utf8.decode(bytes, allowMalformed: true));
    } on FormatException {
      throw const shared.RemoteException(
        'The music server sent an unreadable answer.',
      );
    }
    final body = json is Map ? json['subsonic-response'] : null;
    if (body is! Map) {
      throw const shared.RemoteException(
        'This does not look like a Subsonic server.',
      );
    }
    if (body['status'] != 'ok') {
      final error = body['error'];
      _fail(error is Map ? error : const {});
    }
    return body;
  }

  Future<Map> _get(
    String method, [
    Map<String, String> query = const {},
  ]) async {
    if (_closed) throw const shared.RemoteException('Connection closed.');
    final response = await _http.get(_url(method, query)).timeout(timeout);
    if (response.statusCode == 401 || response.statusCode == 403) {
      throw const shared.RemoteException(
        'The music server did not accept the sign-in.',
      );
    }
    if (response.statusCode != 200) {
      throw shared.RemoteException(
        'The music server answered HTTP ${response.statusCode}.',
      );
    }
    return _payload(response.bodyBytes);
  }

  static List<String> _segments(String path) {
    final parts = [
      for (final s in path.split('/'))
        if (s.isNotEmpty) s,
    ];
    if (parts.length > 3 || parts.any((s) => !_id.hasMatch(s))) {
      throw const FormatException('Invalid music server path.');
    }
    return parts;
  }

  static String _text(Object? value) =>
      value == null ? '' : '$value'.replaceAll(RegExp(r'\s+'), ' ').trim();

  static List<Map> _list(Object? value) => value is List
      ? [
          for (final v in value)
            if (v is Map) v,
        ]
      : value is Map
      ? [value] // some servers send a single object instead of a list
      : const [];

  @override
  Future<List<shared.RemoteEntry>> browse(String path) async {
    final parts = _segments(path);
    switch (parts.length) {
      case 0:
        final Map body;
        try {
          body = await _get('getArtists');
        } on _NotFound {
          // Navidrome answers 70 until its first library scan has finished.
          return const [];
        }
        final artists = body['artists'];
        return [
          const shared.RemoteEntry('/$playlists', 'Playlists', 'folder'),
          for (final index in _list(artists is Map ? artists['index'] : null))
            for (final a in _list(index['artist']))
              if (_id.hasMatch(_text(a['id'])))
                shared.RemoteEntry(
                  '/${_text(a['id'])}',
                  _text(a['name']).isEmpty
                      ? 'Unknown artist'
                      : _text(a['name']),
                  'folder',
                ),
        ];
      case 1 when parts[0] == playlists:
        final body = await _get('getPlaylists');
        final lists = body['playlists'];
        return [
          for (final p in _list(lists is Map ? lists['playlist'] : null))
            if (_id.hasMatch(_text(p['id'])))
              shared.RemoteEntry(
                '/$playlists/${_text(p['id'])}',
                _text(p['name']).isEmpty ? 'Untitled' : _text(p['name']),
                'folder',
              ),
        ];
      case 1:
        final body = await _get('getArtist', {'id': parts[0]});
        final artist = body['artist'];
        final albums = _list(artist is Map ? artist['album'] : null)
          ..sort((a, b) {
            final year = ((a['year'] as num?) ?? 0).compareTo(
              (b['year'] as num?) ?? 0,
            );
            return year != 0
                ? year
                : _text(a['name']).compareTo(_text(b['name']));
          });
        return [
          for (final a in albums)
            if (_id.hasMatch(_text(a['id'])))
              shared.RemoteEntry(
                '/${parts[0]}/${_text(a['id'])}',
                [
                  _text(a['name']).isEmpty ? 'Untitled' : _text(a['name']),
                  if (a['year'] is num) '(${a['year']})',
                ].join(' '),
                'folder',
              ),
        ];
      default:
        final (:songs, info: _) = await _collection(parts);
        return [
          for (final (i, s) in songs.indexed)
            shared.RemoteEntry(
              '/${parts[0]}/${parts[1]}/${_text(s['id'])}',
              _fileName(s, position: parts[0] == playlists ? i + 1 : null),
              'file',
              size: s['size'] is int ? s['size'] as int : null,
            ),
        ];
    }
  }

  /// The songs of an album (disc/track order) or a playlist (its own order;
  /// a song listed twice is kept once so every path stays unique), with the
  /// album or playlist object.
  Future<({List<Map> songs, Map info})> _collection(List<String> parts) async {
    if (parts.length < 2) throw const FormatException('Not an album path.');
    if (parts[0] != playlists) {
      final album = await _album(parts[1]);
      return (
        songs: [
          for (final s in _songs(album))
            if (_id.hasMatch(_text(s['id']))) s,
        ],
        info: album,
      );
    }
    final body = await _get('getPlaylist', {'id': parts[1]});
    final playlist = body['playlist'];
    if (playlist is! Map) _fail(const {'code': 70});
    final seen = <String>{};
    return (
      songs: [
        for (final s in _list(playlist['entry']))
          if (s['isVideo'] != true &&
              _id.hasMatch(_text(s['id'])) &&
              seen.add(_text(s['id'])))
            s,
      ],
      info: playlist,
    );
  }

  Future<Map> _album(String id) async {
    final body = await _get('getAlbum', {'id': id});
    final album = body['album'];
    if (album is! Map) _fail(const {'code': 70});
    return album;
  }

  static List<Map> _songs(Map album) {
    int n(Object? v) => v is num ? v.toInt() : 0;
    return _list(album['song']).where((s) => s['isVideo'] != true).toList()
      ..sort((a, b) {
        final disc = n(a['discNumber']).compareTo(n(b['discNumber']));
        return disc != 0 ? disc : n(a['track']).compareTo(n(b['track']));
      });
  }

  static String _fileName(Map song, {int? position}) {
    final suffix = _text(song['suffix']).toLowerCase();
    final title = _text(song['title']).isEmpty
        ? _text(song['id'])
        : _text(song['title']).replaceAll(RegExp(r'[/\\]'), '-');
    final number = position ?? song['track'];
    final track = number is num
        ? '${number.toInt().toString().padLeft(2, '0')} '
        : '';
    return '$track$title.${RegExp(r'^[a-z0-9]{1,5}$').hasMatch(suffix) ? suffix : 'mp3'}';
  }

  @override
  Future<List<shared.RemoteEntry>> tracks(String path) async =>
      (await browse(path)).where((e) => e.type == 'file').toList();

  @override
  Future<List<StreamTrack>> streamTracks(String path) async {
    final parts = _segments(path);
    final (:songs, info: _) = await _collection(parts);
    return [
      for (final (i, s) in songs.indexed)
        (
          path: '/${parts[0]}/${parts[1]}/${_text(s['id'])}',
          name: _fileName(s, position: parts[0] == playlists ? i + 1 : null),
          duration: s['duration'] is num
              ? Duration(seconds: (s['duration'] as num).round())
              : null,
        ),
    ];
  }

  /// The original file (`format=raw`, no transcoding, so seeking works on
  /// the real bytes). The URL carries a salted token valid for any request.
  @override
  Future<Uri> streamUrl(String trackPath) async {
    final parts = _segments(trackPath);
    if (parts.length != 3) throw const FormatException('Not a song path.');
    return _url('stream', {'id': parts[2], 'format': 'raw'});
  }

  /// Reports one finished play of a song (`scrobble`, submission=true) at
  /// the time it started. The server counts it and may forward it to a
  /// service the account has linked.
  Future<void> scrobble(String songId, DateTime startedAt) async {
    if (!_id.hasMatch(songId)) throw const FormatException('Invalid song id.');
    await _get('scrobble', {
      'id': songId,
      'time': '${startedAt.millisecondsSinceEpoch}',
      'submission': 'true',
    });
  }

  /// Creates a playlist; for live server checks only, not used by the app.
  Future<String> createPlaylistForTest(String name, List<String> songs) async {
    if (songs.any((id) => !_id.hasMatch(id))) {
      throw const FormatException('Invalid song id.');
    }
    final url = _url('createPlaylist', {'name': name});
    final response = await _http.get(
      url.replace(
        query: [url.query, for (final id in songs) 'songId=$id'].join('&'),
      ),
    );
    final body = _payload(response.bodyBytes);
    final playlist = body['playlist'];
    if (playlist is Map && _id.hasMatch(_text(playlist['id']))) {
      return _text(playlist['id']);
    }
    // Servers on the older API return no playlist: find it by name.
    final lists = (await _get('getPlaylists'))['playlists'];
    return _text(
      _list(
        lists is Map ? lists['playlist'] : null,
      ).lastWhere((p) => _text(p['name']) == name)['id'],
    );
  }

  /// Deletes a playlist; for live server checks only.
  Future<void> deletePlaylistForTest(String id) =>
      _get('deletePlaylist', {'id': id});

  /// Album title and artist, or playlist name and owner.
  @override
  Future<ServerBook> book(String path) async {
    final parts = _segments(path);
    final (songs: _, :info) = await _collection(parts);
    return ServerBook(
      title: _text(info['name']),
      author: _text(parts[0] == playlists ? info['owner'] : info['artist']),
      music: true,
    );
  }

  /// Downloads the original file. Accounts without the download role get a
  /// clear refusal; servers report it as a Subsonic error, not an HTTP code.
  @override
  Future<void> download(
    String path,
    File output, {
    void Function(int)? onBytes,
    int limit = 64 * 1024 * 1024 * 1024,
  }) async {
    final parts = _segments(path);
    if (parts.length != 3) throw const FormatException('Not a song path.');
    if (_closed) throw const shared.RemoteException('Connection closed.');
    final response = await _http
        .send(http.Request('GET', _url('download', {'id': parts[2]})))
        .timeout(timeout);
    final type = response.headers['content-type'] ?? '';
    if (response.statusCode != 200 ||
        type.contains('json') ||
        type.contains('xml')) {
      final bytes = await response.stream.toBytes();
      if (type.contains('json')) {
        try {
          _payload(bytes);
        } on shared.RemoteException catch (e) {
          if (e.message.contains('not allowed')) {
            throw const shared.RemoteException(
              'This music server account may listen but not download. Ask '
              'the server admin to allow downloads for it.',
            );
          }
          rethrow;
        }
      }
      throw shared.RemoteException(
        'The music server answered HTTP ${response.statusCode} instead of '
        'audio.',
      );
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
      throw const shared.RemoteException(
        'The music server sent an empty file.',
      );
    }
  }
}

class _NotFound extends shared.RemoteException {
  const _NotFound() : super('Not found on the music server.');
}
