import 'dart:convert';
import 'dart:io';

import 'package:crisperplayer/cli/direct_server.dart';
import 'package:crisperplayer/services/db/app_database.dart';
import 'package:crisperplayer/services/library_service.dart';
import 'package:crisperplayer/services/server/credential_store.dart';
import 'package:crisperplayer/services/server/remote_client.dart';
import 'package:crisperplayer/services/server/remote_library_service.dart';
import 'package:crisperplayer/services/sync/play_reporting.dart';
import 'package:crypto/crypto.dart';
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

/// A Navidrome-like OpenSubsonic server answering JSON, with salted token
/// sign-in, API keys and a per-account download role.
class _FakeSubsonic {
  late HttpServer server;
  String get base => 'http://127.0.0.1:${server.port}';
  final queries = <Map<String, String>>[];
  var canDownload = true;
  var scanned = true;
  var scrobbleDown = false;
  final scrobbles = <Map<String, String>>[];

  Future<void> start() async {
    server = await HttpServer.bind(InternetAddress.loopbackIPv4, 0);
    server.listen(_handle);
  }

  Future<void> stop() => server.close(force: true);

  void _answer(HttpRequest r, Map<String, Object?> body) {
    r.response
      ..headers.contentType = ContentType.json
      ..write(
        jsonEncode({
          'subsonic-response': {
            'status': body.containsKey('error') ? 'failed' : 'ok',
            'version': '1.16.1',
            'openSubsonic': true,
            ...body,
          },
        }),
      );
    r.response.close();
  }

  bool _signedIn(Map<String, String> q) {
    if (q['apiKey'] != null) return q['apiKey'] == 'key-1';
    final salt = q['s'] ?? '';
    return q['u'] == 'reader' &&
        salt.length >= 6 &&
        q['t'] == md5.convert(utf8.encode('pw$salt')).toString();
  }

  Future<void> _handle(HttpRequest r) async {
    final q = r.uri.queryParameters;
    queries.add(q);
    final method = r.uri.path.replaceFirst('/music/rest/', '');
    if (q['f'] != 'json' || q['c'] == null || q['v'] == null) {
      r.response.statusCode = 400;
      await r.response.close();
      return;
    }
    if (!_signedIn(q)) {
      return _answer(r, {
        'error': {
          'code': q['apiKey'] != null ? 44 : 40,
          'message': 'Wrong username or password',
        },
      });
    }
    switch (method) {
      case 'getArtists' when !scanned:
        // Navidrome before its first library scan has finished.
        return _answer(r, {
          'error': {'code': 70, 'message': 'Library not found or empty'},
        });
      case 'getArtists':
        return _answer(r, {
          'artists': {
            'index': [
              {
                'name': 'B',
                'artist': [
                  {'id': 'ar1', 'name': 'Band One'},
                ],
              },
              // A single artist sent as an object, as some servers do.
              {
                'name': 'Z',
                'artist': {'id': 'ar2', 'name': 'Zed'},
              },
            ],
          },
        });
      case 'getArtist':
        return _answer(r, {
          'artist': {
            'id': q['id'],
            'album': [
              {'id': 'al2', 'name': 'Later', 'year': 2020},
              {'id': 'al1', 'name': 'Debut', 'year': 2001},
            ],
          },
        });
      case 'getPlaylists':
        return _answer(r, {
          'playlists': {
            'playlist': [
              {'id': 'pl1', 'name': 'Road trip', 'owner': 'admin'},
            ],
          },
        });
      case 'getPlaylist':
        // Playlist order, a repeated song and a video, which are dropped.
        return _answer(r, {
          'playlist': {
            'id': q['id'],
            'name': 'Road trip',
            'owner': 'admin',
            'entry': [
              {
                'id': 'so2',
                'title': 'Second',
                'track': 2,
                'suffix': 'mp3',
                'duration': 12,
              },
              {
                'id': 'so3',
                'title': 'Disc Two Opener',
                'track': 1,
                'suffix': 'flac',
                'duration': 12,
              },
              {'id': 'so2', 'title': 'Second', 'track': 2, 'suffix': 'mp3'},
              {'id': 'v1', 'title': 'Clip', 'isVideo': true},
            ],
          },
        });
      case 'getAlbum' when q['id'] != 'al1':
        return _answer(r, {
          'error': {'code': 70, 'message': 'Album not found'},
        });
      case 'getAlbum':
        return _answer(r, {
          'album': {
            'id': q['id'],
            'name': 'Debut',
            'artist': 'Band One',
            'song': [
              {
                'id': 'so3',
                'title': 'Disc Two Opener',
                'track': 1,
                'discNumber': 2,
                'suffix': 'flac',
              },
              {
                'id': 'so2',
                'title': 'Second',
                'track': 2,
                'discNumber': 1,
                'suffix': 'mp3',
                'size': 3,
              },
              {
                'id': 'so1',
                'title': 'First/Song',
                'track': 1,
                'discNumber': 1,
                'suffix': 'mp3',
              },
            ],
          },
        });
      case 'scrobble':
        if (scrobbleDown) {
          r.response.statusCode = 503;
          await r.response.close();
          return;
        }
        scrobbles.add(q);
        return _answer(r, {});
      case 'download':
        if (!canDownload) {
          return _answer(r, {
            'error': {'code': 50, 'message': 'User not authorized'},
          });
        }
        r.response
          ..headers.contentType = ContentType('audio', 'mpeg')
          ..add(utf8.encode(q['id']!));
        await r.response.close();
        return;
    }
    return _answer(r, {
      'error': {'code': 70, 'message': 'Not found'},
    });
  }
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  HttpOverrides.global = null;
  late _FakeSubsonic server;

