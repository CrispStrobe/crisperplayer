import 'dart:convert';
import 'dart:io';

/// A minimal Audiobookshelf 2.26-style server: JWT login with rotating
/// refresh tokens, API keys, paged library items, expanded items and per-file
/// downloads that honor the account's download permission.
class FakeAudiobookshelf {
  late HttpServer server;
  String get base => 'http://127.0.0.1:${server.port}';
  final log = <String>[];
  var accessGeneration = 0;
  var canDownload = true;
  var apiKeyRevoked = false;
  var expireNextAccess = false;
  final streams = <String>[];

  /// Media progress per item id: book seconds, finished, update time.
  final progress = <String, Map<String, Object>>{};

  /// Listening sessions by id, as the server stores them (upsert).
  final sessions = <String, Map<String, dynamic>>{};
  double get listeningSeconds => sessions.values.fold(
    0.0,
    (sum, s) => sum + (s['timeListening'] as num).toDouble(),
  );

  static const books = 150; // two pages of 100

  Future<void> start() async {
    server = await HttpServer.bind(InternetAddress.loopbackIPv4, 0);
    server.listen(_handle);
  }

  Future<void> stop() => server.close(force: true);

  void _json(HttpRequest r, Object body, {int status = 200}) {
    r.response
      ..statusCode = status
      ..headers.contentType = ContentType.json
      ..write(jsonEncode(body));
    r.response.close();
  }

  bool _authorized(HttpRequest r) {
    final query = r.uri.queryParameters['token'];
    final auth =
        r.headers.value('authorization') ??
        (query == null ? '' : 'Bearer $query');
    if (auth == 'Bearer api-key-1') return !apiKeyRevoked;
    if (expireNextAccess) {
      expireNextAccess = false;
      accessGeneration++; // the current token is no longer valid
      return false;
    }
    return auth == 'Bearer access-$accessGeneration';
  }

