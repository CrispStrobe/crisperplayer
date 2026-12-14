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

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  HttpOverrides.global = null;
  final auth = 'Basic ${base64Encode(utf8.encode('reader:pw'))}';
  final audio = List<int>.generate(1000, (i) => i % 256);
  late HttpServer dav, other;
  final otherSaw = <String?>[];
  var otherStatus = 200;

  setUp(() async {
    otherSaw.clear();
    otherStatus = 200;
    other = await HttpServer.bind(InternetAddress.loopbackIPv4, 0);
    other.listen((r) async {
      otherSaw.add(r.headers.value('authorization'));
      r.response.statusCode = otherStatus;
      r.response.add(audio);
      await r.response.close();
    });
    dav = await HttpServer.bind(InternetAddress.loopbackIPv4, 0);
    dav.listen((r) async {
      final path = r.uri.path;
      if (r.headers.value('authorization') != auth) {
        r.response.statusCode = 401;
        r.response.write('<html>secret server page</html>');
        return r.response.close();
      }
      if (r.method == 'PROPFIND') {
        r.response.statusCode = 207;
        final files = ['01 a.mp3', '02 b.mp3']
            .map(
              (n) =>
                  '<d:response><d:href>/dav/book/${Uri.encodeComponent(n)}</d:href><d:propstat><d:prop><d:resourcetype/><d:getcontentlength>1000</d:getcontentlength></d:prop><d:status>HTTP/1.1 200 OK</d:status></d:propstat></d:response>',
            )
            .join();
        r.response.write(
          '<d:multistatus xmlns:d="DAV:"><d:response><d:href>/dav/book/</d:href><d:propstat><d:prop><d:resourcetype><d:collection/></d:resourcetype></d:prop><d:status>HTTP/1.1 200 OK</d:status></d:propstat></d:response>$files</d:multistatus>',
        );
        return r.response.close();
      }
      if (path == '/dav/moved.mp3') {
        r.response.statusCode = 302;
        r.response.headers.set('location', '/dav/book/01%20a.mp3');
        return r.response.close();
      }
      if (path == '/dav/away.mp3') {
        r.response.statusCode = 302;
        r.response.headers.set(
          'location',
          'http://127.0.0.1:${other.port}/x.mp3',
        );
        return r.response.close();
      }
      final range = r.headers.value('range');
      r.response.headers.set('accept-ranges', 'bytes');
      r.response.headers.contentType = ContentType('audio', 'mpeg');
      if (range != null) {
        final m = RegExp(r'bytes=(\d+)-(\d+)').firstMatch(range)!;
        final start = int.parse(m[1]!), end = int.parse(m[2]!);
        r.response.statusCode = 206;
        r.response.headers.set(
          'content-range',
          'bytes $start-$end/${audio.length}',
        );
        r.response.add(audio.sublist(start, end + 1));
      } else {
        r.response.add(audio);
      }
      await r.response.close();
    });
  });
  tearDown(() async {
    await dav.close(force: true);
    await other.close(force: true);
  });

  Future<(int, List<int>, HttpHeaders)> fetch(
    Uri url, {
    String method = 'GET',
    String? range,
  }) async {
    final client = HttpClient();
    try {
      final request = await client.openUrl(method, url);
      if (range != null) request.headers.set('range', range);
      final response = await request.close();
      final body = await response.fold<List<int>>([], (a, b) => a..addAll(b));
      return (response.statusCode, body, response.headers);
    } finally {
      client.close();
    }
  }

  Uri target(String path) => Uri.parse('http://127.0.0.1:${dav.port}$path');

  test('relays ranges with the header; the URL holds no credential', () async {
    final url = await StreamProxy.instance.register(
      target('/dav/book/01%20a.mp3'),
      {'authorization': auth},
      name: '01 a.mp3',
    );
    expect(url.host, '127.0.0.1');
    expect(url.toString(), isNot(contains('pw')));
    expect(
      url.toString(),
      isNot(contains(base64Encode(utf8.encode('reader:pw')))),
    );
    final (status, body, headers) = await fetch(url, range: 'bytes=100-199');
    expect(status, 206);
    expect(body, audio.sublist(100, 200));
    expect(headers.value('content-range'), 'bytes 100-199/1000');
    expect((await fetch(url)).$2, audio);
  });

  test('unknown paths and other methods are refused', () async {
    final url = await StreamProxy.instance.register(
      target('/dav/book/01%20a.mp3'),
      {'authorization': auth},
    );
    final guessed = url.replace(
      pathSegments: ['0' * 32, url.pathSegments.last],
    );
    expect((await fetch(guessed)).$1, 404);
    expect((await fetch(url, method: 'POST')).$1, 404);
    expect((await fetch(url, method: 'HEAD')).$1, 200);
  });

  test('redirects stay on the origin; credentials never leave it', () async {
    final same = await StreamProxy.instance.register(target('/dav/moved.mp3'), {
      'authorization': auth,
    });
    expect((await fetch(same)).$2, audio);
    final away = await StreamProxy.instance.register(target('/dav/away.mp3'), {
      'authorization': auth,
    });
    expect((await fetch(away)).$1, 502);
    expect(otherSaw, isEmpty, reason: 'the other server was never asked');
    // Without credentials (radio stations) a redirect elsewhere is followed.
    final directory = await HttpServer.bind(InternetAddress.loopbackIPv4, 0);
    addTearDown(() => directory.close(force: true));
    var asked = 0;
    directory.listen((r) async {
      asked++;
      await r.response.redirect(
        Uri.parse('http://127.0.0.1:${other.port}/live.mp3'),
      );
    });
    final open = await StreamProxy.instance.register(
      Uri.parse('http://127.0.0.1:${directory.port}/station'),
      const {},
    );
    await fetch(open);
    expect(otherSaw, [null]);
    // The next range request goes straight there...
    await fetch(open, range: 'bytes=0-9');
    expect(otherSaw, [null, null]);
    expect(asked, 1);
    // ...until that address fails: then the original is asked again.
    otherStatus = 410;
    expect((await fetch(open)).$1, 410);
    expect(asked, 2);
  });

  test('a refused sign-in passes on the status, not the page', () async {
    final url = await StreamProxy.instance.register(
      target('/dav/book/01%20a.mp3'),
      {'authorization': 'Basic bm9wZTpub3Bl'},
    );
    final (status, body, _) = await fetch(url);
    expect(status, 401);
    expect(body, isEmpty);
  });

  test('a WebDAV folder streams as a book through the relay', () async {
    final dir = await Directory.systemTemp.createTemp('dav_stream_');
    final db = AppDatabase.forTesting(NativeDatabase.memory());
    final library = LibraryService(
      db,
      storageDirectory: () async => dir,
      probeDuration: (_) async => const Duration(seconds: 1),
    );
    final remote = RemoteLibraryService(library, credentials: _Credentials());
    addTearDown(() async {
      remote.dispose();
      await db.close();
      await dir.delete(recursive: true);
    });
    await remote.connect(
      name: 'NAS',
      kind: 'webdav',
      url: 'http://127.0.0.1:${dav.port}/dav/',
      username: 'reader',
      secret: 'pw',
      allowLocalHttp: true,
    );
    final id = remote.connections.single.id;
    final bookId = await remote.stream(id, '/dav/book/', 'Book');
    expect(LibraryService.isStreamed((await library.getBook(bookId))!), isTrue);
    final tracks = await db.tracksFor(bookId);
    expect(tracks, hasLength(2));
    expect(tracks.first.filePath, isNot(contains('pw')));
    final urls = await remote.resolveStream(bookId);
    expect(urls.first.host, '127.0.0.1');
    final (status, body, _) = await fetch(urls.first, range: 'bytes=0-9');
    expect(status, 206);
    expect(body, audio.sublist(0, 10));

    // Downloading later keeps the same book, now with local files.
    expect(await remote.download(id, '/dav/book/', 'Book'), bookId);
    final offline = (await library.getBook(bookId))!;
    expect(LibraryService.isStreamed(offline), isFalse);
    final files = (jsonDecode(offline.filePathsJson) as List).cast<String>();
    expect(await File(files.first).readAsBytes(), audio);
  });

  test(
    'a Plex album streams through the relay with the token as a header',
    () async {
      final plexSaw = <(String, String?, Map<String, String>)>[];
      final plex = await HttpServer.bind(InternetAddress.loopbackIPv4, 0);
      plex.listen((r) async {
        plexSaw.add((
          r.uri.path,
          r.headers.value('range'),
          r.uri.queryParameters,
        ));
        if (r.headers.value('x-plex-token') != 'plex-token') {
          r.response.statusCode = 401;
          r.response.write('<html>sign in to Plex</html>');
          return r.response.close();
        }
        if (r.uri.path == '/library/sections') {
          r.response.headers.contentType = ContentType.json;
          r.response.write(
            jsonEncode({
              'MediaContainer': {
                'Directory': [
                  {'key': '1', 'type': 'artist', 'title': 'Audiobooks'},
                ],
              },
            }),
          );
          return r.response.close();
        }
        if (r.uri.path == '/library/metadata/7/children') {
          r.response.headers.contentType = ContentType.json;
          r.response.write(
            jsonEncode({
              'MediaContainer': {
                'size': 2,
                'totalSize': 2,
                'Metadata': [
                  for (final n in [2, 1])
                    {
                      'type': 'track',
                      'index': n,
                      'parentIndex': 1,
                      'title': 'Part $n',
                      'Media': [
                        {
                          'container': 'mp3',
                          'Part': [
                            {
                              'key': '/library/parts/$n/1700000000/file.mp3',
                              'file': '/books/0$n.mp3',
                              'size': audio.length,
                            },
                          ],
                        },
                      ],
                    },
                ],
              },
            }),
          );
          return r.response.close();
        }
        final range = r.headers.value('range');
        r.response.headers.set('accept-ranges', 'bytes');
        r.response.headers.contentType = ContentType('audio', 'mpeg');
        if (range != null) {
          final m = RegExp(r'bytes=(\d+)-(\d+)').firstMatch(range)!;
          final start = int.parse(m[1]!), end = int.parse(m[2]!);
          r.response.statusCode = 206;
          r.response.headers.set(
            'content-range',
            'bytes $start-$end/${audio.length}',
          );
          r.response.add(audio.sublist(start, end + 1));
        } else {
          r.response.add(audio);
        }
        await r.response.close();
      });
      final dir = await Directory.systemTemp.createTemp('plex_stream_');
      final db = AppDatabase.forTesting(NativeDatabase.memory());
      final library = LibraryService(
        db,
        storageDirectory: () async => dir,
        probeDuration: (_) async => const Duration(seconds: 1),
      );
      final remote = RemoteLibraryService(library, credentials: _Credentials());
      addTearDown(() async {
        remote.dispose();
        await db.close();
        await plex.close(force: true);
        await dir.delete(recursive: true);
      });
      await remote.connect(
        name: 'Plex',
        kind: 'plex',
        url: 'http://127.0.0.1:${plex.port}',
        secret: 'plex-token',
        allowLocalHttp: true,
      );
      final id = remote.connections.single.id;
      final bookId = await remote.stream(
        id,
        'library/metadata/7/children',
        'Album',
      );
      final tracks = await db.tracksFor(bookId);
      expect(
        [for (final t in tracks) t.filePath.split('/library/').last],
        ['parts/1/1700000000/file.mp3', 'parts/2/1700000000/file.mp3'],
      );
      expect(tracks.first.filePath, isNot(contains('plex-token')));

      final urls = await remote.resolveStream(bookId);
      expect(urls.first.host, '127.0.0.1');
      expect(urls.first.toString(), isNot(contains('plex-token')));
      final (status, body, _) = await fetch(urls[1], range: 'bytes=10-19');
      expect(status, 206);
      expect(body, audio.sublist(10, 20));
      final part = plexSaw.lastWhere((s) => s.$1.startsWith('/library/parts/'));
      expect(part.$1, '/library/parts/2/1700000000/file.mp3');
      expect(part.$2, 'bytes=10-19');
      expect(part.$3, isEmpty, reason: 'no token in the server URL either');

      // Downloading later keeps the same book, now with local files.
      expect(
        await remote.download(id, 'library/metadata/7/children', 'Album'),
        bookId,
      );
      final offline = (await library.getBook(bookId))!;
      expect(LibraryService.isStreamed(offline), isFalse);
    },
  );
}
