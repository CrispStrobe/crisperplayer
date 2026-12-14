// Real PBKDF2 derivation is intentionally expensive, including on shared CI CPUs.
@Timeout(Duration(minutes: 2))
library;

import 'dart:async';
import 'package:crisperplayer/models/listening_journal.dart';
import 'package:crisperplayer/cli/control_client.dart';
import 'package:crisperplayer/services/desktop_control_service.dart';
import 'dart:convert';
import 'dart:io';
import 'package:crisperplayer/services/db/app_database.dart';
import 'package:crisperplayer/services/server/remote_library_service.dart';
import 'package:crisperplayer/services/sync/folder_progress_service.dart';
import 'package:crisperplayer/services/sync/progress_record.dart';
import 'package:drift/drift.dart' hide isNull, isNotNull;
import 'package:flutter_test/flutter_test.dart';
import 'remote_library_test.dart' show MemoryCredentials;
import 'support/playback_harness.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  HttpOverrides.global = null;
  // These simulated devices deliberately use separate NativeDatabase.memory executors.
  setUpAll(() => driftRuntimeOptions.dontWarnAboutMultipleDatabases = true);
  tearDownAll(() => driftRuntimeOptions.dontWarnAboutMultipleDatabases = false);
  late HttpServer server;
  late PlaybackHarness a, b;
  late RemoteLibraryService ra, rb;
  late FolderProgressService sa, sb;
  late MemoryCredentials ca, cb;
  final files = <String, List<int>>{};
  var offline = false, openB = false;
  Completer<void>? holdListings, listingStarted;
  Future<FolderProgressService> device(
    PlaybackHarness h,
    MemoryCredentials store,
    void Function(RemoteLibraryService) save, {
    bool second = false,
  }) async {
    final audio = File('${h.root.path}/different-local-name.mp3');
    await audio.writeAsBytes(List.generate(1024, (i) => i % 251));
    await h.db
        .into(h.db.books)
        .insert(
          BooksCompanion.insert(
            id: 'book',
            title: 'Private title',
            filePathsJson: jsonEncode([audio.path]),
            addedAtMs: 0,
            totalDurationMs: const Value(100000),
          ),
        );
    await h.db
        .into(h.db.bookTracks)
        .insert(
          BookTracksCompanion.insert(
            bookId: 'book',
            trackIndex: 0,
            filePath: audio.path,
            durationMs: const Value(100000),
          ),
        );
    final remote = RemoteLibraryService(
      h.library,
      credentials: MemoryCredentials(),
    );
    save(remote);
    await remote.connect(
      name: 'DAV fixture',
      kind: 'webdav',
      url: 'http://127.0.0.1:${server.port}/dav/',
      username: 'reader',
      secret: 'fixture',
      allowLocalHttp: true,
    );
    final service = FolderProgressService(
      h.library,
      remote,
      credentials: store,
      isBookOpen: (_) => second && openB,
    );
    await service.configure(
      connectionId: remote.connections.single.id,
      folder: '/dav/sync/',
      passphrase: 'correct shared test passphrase',
    );
    return service;
  }

  Future<void> move(PlaybackHarness h, int ms) async {
    final track = (await h.db.tracksFor('book')).single;
    await h.library.updateProgress(
      'book',
      track.filePath,
      Duration(milliseconds: ms),
      Duration(milliseconds: ms),
      const Duration(seconds: 100),
    );
  }

  setUp(() async {
    holdListings = null;
    listingStarted = null;
    files.clear();
    offline = false;
    openB = false;
    server = await HttpServer.bind(InternetAddress.loopbackIPv4, 0);
    server.listen((req) async {
      expect(
        req.headers.value('authorization'),
        'Basic ${base64Encode(utf8.encode('reader:fixture'))}',
      );
      final path = req.uri.path;
      final hold = holdListings;
      if (req.method == 'PROPFIND' && hold != null) {
        if (listingStarted?.isCompleted == false) listingStarted!.complete();
        await hold.future;
      }
      if (offline) {
        req.response.statusCode = 503;
      } else if (req.method == 'PROPFIND') {
        req.response.statusCode = 207;
        final rows = files.keys
            .where((k) => k.startsWith(path))
            .map(
              (k) =>
                  '<d:response><d:href>$k</d:href><d:propstat><d:prop><d:resourcetype/><d:getcontentlength>${files[k]!.length}</d:getcontentlength></d:prop><d:status>HTTP/1.1 200 OK</d:status></d:propstat></d:response>',
            )
            .join();
        req.response.write(
          '<d:multistatus xmlns:d="DAV:"><d:response><d:href>$path</d:href><d:propstat><d:prop><d:resourcetype><d:collection/></d:resourcetype></d:prop><d:status>HTTP/1.1 200 OK</d:status></d:propstat></d:response>$rows</d:multistatus>',
        );
      } else if (req.method == 'PUT') {
        files[path] = await req.fold<List<int>>([], (a, b) => a..addAll(b));
        req.response.statusCode = 201;
      } else if (req.method == 'DELETE') {
        files.remove(path);
        req.response.statusCode = 204;
      } else if (files.containsKey(path)) {
        req.response.contentLength = files[path]!.length;
        req.response.headers.set('etag', '"${files[path]!.length}"');
        req.response.add(files[path]!);
      } else {
        req.response.statusCode = 404;
      }
      await req.response.close();
    });
    a = PlaybackHarness();
    b = PlaybackHarness();
    await a.init();
    await b.init();
    ca = MemoryCredentials();
    cb = MemoryCredentials();
    sa = await device(a, ca, (r) => ra = r);
    sb = await device(b, cb, (r) => rb = r, second: true);
  });
  tearDown(() async {
    await sa.shutdown();
    await sb.shutdown();
    ra.dispose();
    rb.dispose();
    await a.dispose();
    await b.dispose();
    await server.close(force: true);
  });
  test(
    'encrypted progress matches audio content across local paths, with no audio or titles uploaded',
    () async {
      await move(a, 12000);
      await sa.synchronize();
      expect(sa.issues, isEmpty);
      expect(files, isNotEmpty);
      for (final bytes in files.values) {
        final text = utf8.decode(bytes);
        expect(text, contains('crisperplayer-progress-v1'));
        expect(text, isNot(contains('Private title')));
        expect(text, isNot(contains('positionMs')));
      }
      await sb.synchronize();
      expect(sb.issues, isEmpty);
      expect((await b.db.getBook('book'))!.lastPositionMs, 12000);
      await move(b, 27000);
      await sb.synchronize();
      await sa.synchronize();
      expect((await a.db.getBook('book'))!.lastPositionMs, 27000);
    },
  );
  test(
    'simultaneous offline progress produces a conflict and explicit choice converges',
    () async {
      await move(a, 10000);
      await sa.synchronize();
      await sb.synchronize();
      await move(a, 20000);
      await move(b, 40000);
      await sa.synchronize();
      await sb.synchronize();
      expect(sb.conflicts['book'], isNotEmpty);
      expect((await b.db.getBook('book'))!.lastPositionMs, 40000);
      final choice = FolderProgressService.candidateId(
        sb.conflicts['book']!.first,
      );
      await sb.synchronize(resolveBookId: 'book', choice: choice);
      expect(sb.issues, isEmpty);
      expect(sb.conflicts, isEmpty);
      expect((await b.db.getBook('book'))!.lastPositionMs, 20000);
      await sa.synchronize();
      expect(sa.conflicts, isEmpty);
      expect((await a.db.getBook('book'))!.lastPositionMs, 20000);
    },
  );
  test(
    'wrong passphrase cannot read, apply or overwrite existing progress',
    () async {
      await move(a, 23000);
      await sa.synchronize();
      final original = Map<String, List<int>>.from(files);
      await sb.configure(
        connectionId: rb.connections.single.id,
        folder: '/dav/sync/',
        passphrase: 'a different incorrect password',
      );
      await sb.synchronize();
      expect(sb.issues, isNotEmpty);
      expect(files, original);
      expect((await b.db.getBook('book'))!.lastPositionMs, 0);
    },
  );
  test(
    'offline dirty progress survives restart and open books reject remote seeks',
    () async {
      await move(a, 15000);
      offline = true;
      await sa.synchronize();
      expect(sa.issues, isNotEmpty);
      await sa.shutdown();
      sa = FolderProgressService(a.library, ra, credentials: ca);
      offline = false;
      await sa.synchronize();
      expect(sa.issues, isEmpty);
      openB = true;
      await sb.synchronize();
      expect((await b.db.getBook('book'))!.lastPositionMs, 0);
      openB = false;
      await sb.synchronize();
      expect((await b.db.getBook('book'))!.lastPositionMs, 15000);
    },
  );
  test(
    'snapshot retention deletes only this device old metadata and keeps both devices latest',
    () async {
      for (final position in [1000, 2000, 3000, 4000]) {
        await move(a, position);
        await sa.synchronize();
      }
      expect(files.length, 2);
      await sb.synchronize();
      expect(files.length, 3);
      await move(a, 6000);
      await sa.synchronize();
      expect(files.length, 3);
    },
  );
  test(
    'authenticated CLI controls the same folder sync and keeps the passphrase out of status',
    () async {
      final descriptor = File('${a.root.path}/cli.json');
      final control = DesktopControlService(
        library: a.library,
        playback: a.playback,
        descriptor: descriptor,
        remote: ra,
        folderSync: sa,
      );
      await control.start();
      try {
        final client = ControlClient(descriptor);
        expect(
          (await client.command('folder-sync-status') as Map)['enabled'],
          true,
        );
        await move(a, 18000);
        await client.command('folder-sync-now');
        await sb.synchronize();
        expect((await b.db.getBook('book'))!.lastPositionMs, 18000);
        final status = jsonEncode(await client.command('folder-sync-status'));
        expect(status, isNot(contains('correct shared test passphrase')));
        await client.command('folder-sync-configure', {});
        expect(sa.enabled, isFalse);
      } finally {
        await control.dispose();
      }
    },
  );
  Future<void> mark(
    PlaybackHarness h,
    String id, {
    String title = 'Clue',
    String? note,
    String kind = 'manual',
  }) async {
    final track = (await h.db.tracksFor('book')).single;
    await h.db.insertBookmark(
      BookmarksCompanion.insert(
        id: id,
        bookId: 'book',
        title: title,
        note: Value(note),
        kind: Value(kind),
        filePath: track.filePath,
        positionMs: 42000,
        bookPositionMs: 42000,
        createdAtMs: 7,
      ),
    );
  }

  Future<Map<String, Bookmark>> marks(PlaybackHarness h) async => {
    for (final m in await h.db.bookmarksFor('book')) m.id: m,
  };

  test('manual bookmarks travel, edit and delete across devices', () async {
    await mark(a, 'm1', note: 'the butler');
    await mark(a, 'auto1', kind: 'auto');
    await sa.synchronize();
    for (final bytes in files.values) {
      expect(utf8.decode(bytes), isNot(contains('butler')));
    }
    await sb.synchronize();
    expect(sb.issues, isEmpty);
    final got = (await marks(b))['m1']!;
    expect(got.title, 'Clue');
    expect(got.note, 'the butler');
    expect(got.positionMs, 42000);
    expect(got.filePath, (await b.db.tracksFor('book')).single.filePath);
    expect((await marks(b)).keys, ['m1'], reason: 'automatic ones stay local');

    await b.db.updateBookmark('m1', 'Clue!', 'the gardener');
    await sb.synchronize();
    await sa.synchronize();
    expect((await marks(a))['m1']!.note, 'the gardener');

    await a.db.deleteBookmark('m1');
    await sa.synchronize();
    await sb.synchronize();
    expect((await marks(b)).containsKey('m1'), isFalse);
    // The deletion is not undone by a later sync of the other device.
    await sb.synchronize();
    await sa.synchronize();
    expect((await marks(a)).containsKey('m1'), isFalse);
  });

  test('offline edit beats an offline delete on both devices', () async {
    await mark(a, 'm1');
    await sa.synchronize();
    await sb.synchronize();
    offline = true;
    await a.db.updateBookmark('m1', 'Renamed', 'kept');
    await b.db.deleteBookmark('m1');
    await sa.synchronize();
    await sb.synchronize();
    offline = false;
    await sa.synchronize();
    await sb.synchronize();
    await sa.synchronize();
    for (final h in [a, b]) {
      final m = (await marks(h))['m1'];
      expect(m?.title, 'Renamed');
      expect(m?.note, 'kept');
    }
  });

  test('concurrent edits converge and keep both notes', () async {
    await mark(a, 'm1');
    await sa.synchronize();
    await sb.synchronize();
    offline = true;
    await a.db.updateBookmark('m1', 'From A', 'note A');
    await b.db.updateBookmark('m1', 'From B', 'note B');
    await sa.synchronize();
    await sb.synchronize();
    offline = false;
    await sa.synchronize();
    await sb.synchronize();
    await sa.synchronize();
    final ma = (await marks(a))['m1']!, mb = (await marks(b))['m1']!;
    expect(ma.title, mb.title);
    expect(ma.note, mb.note);
    expect(ma.note, allOf(contains('note A'), contains('note B')));
  });

  test('a journal from before bookmark sync still loads', () async {
    await move(a, 15000);
    await sa.synchronize();
    await sa.shutdown();
    final journal = File('${a.root.path}/folder-progress.json');
    final data = jsonDecode(await journal.readAsString()) as Map;
    data
      ..remove('bookmarks')
      ..remove('present');
    await journal.writeAsString(jsonEncode(data));
    sa = FolderProgressService(a.library, ra, credentials: ca);
    await mark(a, 'm1');
    await sa.synchronize();
    expect(sa.issues, isEmpty);
    await sb.synchronize();
    expect((await b.db.getBook('book'))!.lastPositionMs, 15000);
    expect((await marks(b)).keys, ['m1']);
  });

  test('slow sync does not delay authenticated pause commands', () async {
    final control = DesktopControlService(
      library: a.library,
      playback: a.playback,
      descriptor: File('${a.root.path}/responsive-cli.json'),
      remote: ra,
      folderSync: sa,
    );
    await control.start();
    final client = ControlClient(control.descriptor);
    try {
      await client.command('play', {'bookId': 'book'});
      a.backend.move(const Duration(seconds: 18));
      await a.flush();
      holdListings = Completer<void>();
      listingStarted = Completer<void>();
      final syncing = client.command('folder-sync-now');
      await listingStarted!.future.timeout(const Duration(seconds: 5));
      await client.command('pause').timeout(const Duration(seconds: 2));
      expect(a.backend.playing, isFalse);
      holdListings!.complete();
      await syncing;
    } finally {
      if (holdListings?.isCompleted == false) holdListings!.complete();
      await control.dispose();
    }
  });
  test(
    'vector clocks preserve concurrency and explicit merging dominates both branches',
    () {
      const first = ProgressRecord({'a': 1}, 0, 1000, [10000]);
      final left = first.change('a', 0, 2000, [10000]),
          right = first.change('b', 0, 3000, [10000]);
      expect(left.dominates(right), isFalse);
      expect(right.dominates(left), isFalse);
      final resolved = left.change('a', 0, 3000, [10000], right);
      expect(resolved.dominates(left), isTrue);
      expect(resolved.dominates(right), isTrue);
      expect(
        () => ProgressRecord.fromJson({
          'clock': {'a': 1},
          'index': 0,
          'positionMs': 12000,
          'durations': [10000],
        }),
        throwsFormatException,
      );
    },
  );

  group('Up next queue', () {
    /// A book with its own audio, the same on every device it is added to.
    Future<void> shelf(
      PlaybackHarness h,
      String id, {
      bool measured = true,
    }) async {
      final audio = File('${h.root.path}/$id-local.mp3');
      await audio.writeAsBytes(
        // Distinct audio per id, identical across devices.
        [...utf8.encode(id), ...List.generate(1024, (i) => i % 251)],
      );
      await h.db
          .into(h.db.books)
          .insert(
            BooksCompanion.insert(
              id: id,
              title: 'Private $id',
              filePathsJson: jsonEncode([audio.path]),
              addedAtMs: 0,
            ),
          );
      await h.db
          .into(h.db.bookTracks)
          .insert(
            BookTracksCompanion.insert(
              bookId: id,
              trackIndex: 0,
              filePath: audio.path,
              durationMs: Value(measured ? 60000 : null),
            ),
          );
    }

    Future<List<String>> queue(PlaybackHarness h) async => [
      for (final row in await h.db.queue()) row.bookId,
    ];

    test('travels in order and keeps titles out of the folder', () async {
      for (final h in [a, b]) {
        await shelf(h, 'one');
        await shelf(h, 'two');
      }
      await a.db.replaceQueue(['two', 'one']);
      await sa.synchronize();
      expect(sa.issues, isEmpty);
      for (final bytes in files.values) {
        expect(utf8.decode(bytes), isNot(contains('Private')));
      }
      await sb.synchronize();
      expect(sb.issues, isEmpty);
      expect(await queue(b), ['two', 'one']);

      // Playing one through removes it; that reaches the other device.
      await b.db.replaceQueue(['two']);
      await sb.synchronize();
      await sa.synchronize();
      expect(await queue(a), ['two']);
    });

    test('a book one device lacks keeps its place in the queue', () async {
      for (final h in [a, b]) {
        await shelf(h, 'one');
        await shelf(h, 'two');
      }
      await shelf(a, 'only-a');
      await a.db.replaceQueue(['one', 'only-a', 'two']);
      await sa.synchronize();
      await sb.synchronize();
      expect(await queue(b), ['one', 'two']);

      await b.db.replaceQueue(['two', 'one']);
      await sb.synchronize();
      await sa.synchronize();
      expect(await queue(a), ['two', 'one', 'only-a']);

      // Deleting the book here removes nobody's queue entry elsewhere.
      await a.db.deleteBook('only-a');
      await sa.synchronize();
      await shelf(b, 'only-a');
      await sb.synchronize();
      expect(await queue(b), ['two', 'one', 'only-a']);
    });

    test('offline changes on both devices converge', () async {
      for (final h in [a, b]) {
        for (final id in ['one', 'two', 'three', 'four']) {
          await shelf(h, id);
        }
      }
      await a.db.replaceQueue(['one', 'two']);
      await sa.synchronize();
      await sb.synchronize();
      expect(await queue(b), ['one', 'two']);
      offline = true;
      await a.db.replaceQueue(['two', 'three']);
      await b.db.replaceQueue(['one', 'two', 'four']);
      await sa.synchronize();
      await sb.synchronize();
      offline = false;
      await sa.synchronize();
      await sb.synchronize();
      await sa.synchronize();
      final onA = await queue(a), onB = await queue(b);
      expect(onA, onB);
      expect(onA.toSet(), {
        'two',
        'three',
        'four',
      }, reason: 'one stays removed');
    });

    test('unmeasured books stay queued where they were', () async {
      for (final h in [a, b]) {
        await shelf(h, 'one');
        await shelf(h, 'two');
      }
      await shelf(b, 'new', measured: false);
      await b.db.replaceQueue(['new', 'one']);
      await sb.synchronize();
      await a.db.replaceQueue(['two', 'one']);
      await sa.synchronize();
      await sb.synchronize();
      final onB = await queue(b);
      expect(onB.first, 'new');
      expect(onB.toSet(), {'new', 'one', 'two'});
    });
  });

  group('listening map roaming', () {
    Future<void> heard(PlaybackHarness h, int fromS, int toS) async {
      final track = (await h.db.tracksFor('book')).single;
      await h.db.mergeCoverageRange(
        bookId: 'book',
        filePath: track.filePath,
        startMs: fromS * 1000,
        endMs: toS * 1000,
      );
    }

    Future<List<(int, int)>> map(PlaybackHarness h) async => [
      for (final r in await h.db.coverageFor('book'))
        (r.startMs ~/ 1000, r.endMs ~/ 1000),
    ];

    int snapshotsOf(String device) =>
        files.keys.where((k) => k.contains('crisper-state-$device-')).length;

    test('stays on the device unless both choose to share it', () async {
      await heard(a, 0, 10);
      await sa.synchronize();
      await sb.setShareCoverage(true);
      await sb.synchronize();
      expect(await map(b), isEmpty);
      expect(sa.status()['shareCoverage'], isFalse);
    });

    test('shared maps join without filling gaps', () async {
      await sa.setShareCoverage(true);
      await sb.setShareCoverage(true);
      await heard(a, 0, 10);
      await heard(b, 50, 60);
      await sa.synchronize();
      await sb.synchronize();
      await sa.synchronize();
      expect(await map(a), [(0, 10), (50, 60)]);
      expect(await map(b), [(0, 10), (50, 60)]);
      // Nothing changes on a quiet round.
      await sb.synchronize();
      await sa.synchronize();
      expect(await map(a), [(0, 10), (50, 60)]);
      expect(sa.issues, isEmpty);
    });

    test('clearing history on one device clears the shared map', () async {
      await sa.setShareCoverage(true);
      await sb.setShareCoverage(true);
      await heard(a, 0, 10);
      await sa.synchronize();
      await sb.synchronize();
      expect(await map(b), [(0, 10)]);
      await a.db.clearHistoryForBook('book');
      await heard(a, 70, 80);
      await sa.synchronize();
      await sb.synchronize();
      expect(await map(b), [(70, 80)]);
      // B does not bring the old range back.
      await sa.synchronize();
      expect(await map(a), [(70, 80)]);
    });

    test('turning sharing off leaves no snapshot with the map', () async {
      await sa.setShareCoverage(true);
      await heard(a, 0, 10);
      await sa.synchronize();
      await heard(a, 20, 30);
      await sa.synchronize();
      final device = files.keys
          .map((k) => RegExp(r'crisper-state-([a-f0-9-]{36})-').firstMatch(k))
          .whereType<RegExpMatch>()
          .first[1]!;
      expect(snapshotsOf(device), 2);
      await sa.setShareCoverage(false);
      await sa.synchronize();
      expect(snapshotsOf(device), 1, reason: 'older copies removed');
      expect(await map(a), [(0, 10), (20, 30)], reason: 'the local map stays');
      await sb.setShareCoverage(true);
      await sb.synchronize();
      expect(await map(b), isEmpty);
    });
  });

  group('listening journal roaming', () {
    var n = 0;
    Future<String> listened(PlaybackHarness h, int at, {int to = 10}) async {
      final track = (await h.db.tracksFor('book')).single;
      final id = '00000000-0000-4000-8000-${(++n).toString().padLeft(12, '0')}';
      await h.db.saveJournalEntry(
        ListeningJournalEntry.fromJson({
          'id': id,
          'bookId': 'book',
          'kind': 'played',
          'bookTitle': 'Private title',
          'chapterTitle': 'Secret chapter',
          'filePath': track.filePath,
          'startMs': 0,
          'endMs': to * 1000,
          'startedAtMs': at,
          'endedAtMs': at + to * 1000,
          'utcOffsetMinutes': 60,
          'speed': 1.0,
        }),
      );
      return id;
    }

    Future<Map<String, JournalRecord>> entries(PlaybackHarness h) async => {
      for (final r in await h.db.select(h.db.listeningJournal).get()) r.id: r,
    };

    test('stays on the device unless both choose to share it', () async {
      await sa.setShareJournal(true);
      await listened(a, 1000);
      await sa.synchronize();
      await sb.synchronize();
      expect(await entries(b), isEmpty);
      expect(sb.status()['shareJournal'], isFalse);
    });

    test('entries travel and grow, mapped to local files', () async {
      await sa.setShareJournal(true);
      await sb.setShareJournal(true);
      final id = await listened(a, 1000);
      await sa.synchronize();
      await sb.synchronize();
      final got = (await entries(b))[id]!;
      expect(got.filePath, (await b.db.tracksFor('book')).single.filePath);
      expect(got.bookTitle, 'Private title', reason: 'from B\'s library');
      expect(got.chapterTitle, isNull, reason: 'titles are not synced');
      expect(got.utcOffsetMinutes, 60);

      // The same passage continues playing on A.
      final track = (await a.db.tracksFor('book')).single;
      await a.db.saveJournalEntry(
        ListeningJournalEntry.fromJson({
          'id': id,
          'bookId': 'book',
          'kind': 'played',
          'filePath': track.filePath,
          'startMs': 0,
          'endMs': 40000,
          'startedAtMs': 1000,
          'endedAtMs': 41000,
          'utcOffsetMinutes': 60,
          'speed': 1.0,
        }),
      );
      await sa.synchronize();
      await sb.synchronize();
      expect((await entries(b))[id]!.endMs, 40000);
    });

    test(
      'clearing the journal on one device clears it on the others',
      () async {
        await sa.setShareJournal(true);
        await sb.setShareJournal(true);
        final old = await listened(a, 1000);
        await sa.synchronize();
        await sb.synchronize();
        expect((await entries(b)).keys, contains(old));
        await a.db.clearHistoryForBook('book');
        final later = await listened(a, 5000000);
        await sa.synchronize();
        await sb.synchronize();
        expect((await entries(b)).keys, [later]);
        await sb.synchronize();
        await sa.synchronize();
        expect((await entries(a)).keys, [
          later,
        ], reason: 'B does not restore it');
      },
    );

    test('turning sharing off removes it from the folder', () async {
      await sa.setShareJournal(true);
      await listened(a, 1000);
      await sa.synchronize();
      await listened(a, 2000);
      await sa.synchronize();
      await sa.setShareJournal(false);
      await sa.synchronize();
      await sb.setShareJournal(true);
      await sb.synchronize();
      expect(await entries(b), isEmpty);
      expect(await entries(a), hasLength(2), reason: 'the local journal stays');
    });
  });
}
