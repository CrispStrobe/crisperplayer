import 'dart:convert';
import 'dart:io';

import 'package:crisperplayer/services/db/app_database.dart';
import 'package:crisperplayer/services/library_service.dart';
import 'package:crisperplayer/services/server/credential_store.dart';
import 'package:crisperplayer/services/server/remote_client.dart';
import 'package:crisperplayer/services/server/remote_library_service.dart';
import 'package:crisperplayer/services/sync/server_progress_service.dart';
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

String _id(String c) => c * 32;
final lib = _id('a'), video = _id('b'), author = _id('c'), book = _id('d');
final t1 = _id('1'), t2 = _id('2');

/// A Jellyfin 12-style server: MediaBrowser authorization only (no
/// X-Emby-Token, no api_key), one item per page, revocable tokens and a
/// per-user download permission.
class _FakeJellyfin {
  late HttpServer server;
  String get base => 'http://127.0.0.1:${server.port}';
  final tokens = <String, String>{}; // token → user
  final userData = <String, Map<String, Object?>>{};
  var logins = 0;
  final ranges = <String>[];

  static final items = <String, Map<String, Object?>>{
    lib: {
      'Id': lib,
      'Name': 'Books',
      'CollectionType': 'books',
      'IsFolder': true,
    },
    video: {
      'Id': video,
      'Name': 'Films',
      'CollectionType': 'movies',
      'IsFolder': true,
    },
    author: {
      'Id': author,
      'Name': 'Ann Writer',
      'Type': 'Folder',
      'IsFolder': true,
      'Parent': lib,
    },
    book: {
      'Id': book,
      'Name': 'The Long Book',
      'Type': 'Folder',
      'IsFolder': true,
      'Parent': author,
    },
    t2: {
      'Id': t2,
      'Name': 'Part 2',
      'Type': 'AudioBook',
      'MediaType': 'Audio',
      'IndexNumber': 2,
      'RunTimeTicks': 300000000,
      'Parent': book,
      'MediaSources': [
        {'Size': 7, 'Container': 'mp3'},
      ],
    },
    t1: {
      'Id': t1,
      'Name': 'Part/1',
      'Type': 'AudioBook',
      'MediaType': 'Audio',
      'IndexNumber': 1,
      'RunTimeTicks': 300000000,
      'Parent': book,
      'MediaSources': [
        {'Size': 7, 'Container': 'mp3'},
      ],
    },
  };

  Future<void> start() async {
    server = await HttpServer.bind(InternetAddress.loopbackIPv4, 0);
    server.listen(_handle);
  }

  Future<void> stop() => server.close(force: true);

  Future<void> _json(HttpRequest r, Object body) async {
    r.response.headers.contentType = ContentType.json;
    r.response.write(jsonEncode(body));
    await r.response.close();
  }

  Future<void> _status(HttpRequest r, int code) async {
    r.response.statusCode = code;
    await r.response.close();
  }