  setUp(() async {
    server = _FakeSubsonic();
    await server.start();
  });
  tearDown(() => server.stop());

  RemoteConnection connection({String user = 'reader', String secret = 'pw'}) =>
      RemoteConnection(
        id: 'sub',
        name: 'Navidrome',
        kind: 'subsonic',
        url: '${server.base}/music/',
        username: user,
        secret: secret,
        allowLocalHttp: true,
      );

  test('browses artists, albums by year and songs by disc and track', () async {
    final client = RemoteClient(connection());
    addTearDown(client.close);
    final artists = await client.browse('');
    expect(artists.map((e) => e.name), ['Playlists', 'Band One', 'Zed']);
    final albums = await client.browse(artists[1].path);
    expect(albums.map((e) => e.name), ['Debut (2001)', 'Later (2020)']);
    final songs = await client.browse(albums.first.path);
    expect(songs.map((e) => e.name), [
      '01 First-Song.mp3',
      '02 Second.mp3',
      '01 Disc Two Opener.flac',
    ]);
    expect(songs.first.path, '/ar1/al1/so1');
  });

  test('the password never travels; each request has a fresh salt', () async {
    final client = RemoteClient(connection());
    addTearDown(client.close);
    await client.browse('');
    await client.browse('/ar1');
    expect(server.queries.any((q) => q.values.contains('pw')), isFalse);
    expect(server.queries[0]['s'], isNot(server.queries[1]['s']));
  });

  test('wrong passwords and API keys are reported; API keys work', () async {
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
    final key = RemoteClient(connection(user: '', secret: 'key-1'));
    addTearDown(key.close);
    expect(await key.browse(''), hasLength(3));
    final badKey = RemoteClient(connection(user: '', secret: 'key-2'));
    addTearDown(badKey.close);
    await expectLater(
      badKey.browse(''),
      throwsA(
        isA<RemoteException>().having(
          (e) => e.message,
          'message',
          contains('API key'),
        ),
      ),
    );
  });

  Future<(RemoteLibraryService, AppDatabase, LibraryService)> service() async {
    final dir = await Directory.systemTemp.createTemp('subsonic_import_');
    final db = AppDatabase.forTesting(NativeDatabase.memory());
    final library = LibraryService(
      db,
      storageDirectory: () async => dir,
      probeDuration: (_) async => const Duration(seconds: 10),
    );
    final remote = RemoteLibraryService(library, credentials: _Credentials());
    addTearDown(() async {
      remote.dispose();
      await db.close();
      await dir.delete(recursive: true);
    });
    await remote.connect(
      name: 'Navidrome',
      kind: 'subsonic',
      url: '${server.base}/music/',
      username: 'reader',
      secret: 'pw',
      allowLocalHttp: true,
    );
    return (remote, db, library);
  }

  test('an album imports once as music in disc and track order', () async {
    final (remote, db, library) = await service();
    final id = remote.connections.single.id;
    final bookId = await remote.download(id, '/ar1/al1', 'Debut (2001)');
    final book = (await library.getBook(bookId))!;
    expect(book.mediaType, 'music');
    expect(book.title, 'Debut', reason: 'server album name, not the label');
    expect(book.author, 'Band One');
    final paths = (jsonDecode(book.filePathsJson) as List).cast<String>();
    expect(
      [for (final p in paths) await File(p).readAsString()],
      ['so1', 'so2', 'so3'],
    );
    final downloads = server.queries.where((q) => q.containsKey('id')).length;
    expect(await remote.download(id, '/ar1/al1', 'again'), bookId);
    expect(server.queries.where((q) => q.containsKey('id')).length, downloads);
  });

