import 'dart:convert';
import 'dart:io';

import 'package:crisperplayer/services/db/app_database.dart';
import 'package:crisperplayer/services/library_service.dart';
import 'package:crisperplayer/services/server/credential_store.dart';
import 'package:crisperplayer/services/server/remote_client.dart';
import 'package:crisperplayer/services/server/remote_library_service.dart';
import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';

class _Credentials implements ServerCredentialStore {
  String? value;
  @override
  Future<String?> read() async => value;
  @override
  Future<void> write(String value) async => this.value = value;
  @override
  Future<void> delete() async => value = null;
}

/// A minimal Audiobookshelf 2.26-style server: JWT login with rotating
/// refresh tokens, API keys, paged library items, expanded items and per-file
/// downloads that honor the account's download permission.
class _FakeAbs {
  late HttpServer server;
  String get base => 'http://127.0.0.1:${server.port}';
  final log = <String>[];
  var accessGeneration = 0;
  var canDownload = true;
  var apiKeyRevoked = false;
  var expireNextAccess = false;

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
    final auth = r.headers.value('authorization') ?? '';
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
              'metadata': {'filename': 'Part 2.mp3', 'size': 4},
            },
            {
              'ino': 'ino-a',
              'index': 1,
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
    r.response.statusCode = 404;
    await r.response.close();
  }
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  HttpOverrides.global = null;
  late _FakeAbs abs;

  setUp(() async {
    abs = _FakeAbs();
    await abs.start();
  });
  tearDown(() => abs.stop());

  RemoteConnection connection({String user = 'reader', String secret = 'pw'}) =>
      RemoteConnection(
        id: 'abs',
        name: 'Shelf',
        kind: 'audiobookshelf',
        url: '${abs.base}/abs/',
        username: user,
        secret: secret,
        allowLocalHttp: true,
      );

  test('logs in, lists book libraries and pages through all books', () async {
    final client = RemoteClient(connection());
    addTearDown(client.close);
    final libraries = await client.browse('');
    expect(libraries.map((e) => e.name), ['Audiobooks']);
    expect(abs.log.first, 'POST /abs/login');

    final books = await client.browse(libraries.single.path);
    expect(books, hasLength(_FakeAbs.books));
    expect(books.first.name, 'Book 000 — Author 0');
    expect(books.last.path, '/lib-books/item-149');
    expect(
      abs.log.where((l) => l.contains('/items?')).length,
      2,
      reason: 'two pages of 100',
    );
    expect(abs.log.where((l) => l.startsWith('POST')).length, 1);
  });

  test(
    'an expired session is renewed once; a wrong password is reported',
    () async {
      final client = RemoteClient(connection());
      addTearDown(client.close);
      await client.browse('');
      abs.expireNextAccess = true;
      await client.browse('');
      expect(abs.log.where((l) => l == 'POST /abs/auth/refresh'), hasLength(1));

      final wrong = RemoteClient(connection(secret: 'nope'));
      addTearDown(wrong.close);
      await expectLater(
        wrong.browse(''),
        throwsA(
          isA<RemoteException>().having(
            (e) => e.message,
            'message',
            contains('username or password'),
          ),
        ),
      );
    },
  );

  test('API keys are sent as bearer tokens; revocation is explained', () async {
    final client = RemoteClient(connection(user: '', secret: 'api-key-1'));
    addTearDown(client.close);
    expect(await client.browse(''), hasLength(1));
    expect(abs.log.any((l) => l.contains('/login')), isFalse);
    abs.apiKeyRevoked = true;
    await expectLater(
      client.browse(''),
      throwsA(
        isA<RemoteException>().having(
          (e) => e.message,
          'message',
          contains('revoked'),
        ),
      ),
    );
  });

  test(
    'a multi-track book imports once in track order with server chapters',
    () async {
      final dir = await Directory.systemTemp.createTemp('abs_import_');
      final db = AppDatabase.forTesting(NativeDatabase.memory());
      final library = LibraryService(
        db,
        storageDirectory: () async => dir,
        probeDuration: (_) async => const Duration(seconds: 12),
      );
      final service = RemoteLibraryService(
        library,
        credentials: _Credentials(),
      );
      addTearDown(() async {
        service.dispose();
        await db.close();
        await dir.delete(recursive: true);
      });
      await service.connect(
        name: 'Shelf',
        kind: 'audiobookshelf',
        url: '${abs.base}/abs/',
        username: 'reader',
        secret: 'pw',
        allowLocalHttp: true,
      );
      final id = service.connections.single.id;
      final tracks = await service.browse(id, '/lib-books/item-7');
      expect(tracks.map((e) => e.name), ['Part 1.mp3', 'Part 2.mp3']);

      final bookId = await service.download(
        id,
        '/lib-books/item-7',
        'Book 007 — Author 7',
      );
      final book = (await library.getBook(bookId))!;
      expect(
        book.title,
        'The Long Book',
        reason: 'server title, not the label',
      );
      expect(book.author, 'Ann Writer');
      final paths = (jsonDecode(book.filePathsJson) as List).cast<String>();
      expect(await File(paths[0]).readAsBytes(), [1, 1, 1, 1]);
      expect(await File(paths[1]).readAsBytes(), [2, 2, 2, 2]);

      // Chapter order and timing match the server, mapped onto tracks.
      final chapters = await db.chaptersFor(bookId);
      expect(chapters.map((c) => c.title), ['Opening', 'Middle', 'Ending']);
      expect(chapters.map((c) => c.startMs), [0, 5000, 20000]);
      expect(chapters.map((c) => c.trackIndex), [0, 0, 1]);
      expect(chapters.last.filePath, paths[1]);

      // A second request returns the same book without downloading again.
      final downloads = abs.log.where((l) => l.contains('/download')).length;
      expect(await service.download(id, '/lib-books/item-7', 'x'), bookId);
      expect(abs.log.where((l) => l.contains('/download')).length, downloads);
    },
  );

  test(
    'a listen-only account gets a clear refusal and no partial book',
    () async {
      final dir = await Directory.systemTemp.createTemp('abs_stream_');
      final db = AppDatabase.forTesting(NativeDatabase.memory());
      final library = LibraryService(
        db,
        storageDirectory: () async => dir,
        probeDuration: (_) async => const Duration(seconds: 12),
      );
      final service = RemoteLibraryService(
        library,
        credentials: _Credentials(),
      );
      addTearDown(() async {
        service.dispose();
        await db.close();
        await dir.delete(recursive: true);
      });
      abs.canDownload = false;
      await service.connect(
        name: 'Shelf',
        kind: 'audiobookshelf',
        url: '${abs.base}/abs/',
        username: 'reader',
        secret: 'pw',
        allowLocalHttp: true,
      );
      await expectLater(
        service.download(
          service.connections.single.id,
          '/lib-books/item-7',
          'Book',
        ),
        throwsA(
          isA<RemoteException>().having(
            (e) => e.message,
            'message',
            contains('may listen but not download'),
          ),
        ),
      );
      expect(await db.select(db.books).get(), isEmpty);
    },
  );

  test('paths are validated before any request', () async {
    final client = RemoteClient(connection());
    addTearDown(client.close);
    await expectLater(
      client.browse('/lib-books/../admin'),
      throwsA(isA<FormatException>()),
    );
    expect(abs.log, isEmpty);
  });
}