  Future<void> _handle(HttpRequest r) async {
    final path = r.uri.path.replaceFirst('/jf', '');
    final q = r.uri.queryParameters;
    final auth = r.headers.value('authorization') ?? '';
    if (!auth.startsWith('MediaBrowser ') || !auth.contains('DeviceId="')) {
      if (!path.startsWith('/Audio/')) return _status(r, 401);
    }
    if (r.method == 'POST' && path == '/Users/AuthenticateByName') {
      final body = jsonDecode(await utf8.decodeStream(r)) as Map;
      if (body['Pw'] != 'pw' ||
          !{'reader', 'listener'}.contains(body['Username'])) {
        return _status(r, 401);
      }
      logins++;
      final token = 'tok${logins}x';
      tokens[token] = body['Username'] as String;
      return _json(r, {
        'AccessToken': token,
        'User': {'Id': _id('e'), 'Name': body['Username']},
      });
    }
    // Strict 12.x forms: the token is in the MediaBrowser header or ApiKey.
    final token = path.startsWith('/Audio/')
        ? q['ApiKey']
        : RegExp(r'Token="([^"]+)"').firstMatch(auth)?[1];
    final user = tokens[token];
    if (user == null || r.headers.value('x-emby-token') != null) {
      return _status(r, 401);
    }
    if (path == '/UserViews') {
      if (q['userId'] != _id('e')) return _status(r, 400);
      return _json(r, {
        'Items': [items[lib], items[video]],
      });
    }
    if (path == '/Items') {
      final children =
          items.values.where((i) => i['Parent'] == q['parentId']).toList()
            ..sort(
              (a, b) => ((a['IndexNumber'] as int?) ?? 0).compareTo(
                (b['IndexNumber'] as int?) ?? 0,
              ),
            );
      final start = int.parse(q['startIndex'] ?? '0');
      return _json(r, {
        'Items': [
          for (final i in children.skip(start).take(1))
            {
              ...i,
              'UserData': userData[i['Id']] ?? {'PlaybackPositionTicks': 0},
            },
        ],
        'TotalRecordCount': children.length,
      });
    }
    final item = RegExp(r'^/Items/([0-9a-f]{32})$').firstMatch(path);
    if (item != null) return _json(r, items[item[1]]!);
    final download = RegExp(
      r'^/Items/([0-9a-f]{32})/Download$',
    ).firstMatch(path);
    if (download != null) {
      if (user == 'listener') return _status(r, 403);
      r.response.add(utf8.encode('audio-${download[1]![0]}'));
      return r.response.close();
    }
    final stream = RegExp(r'^/Audio/([0-9a-f]{32})/stream$').firstMatch(path);
    if (stream != null && q['static'] == 'true') {
      final bytes = utf8.encode('audio-${stream[1]![0]}');
      final range = r.headers.value('range');
      if (range != null) {
        ranges.add(range);
        r.response.statusCode = 206;
        r.response.headers.set('content-range', 'bytes 0-1/${bytes.length}');
        r.response.add(bytes.sublist(0, 2));
      } else {
        r.response.add(bytes);
      }
      return r.response.close();
    }
    final data = RegExp(
      r'^/UserItems/([0-9a-f]{32})/UserData$',
    ).firstMatch(path);
    if (data != null) {
      if (r.method == 'POST') {
        userData[data[1]!] = (jsonDecode(await utf8.decodeStream(r)) as Map)
            .cast();
        return _json(r, userData[data[1]!]!);
      }
      return _json(r, userData[data[1]!] ?? {'PlaybackPositionTicks': 0});
    }
    return _status(r, 404);
  }
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  HttpOverrides.global = null;
  late _FakeJellyfin server;

  setUp(() async {
    server = _FakeJellyfin();
    await server.start();
  });
  tearDown(() => server.stop());

  RemoteConnection connection({String user = 'reader', String secret = 'pw'}) =>
      RemoteConnection(
        id: 'jf',
        name: 'Jellyfin',
        kind: 'jellyfin',
        url: '${server.base}/jf/',
        username: user,
        secret: secret,
        allowLocalHttp: true,
      );

  final bookPath = '/$lib/$author/$book';

  test(
    'browses audio libraries by item, in track order, across pages',
    () async {
      final client = RemoteClient(connection());
      addTearDown(client.close);
      final root = await client.browse('');
      expect(root.map((e) => e.name), ['Books'], reason: 'films hidden');
      final authors = await client.browse(root.single.path);
      expect(authors.single.name, 'Ann Writer');
      final files = await client.browse(bookPath);
      expect(files.map((e) => e.name), ['01 Part-1.mp3', '02 Part 2.mp3']);
      expect(files.first.path, '$bookPath/$t1');
      final streams = await client.streamTracks(bookPath);
      expect(streams.map((t) => t.duration), [
        const Duration(seconds: 30),
        const Duration(seconds: 30),
      ]);
      final info = (await client.serverBook(bookPath))!;
      expect(info.title, 'The Long Book');
      expect(info.author, 'Ann Writer', reason: 'from the author folder');
      expect(server.logins, 1);
    },
  );