  test('an account without the download role gets a clear refusal', () async {
    final (remote, db, _) = await service();
    server.canDownload = false;
    await expectLater(
      remote.download(remote.connections.single.id, '/ar1/al1', 'Debut'),
      throwsA(
        isA<RemoteException>().having(
          (e) => e.message,
          'message',
          contains('may listen but not download'),
        ),
      ),
    );
    expect(await db.select(db.books).get(), isEmpty);
  });

  test('a library that is not scanned yet is empty, not an error', () async {
    server.scanned = false;
    final client = RemoteClient(connection());
    addTearDown(client.close);
    expect(await client.browse(''), isEmpty);
    await expectLater(
      client.browse('/ar1/al9/so9'),
      throwsA(isA<RemoteException>()),
      reason: 'a missing album elsewhere is still an error',
    );
  });

  test('the direct CLI browses and downloads without the app', () async {
    final dir = await Directory.systemTemp.createTemp('direct_cli_');
    addTearDown(() => dir.delete(recursive: true));
    Future<List<Map>> run(List<String> args) async {
      final log = File('${dir.path}/out.jsonl');
      final sink = log.openWrite();
      await DirectServerCommand.run(
        [
          'subsonic',
          '${server.base}/music/',
          '--user',
          'reader',
          '--secret',
          '-',
          '--allow-local-http',
          ...args,
        ],
        secretLine: () => 'pw',
        out: sink,
      );
      await sink.close();
      return [
        for (final line in await log.readAsLines()) jsonDecode(line) as Map,
      ];
    }

    expect((await run(['browse'])).map((e) => e['name']), [
      'Playlists',
      'Band One',
      'Zed',
    ]);
    expect((await run(['info', '/ar1/al1'])).single['title'], 'Debut');
    final summary = (await run([
      'download',
      '/ar1/al1',
      '--out',
      '${dir.path}/album',
    ])).single;
    expect(summary['author'], 'Band One');
    expect((summary['files'] as List).map((f) => f['bytes']), [3, 3, 3]);
    await expectLater(
      DirectServerCommand.run([
        'subsonic',
        '${server.base}/music/',
        '--secret',
        'pw',
        'browse',
      ]),
      throwsA(isA<FormatException>()),
      reason: 'secrets only via stdin',
    );
  });

  test('finished plays are reported once, also after being offline', () async {
    final (remote, db, library) = await service();
    final id = remote.connections.single.id;
    final bookId = await remote.download(id, '/ar1/al1', 'Debut');
    final reporting = PlayReportingService(library, remote);
    addTearDown(reporting.shutdown);
    // Not enabled: nothing is queued.
    reporting.detector.onPlay((
      bookId: bookId,
      trackIndex: 1,
      startedAt: DateTime(2026, 12, 1),
    ));
    await reporting.flush();
    expect(reporting.pending, 0);

    await reporting.setEnabled(id, true);
    server.scrobbleDown = true;
    reporting.detector.onPlay((
      bookId: bookId,
      trackIndex: 1,
      startedAt: DateTime(2026, 12, 1, 8),
    ));
    await reporting.flush();
    expect(reporting.pending, 1, reason: 'kept while the server is down');
    expect(server.scrobbles, isEmpty);

    server.scrobbleDown = false;
    await reporting.flush();
    await reporting.flush();
    expect(server.scrobbles, hasLength(1));
    final sent = server.scrobbles.single;
    expect(sent['id'], 'so2', reason: 'track 2 in disc/track order');
    expect(sent['submission'], 'true');
    expect(sent['time'], '${DateTime(2026, 12, 1, 8).millisecondsSinceEpoch}');
    expect(reporting.pending, 0);

    // A restarted app reports nothing twice.
    final again = PlayReportingService(library, remote);
    addTearDown(again.shutdown);
    await again.flush();
    expect(server.scrobbles, hasLength(1));
    expect(again.enabled, {id});
  });

  test('playlists stream in their own order, each song once', () async {
    final (remote, db, library) = await service();
    final id = remote.connections.single.id;
    final root = await remote.browse(id, '/');
    expect(root.first.name, 'Playlists');
    final lists = await remote.browse(id, root.first.path);
    expect(lists.single.name, 'Road trip');
    final songs = await remote.browse(id, lists.single.path);
    expect(songs.map((e) => e.name), [
      '01 Second.mp3',
      '02 Disc Two Opener.flac',
    ]);
    final bookId = await remote.stream(id, lists.single.path, 'Road trip');
    final book = (await library.getBook(bookId))!;
    expect(book.author, 'admin');
    final tracks = await db.tracksFor(bookId);
    expect(tracks.map((t) => t.filePath.split('/').last), ['so2', 'so3']);
  });

  test('paths are validated before any request', () async {
    final client = RemoteClient(connection());
    addTearDown(client.close);
    await expectLater(
      client.browse('/ar1/../x'),
      throwsA(isA<FormatException>()),
    );
    expect(server.queries, isEmpty);
  });
}
