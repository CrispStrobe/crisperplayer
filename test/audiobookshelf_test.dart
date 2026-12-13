import 'dart:convert';
import 'dart:io';

import 'package:crisperplayer/services/db/app_database.dart';
import 'package:crisperplayer/services/library_service.dart';
import 'package:crisperplayer/services/server/credential_store.dart';
import 'package:crisperplayer/services/server/remote_client.dart';
import 'package:crisperplayer/services/server/remote_library_service.dart';
import 'package:drift/drift.dart' show Value;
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
  final streams = <String>[];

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

  Future<(RemoteLibraryService, AppDatabase, LibraryService)> streamSetup({
    String user = 'reader',
  }) async {
    final dir = await Directory.systemTemp.createTemp('abs_stream_lib_');
    final db = AppDatabase.forTesting(NativeDatabase.memory());
    final library = LibraryService(
      db,
      storageDirectory: () async => dir,
      probeDuration: (_) async => const Duration(seconds: 12),
    );
    final service = RemoteLibraryService(library, credentials: _Credentials());
    addTearDown(() async {
      service.dispose();
      await db.close();
      await dir.delete(recursive: true);
    });
    await service.connect(
      name: 'Shelf',
      kind: 'audiobookshelf',
      url: '${abs.base}/abs/',
      username: user,
      secret: 'pw',
      allowLocalHttp: true,
    );
    return (service, db, library);
  }

  test('streaming adds the book once without downloading; URLs are fresh, '
      'authorized and range-capable', () async {
    final (service, db, library) = await streamSetup();
    final id = service.connections.single.id;
    final bookId = await service.stream(id, '/lib-books/item-7', 'Label');
    expect(abs.log.where((l) => l.contains('/download')), isEmpty);
    final book = (await library.getBook(bookId))!;
    expect(LibraryService.isStreamed(book), isTrue);
    expect(book.title, 'The Long Book');
    expect(book.totalDurationMs, 24000);
    final tracks = await db.tracksFor(bookId);
    expect(tracks.map((t) => t.durationMs), [12000, 12000]);
    expect(tracks.map((t) => StreamLocator.tryParse(t.filePath)!.path), [
      '/lib-books/item-7/ino-a',
      '/lib-books/item-7/ino-b',
    ]);
    // Server chapters keep their order and land on the right track.
    final chapters = await db.chaptersFor(bookId);
    expect(chapters.map((c) => c.title), ['Opening', 'Middle', 'Ending']);
    expect(chapters.map((c) => c.trackIndex), [0, 0, 1]);
    // No secret is stored anywhere in the library.
    expect(jsonEncode(await db.exportAllJson()), isNot(contains('access-')));
    expect(await service.stream(id, '/lib-books/item-7', 'again'), bookId);

    final urls = await service.resolveStream(bookId);
    expect(urls, hasLength(2));
    expect(urls.first.queryParameters['token'], startsWith('access-'));
    final client = HttpClient();
    addTearDown(client.close);
    final request = await client.getUrl(urls.last);
    request.headers.set('range', 'bytes=1-2');
    final response = await request.close();
    expect(response.statusCode, 206);
    expect(await response.expand((b) => b).toList(), [2, 2]);
  });

  test('downloading a streamed book keeps its id, place, bookmarks and '
      'coverage', () async {
    final (service, db, library) = await streamSetup();
    final id = service.connections.single.id;
    final bookId = await service.stream(id, '/lib-books/item-7', 'Label');
    final tracks = await db.tracksFor(bookId);
    final second = tracks[1].filePath;
    await (db.update(db.books)..where((b) => b.id.equals(bookId))).write(
      BooksCompanion(
        lastPositionFilePath: Value(second),
        lastPositionMs: const Value(5000),
      ),
    );
    await db
        .into(db.bookmarks)
        .insert(
          BookmarksCompanion.insert(
            id: 'mark',
            bookId: bookId,
            title: 'Mark',
            filePath: second,
            positionMs: 3000,
            bookPositionMs: 15000,
            createdAtMs: 0,
          ),
        );
    await db.mergeCoverageRange(
      bookId: bookId,
      filePath: second,
      startMs: 0,
      endMs: 5000,
    );

    expect(await service.download(id, '/lib-books/item-7', 'x'), bookId);
    final book = (await library.getBook(bookId))!;
    expect(LibraryService.isStreamed(book), isFalse);
    final paths = (jsonDecode(book.filePathsJson) as List).cast<String>();
    expect(await File(paths[1]).readAsBytes(), [2, 2, 2, 2]);
    expect(book.lastPositionFilePath, paths[1]);
    expect(book.lastPositionMs, 5000);
    expect((await db.select(db.bookmarks).getSingle()).filePath, paths[1]);
    expect((await db.tracksFor(bookId)).map((t) => t.filePath), paths);
    final coverage = await db.select(db.playbackCoverage).get();
    expect(coverage.single.filePath, paths[1]);
    expect((await db.chaptersFor(bookId)).map((c) => c.filePath), [
      paths[0],
      paths[0],
      paths[1],
    ]);
    expect(await db.select(db.books).get(), hasLength(1));
  });

  test('a listen-only account streams but cannot download', () async {
    abs.canDownload = false;
    final (service, db, library) = await streamSetup();
    final id = service.connections.single.id;
    final bookId = await service.stream(id, '/lib-books/item-7', 'Label');
    expect(await service.resolveStream(bookId), hasLength(2));
    await expectLater(
      service.download(id, '/lib-books/item-7', 'x'),
      throwsA(isA<RemoteException>()),
    );
    final book = (await library.getBook(bookId))!;
    expect(LibraryService.isStreamed(book), isTrue, reason: 'still streams');
  });

  test('after the server is removed and added again, the book still '
      'resolves through its remote identity', () async {
    final (service, db, library) = await streamSetup();
    final first = service.connections.single.id;
    final bookId = await service.stream(first, '/lib-books/item-7', 'Label');
    await service.disconnect(first);
    await expectLater(
      service.resolveStream(bookId),
      throwsA(isA<RemoteException>()),
    );
    await service.connect(
      name: 'Shelf again',
      kind: 'audiobookshelf',
      url: '${abs.base}/abs/',
      username: 'reader',
      secret: 'pw',
      allowLocalHttp: true,
    );
    expect(await service.resolveStream(bookId), hasLength(2));
  });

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