  test(
    'a revoked session signs in again once; a bad password is clear',
    () async {
      final client = RemoteClient(connection());
      addTearDown(client.close);
      await client.browse('');
      server.tokens.clear(); // signed out from the server's device list
      expect(await client.browse(bookPath), hasLength(2));
      expect(server.logins, 2);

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

  test('stream URLs use ApiKey and seek; positions round-trip', () async {
    final client = RemoteClient(connection());
    addTearDown(client.close);
    final url = await client.streamUrl('$bookPath/$t2');
    expect(url.queryParameters['ApiKey'], isNotEmpty);
    expect(url.queryParameters.containsKey('api_key'), isFalse);
    final http = HttpClient();
    addTearDown(http.close);
    final request = await http.getUrl(url);
    request.headers.set('range', 'bytes=0-1');
    final response = await request.close();
    await response.drain<void>();
    expect(response.statusCode, 206);

    final jf = client.jellyfin!;
    expect(await jf.userData('$bookPath/$t2'), isNull);
    await jf.setUserData(
      '$bookPath/$t2',
      position: const Duration(seconds: 12, milliseconds: 500),
      played: false,
    );
    expect(
      (await jf.userData('$bookPath/$t2'))!.position,
      const Duration(seconds: 12, milliseconds: 500),
    );
  });

  Future<(RemoteLibraryService, LibraryService)> service(String user) async {
    final dir = await Directory.systemTemp.createTemp('jellyfin_');
    final db = AppDatabase.forTesting(NativeDatabase.memory());
    final library = LibraryService(
      db,
      storageDirectory: () async => dir,
      probeDuration: (_) async => const Duration(seconds: 30),
    );
    final remote = RemoteLibraryService(library, credentials: _Credentials());
    addTearDown(() async {
      remote.dispose();
      await db.close();
      await dir.delete(recursive: true);
    });
    await remote.connect(
      name: 'Jellyfin',
      kind: 'jellyfin',
      url: '${server.base}/jf/',
      username: user,
      secret: 'pw',
      allowLocalHttp: true,
    );
    return (remote, library);
  }

  test(
    'a book downloads in order; a listen-only user streams instead',
    () async {
      final (remote, library) = await service('reader');
      final id = remote.connections.single.id;
      final bookId = await remote.download(id, bookPath, 'The Long Book');
      final saved = (await library.getBook(bookId))!;
      expect(saved.author, 'Ann Writer');
      final paths = (jsonDecode(saved.filePathsJson) as List).cast<String>();
      expect(
        [for (final p in paths) await File(p).readAsString()],
        ['audio-1', 'audio-2'],
      );

      final (listen, listenLibrary) = await service('listener');
      final listenId = listen.connections.single.id;
      await expectLater(
        listen.download(listenId, bookPath, 'The Long Book'),
        throwsA(
          isA<RemoteException>().having(
            (e) => e.message,
            'message',
            contains('listen but not download'),
          ),
        ),
      );
      final streamed = await listen.stream(listenId, bookPath, 'The Long Book');
      expect(
        LibraryService.isStreamed((await listenLibrary.getBook(streamed))!),
        isTrue,
      );
      final urls = await listen.resolveStream(streamed);
      expect(urls, hasLength(2));
      expect(urls.first.path, endsWith('/Audio/$t1/stream'));
    },
  );

  test('two devices resume the same book in the right track', () async {
    Future<(ServerProgressService, LibraryService, String)> device() async {
      final (remote, library) = await service('listener');
      final id = await remote.stream(
        remote.connections.single.id,
        bookPath,
        'The Long Book',
      );
      final sync = ServerProgressService(library, remote, kind: 'jellyfin');
      addTearDown(sync.shutdown);
      await sync.setEnabled(remote.connections.single.id, true);
      return (sync, library, id);
    }

    final (a, la, ida) = await device();
    final (b, lb, idb) = await device();
    final tracks = await la.db.tracksFor(ida);
    await la.updateProgress(
      ida,
      tracks[1].filePath,
      const Duration(seconds: 5),
      const Duration(seconds: 35),
      const Duration(seconds: 60),
      isPlaying: false,
    );
    await a.synchronize();
    expect(a.issues, isEmpty);
    expect(server.userData[t2]!['PlaybackPositionTicks'], 50000000);
    await b.synchronize();
    expect(b.issues, isEmpty);
    final placed = (await lb.getBook(idb))!;
    final bTracks = await lb.db.tracksFor(idb);
    expect(placed.lastPositionFilePath, bTracks[1].filePath);
    expect(placed.lastPositionMs, 5000);

    // Moving back to track one is the newer place for the other device.
    await lb.updateProgress(
      idb,
      bTracks[0].filePath,
      const Duration(seconds: 3),
      const Duration(seconds: 3),
      const Duration(seconds: 60),
      isPlaying: false,
    );
    await Future<void>.delayed(const Duration(milliseconds: 5));
    await b.synchronize();
    await a.synchronize();
    final back = (await la.getBook(ida))!;
    expect(back.lastPositionFilePath, tracks[0].filePath);
    expect(back.lastPositionMs, 3000);
  });
}
