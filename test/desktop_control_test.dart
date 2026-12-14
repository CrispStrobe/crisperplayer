import 'dart:async';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'support/audio_fixture.dart';
import 'package:crisperplayer/services/audio/waveform_service.dart';
import 'package:drift/drift.dart' show Value;
import 'dart:convert';
import 'dart:io';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:crisperplayer/services/settings_service.dart';
import 'package:crisperplayer/cli/control_client.dart';
import 'package:crisperplayer/services/desktop_control_service.dart';
import 'package:flutter_test/flutter_test.dart';
import 'support/fake_embed.dart';
import 'support/playback_harness.dart';
import 'package:crisperplayer/services/transcription/passage_search_service.dart';
import 'package:crisperplayer/services/podcast/podcast_extras.dart';
import 'package:crisperplayer/services/db/app_database.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  // Exercise real loopback HTTP rather than Flutter's network stub.
  HttpOverrides.global = null;
  late PlaybackHarness h;
  late DesktopControlService server;
  late File descriptor;
  late ControlClient client;
  setUp(() async {
    h = PlaybackHarness();
    await h.init();
    descriptor = File('${h.root.path}/cli.json');
    server = DesktopControlService(
      library: h.library,
      playback: h.playback,
      descriptor: descriptor,
    );
    await server.start();
    client = ControlClient(descriptor);
  });
  tearDown(() async {
    await server.dispose();
    await h.dispose();
  });

  test(
    'CLI imports an HTTPS file and keeps playback controls available during cancellation',
    () async {
      final fixture = await writeTestWav(
        File('${h.root.path}/source.wav'),
        seconds: 1,
      );
      final bytes = await fixture.readAsBytes();
      final requested = Completer<void>();
      final release = Completer<void>();
      await server.dispose();
      server = DesktopControlService(
        library: h.library,
        playback: h.playback,
        descriptor: descriptor,
      );
      await http.runWithClient(
        server.start,
        () => MockClient((request) async {
          if (request.url.path == '/slow') {
            requested.complete();
            await release.future;
          }
          return http.Response.bytes(
            bytes,
            200,
            headers: {'content-type': 'audio/wav'},
          );
        }),
      );
      final result =
          await client.command('import-url', {
                'url': 'https://audio.example/file?signature=secret',
                'title': 'A reading',
              })
              as Map;
      expect(
        (await h.db.getBook(result['bookId'] as String))!.title,
        'A reading',
      );
      expect(
        jsonEncode(await h.db.exportAllJson()),
        isNot(contains('signature=secret')),
      );
      final importing = client.command('import-url', {
        'url': 'https://audio.example/slow',
      });
      final cancelled = expectLater(
        importing,
        throwsA(
          isA<StateError>().having(
            (e) => e.toString(),
            'message',
            contains('cancelled'),
          ),
        ),
      );
      try {
        await requested.future.timeout(const Duration(seconds: 3));
        await client.command('status').timeout(const Duration(seconds: 3));
        final response = await client.command('import-url-cancel') as Map;
        expect(response['cancelled'], isTrue);
      } finally {
        release.complete();
      }
      await cancelled;
      expect(await h.db.allBooks, hasLength(1));
    },
  );

  test(
    'waveform analysis keeps playback commands responsive and shares measured data',
    () async {
      await h.book('wave', [12]);
      final file = File('${h.root.path}/audio.wav');
      await file.writeAsBytes([1, 2, 3]);
      await h.db.replaceTracks('wave', [
        BookTracksCompanion.insert(
          bookId: 'wave',
          trackIndex: 0,
          filePath: file.path,
          durationMs: const Value(12000),
        ),
      ]);
      await h.playback.loadBook('wave');
      await server.dispose();
      final started = Completer<void>(), finish = Completer<void>();
      final waveforms = WaveformService(
        cacheDirectory: () async => Directory('${h.root.path}/waves'),
        extractor: (path, duration, progress) async {
          started.complete();
          await finish.future;
          return const AudioWaveform([.1, .5, 0], Duration(seconds: 12));
        },
      );
      server = DesktopControlService(
        library: h.library,
        playback: h.playback,
        descriptor: descriptor,
        waveforms: waveforms,
      );
      await server.start();
      final result = client.command('waveform');
      await started.future.timeout(const Duration(seconds: 3));
      try {
        await client
            .command('volume', {'value': .25})
            .timeout(const Duration(seconds: 3));
        expect((await client.command('status') as Map)['volume'], .25);
        await client.command('mute');
        expect(h.backend.volume, 0);
        await client.command('unmute');
        expect(h.backend.volume, .25);
        await client.command('settings', {
          'key': 'showWaveform',
          'value': false,
        });
        expect(
          (await client.command('settings') as Map)['showWaveform'],
          false,
        );
        final token = jsonDecode(await descriptor.readAsString())['token'];
        final port = jsonDecode(await descriptor.readAsString())['port'];
        final http = HttpClient();
        try {
          final request = await http.postUrl(
            Uri.parse('http://127.0.0.1:$port/waveform'),
          );
          request.headers.set(HttpHeaders.authorizationHeader, 'Bearer $token');
          request.write(jsonEncode({'command': 'delete', 'bookId': 'wave'}));
          final response = await request.close();
          await response.drain<void>();
          expect(response.statusCode, HttpStatus.badRequest);
          expect(await h.db.getBook('wave'), isNotNull);
        } finally {
          http.close(force: true);
        }
      } finally {
        finish.complete();
      }
      expect((await result as Map)['peaks'], [.1, .5, 0]);
      expect((await waveforms.cached(file.path))!.peaks, [.1, .5, 0]);
      waveforms.dispose();
    },
  );

  test(
    'CLI metadata, preferences, organization, reading status and queue share GUI behavior',
    () async {
      await h.book('a', [60]);
      await h.book('b', [90]);
      await client.command('book-edit', {
        'bookId': 'a',
        'changes': {
          'title': 'Edited title',
          'author': 'Author',
          'series': 'Saga',
          'seriesOrder': 2,
          'collection': 'Favorites',
        },
      });
      final books =
          await client.command('list', {
                'series': 'Saga',
                'collection': 'Favorites',
                'sort': 'series',
              })
              as List;
      expect(books, hasLength(1));
      expect(books.single['title'], 'Edited title');
      await client.command('load', {'bookId': 'a'});
      await client.command('book-settings', {
        'bookId': 'a',
        'values': {'speed': 1.75, 'seekSeconds': 15},
      });
      expect(h.backend.speed, 1.75);
      expect(h.settings.playbackSpeed, 1);
      await client.command('book-settings', {
        'bookId': 'a',
        'values': {'speed': null},
      });
      expect(h.backend.speed, 1);
      await client.command('book-cover', {
        'bookId': 'a',
        'base64': base64Encode([137, 80, 78, 71, 13, 10, 26, 10]),
      });
      expect((await h.db.getBook('a'))!.coverPath, isNotEmpty);
      await client.command('mark', {'bookId': 'a', 'status': 'finished'});
      expect(
        await client.command('list', {'filter': 'finished'}),
        hasLength(1),
      );
      await client.command('mark', {'bookId': 'a', 'status': 'unread'});
      expect((await h.db.getBook('a'))!.totalProgress, 0);
      await client.command('queue-add', {'bookId': 'a'});
      await client.command('queue-add', {'bookId': 'b', 'position': 1});
      expect(
        ((await client.command('queue') as List).first as Map)['book']['id'],
        'b',
      );
      await client.command('queue-remove', {'bookId': 'a'});
      await client.command('queue-play');
      expect(h.playback.currentBookId, 'b');
      expect(await client.command('queue'), isEmpty);
      expect(
        (await client.command('stats') as Map).containsKey('totalMs'),
        isTrue,
      );
      await expectLater(
        client.command('book-settings', {
          'bookId': 'b',
          'values': {'speed': 99},
        }),
        throwsStateError,
      );
      await expectLater(
        client.command('queue-add', {'bookId': 'missing'}),
        throwsStateError,
      );
      expect((await client.command('status') as Map)['bookId'], 'b');
    },
  );

  test(
    'CLI controls the production coordinator and persists bookmark/progress',
    () async {
      await h.book('cli-book', [30, 60]);
      expect((await client.command('list') as List).single['id'], 'cli-book');
      await client.command('play', {'bookId': 'cli-book'});
      expect(h.backend.playing, isTrue);
      await client.command('seek', {'seconds': 35});
      expect(h.backend.currentIndex, 1);
      expect(h.backend.position, const Duration(seconds: 5));
      await client.command('speed', {'value': 1.5});
      expect(h.backend.speed, 1.5);
      await client.command('bookmark', {'title': 'From CLI'});
      final bookmarks = await client.command('bookmarks') as List;
      expect(
        bookmarks.any(
          (b) => b['title'] == 'From CLI' && b['positionMs'] == 35000,
        ),
        isTrue,
      );
      await client.command('pause');
      expect(h.backend.playing, isFalse);
      final saved = (await h.db.getBook('cli-book'))!;
      expect(saved.lastPositionMs, 5000);
      expect(saved.lastPositionFilePath, '/cli-book/1.mp3');
      expect(saved.totalProgress, closeTo(35 / 90, 0.001));
      await client.command('delete', {'bookId': 'cli-book'});
      expect(await h.library.getBook('cli-book'), isNull);
      expect(await h.db.bookmarksFor('cli-book'), isEmpty);
      expect(h.playback.currentBookId, isNull);
      final empty = await client.command('status') as Map;
      expect(empty['positionMs'], 0);
      expect(empty['speed'], 1.5);
    },
  );

  test(
    'streamed import is a managed copy and rejects non-audio filenames',
    () async {
      final source = File('${h.root.path}/book.wav');
      await source.writeAsBytes(List.filled(100, 0));
      final imported = await client.importFile(source) as Map;
      await source.delete();
      final book = await h.library.getBook(imported['bookId'] as String);
      expect(book, isNotNull);
      expect(await client.command('list'), hasLength(1));
      final bad = File('${h.root.path}/not-audio.txt');
      await bad.writeAsString('test');
      await expectLater(client.importFile(bad), throwsStateError);
      expect(await h.library.allBooks(), hasLength(1));
    },
  );

  test(
    'rejects unauthenticated and browser requests without mutating playback',
    () async {
      final config = jsonDecode(await descriptor.readAsString()) as Map;
      final http = HttpClient();
      try {
        for (final origin in [false, true]) {
          final req = await http.postUrl(
            Uri.parse('http://127.0.0.1:${config['port']}/command'),
          );
          if (origin) {
            req.headers.set('Authorization', 'Bearer ${config['token']}');
            req.headers.set('Origin', 'https://example.com');
          }
          req.write(jsonEncode({'command': 'speed', 'value': 2}));
          final response = await req.close();
          expect(response.statusCode, HttpStatus.forbidden);
          await response.drain<void>();
        }
        expect(h.backend.speed, 1);
      } finally {
        http.close(force: true);
      }
    },
  );

  test(
    'invalid commands and ranges do not break subsequent requests',
    () async {
      for (final args in [
        {'command': 'speed', 'value': 0},
        {'command': 'seek', 'seconds': -1},
        {'command': 'missing'},
      ]) {
        await expectLater(
          client.command(args['command'] as String, args),
          throwsStateError,
        );
      }
      expect((await client.command('status') as Map)['status'], 'idle');
    },
  );

  test(
    'chapters, track controls, sleep and settings use the shared services',
    () async {
      await h.book('commands', [30, 60]);
      await client.command('load', {'bookId': 'commands'});
      expect(h.backend.playing, isFalse);
      expect(
        await client.command('list', {'query': 'commands', 'sort': 'title'}),
        hasLength(1),
      );
      expect(await client.command('list', {'filter': 'finished'}), isEmpty);
      await client.command('play');
      expect(await client.command('chapters'), hasLength(2));
      await client.command('chapter', {'index': 2});
      expect(h.backend.currentIndex, 1);
      await client.command('skip', {'seconds': 5});
      expect(h.backend.position.inSeconds, 5);
      await client.command('previous');
      expect(h.backend.currentIndex, 0);
      await client.command('next');
      expect(h.backend.currentIndex, 1);
      await client.command('sleep', {'seconds': 60, 'endOfChapter': true});
      expect(h.playback.sleepEndOfChapter, isTrue);
      expect(
        (await client.command('status') as Map)['sleepRemainingMs'],
        60000,
      );
      await client.command('sleep', {'extendSeconds': 300});
      expect(h.playback.sleepRemaining, const Duration(minutes: 6));
      expect(h.playback.sleepEndOfChapter, isTrue);
      await client.command('sleep', {'cancel': true});
      expect(h.playback.sleepRemaining, Duration.zero);
      await client.command('settings', {'key': 'themeMode', 'value': 'light'});
      await client.command('settings', {'key': 'seekSeconds', 'value': 60});
      expect(h.settings.themeMode, 'light');
      expect(h.playback.seekSeconds, 60);
      final before = await client.command('settings');
      await expectLater(
        client.command('settings', {'key': 'seekSeconds', 'value': 17}),
        throwsStateError,
      );
      expect(await client.command('settings'), before);
      await client.command('stop');
      expect(h.backend.playing, isFalse);
    },
  );

  test(
    'library view settings persist and leave live playback intact',
    () async {
      await h.book('view', [120]);
      await client.command('play', {'bookId': 'view'});
      await client.command('seek', {'seconds': 45});
      final before = await client.command('status') as Map;
      expect((await client.command('settings') as Map)['libraryView'], 'auto');
      for (final view in ['list', 'grid', 'auto']) {
        await client.command('settings', {'key': 'libraryView', 'value': view});
        expect(h.settings.libraryView, view);
        final preferences = await SharedPreferences.getInstance();
        await preferences.reload();
        final reloaded = SettingsService(preferences);
        expect(reloaded.libraryView, view);
        reloaded.dispose();
        final after = await client.command('status') as Map;
        expect(after['bookId'], before['bookId']);
        expect(after['positionMs'], before['positionMs']);
        expect(after['status'], before['status']);
        expect(after['speed'], before['speed']);
      }
      final settings = await client.command('settings');
      for (final invalid in ['invalid', 42]) {
        await expectLater(
          client.command('settings', {'key': 'libraryView', 'value': invalid}),
          throwsStateError,
        );
        expect(await client.command('settings'), settings);
      }
    },
  );

  test(
    'bookmark editing, seeking, history clearing and metadata restore',
    () async {
      await h.book('metadata', [60]);
      await client.command('play', {'bookId': 'metadata'});
      await client.command('seek', {'seconds': 7});
      final bookmark =
          await client.command('bookmark', {
                'title': 'Original',
                'note': 'Note',
              })
              as Map;
      final id = bookmark['bookmarkId'] as String;
      await client.command('bookmark-edit', {
        'id': id,
        'title': 'Edited',
        'note': 'Updated',
      });
      await client.command('bookmark-edit', {'id': id, 'title': 'Edited'});
      await client.command('seek', {'seconds': 1});
      await client.command('bookmark-go', {'id': id});
      expect(h.backend.position.inSeconds, 7);
      final bookmarks = await client.command('bookmarks') as List;
      expect(
        bookmarks.any(
          (row) => row['title'] == 'Edited' && row['note'] == 'Updated',
        ),
        isTrue,
      );
      await client.command('pause');
      expect(await client.command('history'), isNotEmpty);
      final backup = await client.command('export') as Map;
      await expectLater(client.command('clear-history'), throwsStateError);
      await client.command('clear-history', {'confirm': true});
      expect(await client.command('history'), isEmpty);
      await client.command('clear-bookmarks', {'confirm': true});
      expect(await client.command('bookmarks'), isEmpty);
      await client.command('restore', {'data': backup});
      expect(
        await client.command('history', {'bookId': 'metadata'}),
        isNotEmpty,
      );
      expect(
        await client.command('bookmarks', {'bookId': 'metadata'}),
        isNotEmpty,
      );
      await client.command('bookmark-delete', {'id': id});
      expect(
        (await h.db.bookmarksFor('metadata')).any((row) => row.id == id),
        isFalse,
      );
    },
  );

  test(
    'multi-file CLI import keeps natural order and cleans up failed batches',
    () async {
      final ten = File('${h.root.path}/chapter10.wav');
      final two = File('${h.root.path}/chapter2.wav');
      await ten.writeAsBytes([10]);
      await two.writeAsBytes([2]);
      final imported =
          await client.importFiles([ten, two], title: 'Book', author: 'Reader')
              as Map;
      final book = (await h.library.getBook(imported['bookId'] as String))!;
      expect(book.title, 'Book');
      expect(book.author, 'Reader');
      final paths = AppDatabase.decodePaths(book.filePathsJson);
      expect(await File(paths.first).readAsBytes(), [2]);
      expect(await File(paths.last).readAsBytes(), [10]);
      await expectLater(
        client.importFiles([ten, File('${h.root.path}/missing.wav')]),
        throwsA(isA<FileSystemException>()),
      );
      expect(await h.library.allBooks(), hasLength(1));
      await client.command('delete', {'bookId': book.id});
      expect(await two.exists(), isTrue);
    },
  );

  test(
    'library CLI dry run and import preserve book boundaries and disc order',
    () async {
      final source = Directory('${h.root.path}/source');
      for (final name in [
        'Author/Book 2/CD 10/chapter1.wav',
        'Author/Book 2/CD 2/chapter99.wav',
        'Author/Book 10/chapter.wav',
      ]) {
        final file = File('${source.path}/$name');
        await file.parent.create(recursive: true);
        await file.writeAsBytes([name.contains('CD 2/') ? 2 : 10]);
      }
      final preview = await client.importLibrary(source.path, dryRun: true);
      expect(preview['books'], hasLength(2));
      expect(await h.library.allBooks(), isEmpty);
      final result = await client.importLibrary(source.path);
      expect(result['complete'], isTrue);
      expect(result['imported'], hasLength(2));
      final books = await h.library.allBooks();
      expect(books.map((b) => b.title), containsAll(['Book 2', 'Book 10']));
      final tracks = await h.db.tracksFor(
        books.singleWhere((b) => b.title == 'Book 2').id,
      );
      expect(await File(tracks.first.filePath).readAsBytes(), [2]);
      expect(await File(tracks.last.filePath).readAsBytes(), [10]);
    },
  );

  test(
    'library import reports completed books when a later source disappears',
    () async {
      final source = Directory('${h.root.path}/source');
      for (final name in ['A', 'B']) {
        final file = File('${source.path}/$name/track.wav');
        await file.parent.create(recursive: true);
        await file.writeAsBytes([1]);
      }
      final result = await client.importLibrary(
        source.path,
        onProgress: (done, total, title) {
          if (title == 'B') File('${source.path}/B/track.wav').deleteSync();
        },
      );
      expect(result['complete'], isFalse);
      expect(result['imported'], hasLength(1));
      expect(result['failedFolder'], endsWith('/B'));
      expect((await h.library.allBooks()).single.title, 'A');
    },
  );

  test(
    'shutdown removes its descriptor and client gives a useful offline error',
    () async {
      await server.dispose();
      expect(await descriptor.exists(), isFalse);
      await expectLater(client.command('status'), throwsStateError);
    },
  );

  test('CLI marks an A–B loop and prints notes as Markdown', () async {
    await h.book('ab', [120]);
    await h.playback.loadBook('ab');
    h.backend.move(const Duration(seconds: 10));
    await h.flush();
    final a = await client.command('loop-a') as Map;
    expect(a['loopStartMs'], 10000);
    expect(a['loopEndMs'], isNull);
    h.backend.move(const Duration(seconds: 25));
    await h.flush();
    final b = await client.command('loop-b') as Map;
    expect(b['loopEndMs'], 25000);
    final cleared = await client.command('loop-clear') as Map;
    expect(cleared['loopStartMs'], isNull);

    await client.command('bookmark', {'title': 'Key *idea*'});
    final notes = await client.command('notes', {'bookId': 'ab'}) as Map;
    expect(notes['count'], 1);
    expect(notes['markdown'], contains('- **00:10** Key \\*idea\\*'));
  });

  test('CLI indexes a transcript and searches it by meaning', () async {
    await server.dispose();
    final store = await h.root.createTemp('store');
    final program = await File('${store.path}/crispembed').writeAsString('');
    final model = await File('${store.path}/minilm.gguf').writeAsString('');
    final passages = PassageSearchService(
      db: h.db,
      setup: () => EmbedderSetup(executable: program.path, model: model.path),
      storeDir: () async => store,
      start: FakeEmbed().start,
    );
    server = DesktopControlService(
      library: h.library,
      playback: h.playback,
      descriptor: descriptor,
      passages: passages,
    );
    await server.start();
    await h.book('sea', [600]);
    await h.db
        .into(h.db.transcripts)
        .insert(
          TranscriptsCompanion.insert(
            bookId: 'sea',
            sourceUrl: const Value('https://publisher.example/t.vtt'),
            cuesJson: jsonEncode([
              const TranscriptCue(
                Duration.zero,
                Duration(seconds: 9),
                'We baked bread.',
              ).toJson(),
              const TranscriptCue(
                Duration(seconds: 60),
                Duration(seconds: 70),
                'The boats left in a gale.',
              ).toJson(),
            ]),
          ),
        );

    final before =
        await client.command('passage-index-status', {'bookId': 'sea'}) as Map;
    expect(before['state'], 'none');
    expect(await client.command('passage-index', {'bookId': 'sea'}), {
      'started': 'sea',
    });
    Map status;
    do {
      await Future<void>.delayed(const Duration(milliseconds: 10));
      status =
          await client.command('passage-index-status', {'bookId': 'sea'})
              as Map;
    } while (status['running'] == true);
    expect(status['last'], {'bookId': 'sea', 'passages': 2});
    expect(status['state'], 'current');

    final hits =
        await client.command('passage-search', {
              'query': 'ships in a storm',
              'limit': 1,
            })
            as List;
    expect(hits.single['bookId'], 'sea');
    expect(hits.single['startMs'], 60000);
    expect(hits.single['text'], 'The boats left in a gale.');

    await expectLater(
      client.command('passage-search', {'query': ' '}),
      throwsA(anything),
    );
    expect(await client.command('passage-index-delete', {'bookId': 'sea'}), {
      'deleted': true,
    });
  });
}