  Future<void> _handle(HttpRequest r) async {
    final path = r.uri.path;
    log.add('${r.method} ${r.uri}');
    if (r.method == 'POST' && path == '/abs/login') {
      final body = jsonDecode(await utf8.decodeStream(r)) as Map;
      if (body['username'] != 'reader' || body['password'] != 'pw') {
        r.response.statusCode = 401;
        await r.response.close();
        return;
      }
      return _json(r, {
        'user': {
          'username': 'reader',
          'accessToken': 'access-$accessGeneration',
          if (r.headers.value('x-return-tokens') == 'true')
            'refreshToken': 'refresh-$accessGeneration',
        },
      });
    }
    if (r.method == 'POST' && path == '/abs/auth/refresh') {
      if (r.headers.value('x-refresh-token') == null) {
        r.response.statusCode = 401;
        await r.response.close();
        return;
      }
      return _json(r, {
        'user': {
          'accessToken': 'access-$accessGeneration',
          'refreshToken': 'refresh-$accessGeneration',
        },
      });
    }
    if (!_authorized(r)) {
      r.response.statusCode = 401;
      await r.response.close();
      return;
    }
    final progressMatch = RegExp(
      r'^/abs/api/me/progress/([\w-]+)$',
    ).firstMatch(path);
    if (progressMatch != null) {
      final id = progressMatch[1]!;
      if (r.method == 'PATCH') {
        final body = jsonDecode(await utf8.decodeStream(r)) as Map;
        progress[id] = {
          'currentTime': body['currentTime'] as num,
          'isFinished': body['isFinished'] == true,
          'lastUpdate': DateTime.now().millisecondsSinceEpoch,
        };
        r.response.statusCode = 200;
        await r.response.close();
        return;
      }
      final current = progress[id];
      if (current == null) {
        r.response.statusCode = 404;
        await r.response.close();
        return;
      }
      return _json(r, {'libraryItemId': id, ...current});
    }
    if (r.method == 'POST' && path == '/abs/api/session/local') {
      final body = (jsonDecode(await utf8.decodeStream(r)) as Map)
          .cast<String, dynamic>();
      sessions[body['id'] as String] = body;
      // Like the server: an older session never moves newer progress.
      final id = body['libraryItemId'] as String;
      final current = progress[id];
      if (current == null ||
          (current['lastUpdate'] as int) < (body['updatedAt'] as int)) {
        progress[id] = {
          'currentTime': body['currentTime'] as num,
          'isFinished': false,
          'lastUpdate': body['updatedAt'] as int,
        };
      }
      return _json(r, {'id': body['id'], 'success': true});
    }
    if (path == '/abs/api/libraries') {
      return _json(r, {
        'libraries': [
          {'id': 'lib-books', 'name': 'Audiobooks', 'mediaType': 'book'},
          {'id': 'lib-pods', 'name': 'Podcasts', 'mediaType': 'podcast'},
        ],
      });
    }
    if (path == '/abs/api/libraries/lib-books/items') {
      final limit = int.parse(r.uri.queryParameters['limit']!);
      final page = int.parse(r.uri.queryParameters['page']!);
      final start = page * limit;
      return _json(r, {
        'results': [
          for (var i = start; i < books && i < start + limit; i++)
            {
              'id': 'item-$i',
              'media': {
                'metadata': {
                  'title': 'Book ${i.toString().padLeft(3, '0')}',
                  'authorName': 'Author $i',
                },
              },
            },
        ],
        'total': books,
        'limit': limit,
        'page': page,
      });
    }
    if (path == '/abs/api/items/item-7') {
      return _json(r, {
        'id': 'item-7',
        'media': {
          'metadata': {
            'title': 'The Long Book',
            'authors': [
              {'name': 'Ann Writer'},
            ],
          },
          // Out of order on purpose: index decides the track order.
          'audioFiles': [
            {
              'ino': 'ino-b',
              'index': 2,
              'duration': 12.0,
              'metadata': {'filename': 'Part 2.mp3', 'size': 4},
            },
            {
              'ino': 'ino-a',
              'index': 1,
              'duration': 12.0,
              'metadata': {'filename': 'Part 1.mp3', 'size': 4},
            },
            {
              'ino': 'ino-x',
              'index': 3,
              'exclude': true,
              'metadata': {'filename': 'Excluded.mp3'},
            },
          ],
          // Book time; the second chapter starts inside track 1, the third
          // in track 2 (each track is 12 s in the test library).
          'chapters': [
            {'id': 2, 'start': 20, 'end': 24, 'title': 'Ending'},
            {'id': 0, 'start': 0, 'end': 5, 'title': 'Opening'},
            {'id': 1, 'start': 5, 'end': 20, 'title': 'Middle'},
          ],
        },
      });
    }
    final file = RegExp(
      r'^/abs/api/items/item-7/file/(ino-[ab])/download$',
    ).firstMatch(path);
    if (file != null) {
      if (!canDownload) {
        r.response.statusCode = 403;
        await r.response.close();
        return;
      }
      r.response.add(file[1] == 'ino-a' ? [1, 1, 1, 1] : [2, 2, 2, 2]);
      await r.response.close();
      return;
    }
    // Streaming the original file honors Range, also for listen-only users.
    final stream = RegExp(
      r'^/abs/api/items/item-7/file/(ino-[ab])$',
    ).firstMatch(path);
    if (stream != null) {
      streams.add(r.uri.queryParameters['token'] ?? '');
      final body = stream[1] == 'ino-a' ? [1, 1, 1, 1] : [2, 2, 2, 2];
      final range = RegExp(
        r'^bytes=(\d+)-(\d*)$',
      ).firstMatch(r.headers.value('range') ?? '');
      if (range != null) {
        final start = int.parse(range[1]!);
        final end = range[2]!.isEmpty ? body.length - 1 : int.parse(range[2]!);
        r.response
          ..statusCode = 206
          ..headers.set('content-range', 'bytes $start-$end/${body.length}')
          ..add(body.sublist(start, end + 1));
      } else {
        r.response.add(body);
      }
      await r.response.close();
      return;
    }
    r.response.statusCode = 404;
    await r.response.close();
  }
}
