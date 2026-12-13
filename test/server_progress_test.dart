import 'dart:io';

import 'package:crisperplayer/services/db/app_database.dart';
import 'package:crisperplayer/services/library_service.dart';
import 'package:crisperplayer/services/server/credential_store.dart';
import 'package:crisperplayer/services/server/remote_library_service.dart';
import 'package:crisperplayer/services/sync/server_progress_service.dart';
import 'package:drift/drift.dart' show Value;
import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';

import 'support/fake_audiobookshelf.dart';

class _Credentials implements ServerCredentialStore {
  String? value;
  @override
  Future<String?> read() async => value;
  @override
  Future<void> write(String value) async => this.value = value;
  @override
  Future<void> delete() async => value = null;
}

/// One device: its own library, server connection and progress sync.
class _Device {
  final AppDatabase db = AppDatabase.forTesting(NativeDatabase.memory());
  late final Directory dir;
  late final LibraryService library;
  late final RemoteLibraryService remote;
  late final ServerProgressService sync;
  String? open;
  late String bookId;

  Future<void> start(FakeAudiobookshelf server) async {
    dir = await Directory.systemTemp.createTemp('abs_sync_');
    library = LibraryService(
      db,
      storageDirectory: () async => dir,
      probeDuration: (_) async => const Duration(seconds: 12),
    );
    remote = RemoteLibraryService(library, credentials: _Credentials());
    sync = ServerProgressService(
      library,
      remote,
      isBookOpen: (id) => id == open,
    );
    await remote.connect(
      name: 'Shelf',
      kind: 'audiobookshelf',
      url: '${server.base}/abs/',
      username: 'reader',
      secret: 'pw',
      allowLocalHttp: true,
    );
    bookId = await remote.stream(
      remote.connections.single.id,
      '/lib-books/item-7',
      'Book',
    );
    await sync.setEnabled(remote.connections.single.id, true);
  }

  /// Sets the local place: track [index], [seconds] into it.
  Future<void> listenTo(int index, int seconds) async {
    final tracks = await db.tracksFor(bookId);
    await library.updateProgress(
      bookId,
      tracks[index].filePath,
      Duration(seconds: seconds),
      Duration(seconds: index * 12 + seconds),
      const Duration(seconds: 24),
      isPlaying: false,
    );
  }

  Future<({int index, int ms})> place() async {
    final book = (await library.getBook(bookId))!;
    final tracks = await db.tracksFor(bookId);
    return (
      index: tracks.indexWhere((t) => t.filePath == book.lastPositionFilePath),
      ms: book.lastPositionMs,
    );
  }

  Future<void> dispose() async {
    await sync.shutdown();
    remote.dispose();
    await db.close();
    await dir.delete(recursive: true);
  }
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  HttpOverrides.global = null;
  late FakeAudiobookshelf server;
  late _Device a, b;

  setUp(() async {
    server = FakeAudiobookshelf();
    await server.start();
    a = _Device();
    b = _Device();
    await a.start(server);
    await b.start(server);
  });
  tearDown(() async {
    await a.dispose();
    await b.dispose();
    await server.stop();
  });

  test('two clients resume the same book across a track boundary', () async {
    await a.listenTo(1, 5); // book time 17 s, in the second track
    await a.sync.synchronize();
    expect(server.progress['item-7']!['currentTime'], 17);
    await b.sync.synchronize();
    expect(await b.place(), (index: 1, ms: 5000));
    expect(b.sync.conflicts, isEmpty);
  });

  test('simultaneous changes need a choice, and the choice is kept', () async {
    await a.listenTo(1, 5);
    await a.sync.synchronize();
    await b.sync.synchronize();
    await a.listenTo(1, 8); // 20 s
    await b.listenTo(0, 3); // 3 s
    await a.sync.synchronize();
    await b.sync.synchronize();
    expect(b.sync.conflicts, {b.bookId});
    expect(await b.place(), (index: 0, ms: 3000), reason: 'nothing moved');
    expect(server.progress['item-7']!['currentTime'], 20);

    await b.sync.synchronize(bookId: b.bookId, choice: 'local');
    expect(b.sync.conflicts, isEmpty);
    expect(server.progress['item-7']!['currentTime'], 3);
    await a.sync.synchronize();
    expect(await a.place(), (index: 0, ms: 3000));
  });

  test('replayed session uploads never count listening twice', () async {
    // Listening after sync was enabled.
    final ended = DateTime.now().add(const Duration(seconds: 10));
    await a.db
        .into(a.db.listeningHistory)
        .insert(
          ListeningHistoryCompanion.insert(
            id: 'h1',
            bookId: a.bookId,
            startedAtMs: ended
                .subtract(const Duration(seconds: 10))
                .millisecondsSinceEpoch,
            endedAtMs: Value(ended.millisecondsSinceEpoch),
            startMs: const Value(2000),
            endMs: const Value(12000),
            listenedMs: const Value(10000),
          ),
        );
    await a.listenTo(1, 0); // 12 s
    await a.sync.synchronize();
    await a.sync.synchronize();
    expect(server.sessions, hasLength(1));
    expect(server.listeningSeconds, 10);

    // A device that lost its sync record uploads again: still one session.
    final again = ServerProgressService(a.library, a.remote);
    final file = File('${a.dir.path}/abs-progress.json');
    await file.delete();
    await again.setEnabled(a.remote.connections.single.id, true);
    // Re-enabling starts a new window; include the old row explicitly.
    await a.db
        .update(a.db.listeningHistory)
        .write(
          ListeningHistoryCompanion(
            startedAtMs: Value(DateTime.now().millisecondsSinceEpoch + 1000),
          ),
        );
    await again.synchronize();
    expect(server.sessions, hasLength(1));
    expect(server.listeningSeconds, 10);
    // The agreed place was written last, so no session overrode it.
    expect(server.progress['item-7']!['currentTime'], 12);
    await again.shutdown();
  });

  test('remote progress never moves an open book', () async {
    await a.listenTo(1, 5);
    await a.sync.synchronize();
    b.open = b.bookId;
    await b.sync.synchronize();
    expect(await b.place(), (index: -1, ms: 0), reason: 'not moved');
    expect(b.sync.issues[b.bookId], contains('Close this book'));
    await expectLater(
      b.sync.synchronize(bookId: b.bookId, choice: 'remote'),
      throwsA(isA<StateError>()),
    );
    b.open = null;
    await b.sync.synchronize();
    expect(await b.place(), (index: 1, ms: 5000));
  });

  test('only Audiobookshelf connections can be enabled', () async {
    await expectLater(
      a.sync.setEnabled('missing', true),
      throwsA(isA<FormatException>()),
    );
  });
}
