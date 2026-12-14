import 'package:crisperplayer/models/playback_state.dart';
import 'package:crisperplayer/services/audio/playback_service.dart';
import 'package:crisperplayer/services/db/app_database.dart';
import 'package:crisperplayer/services/server/stream_locator.dart';
import 'package:drift/drift.dart' hide isNull;
import 'package:flutter_test/flutter_test.dart';

import 'support/playback_harness.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  group('StreamLocator', () {
    test('round-trips and rejects unsafe input', () {
      const locator = StreamLocator('conn-1', '/lib/item 7/ino-a');
      final text = locator.toString();
      expect(text, startsWith('crisper-remote://conn-1/'));
      final parsed = StreamLocator.tryParse(text)!;
      expect(parsed.connectionId, 'conn-1');
      expect(parsed.path, '/lib/item 7/ino-a');
      expect(StreamLocator.tryParse('/local/file.mp3'), isNull);
      expect(StreamLocator.tryParse('crisper-remote://c/../etc'), isNull);
      expect(StreamLocator.tryParse('crisper-remote://bad id/x'), isNull);
    });

    test('redacts tokens and keys from text', () {
      final text = StreamLocator.redact(
        'Failed https://h/rest/stream?id=1&u=me&t=abcdef&s=123456 and '
        'https://h/api/items/1/file/2?token=eyJhbGc.secret and '
        'https://plex/library/parts/1/f.mp3?X-Plex-Token=plexsecret',
      );
      expect(text, isNot(contains('plexsecret')));
      expect(text, isNot(contains('abcdef')));
      expect(text, isNot(contains('123456')));
      expect(text, isNot(contains('eyJhbGc')));
      expect(text, contains('id=1'));
    });
  });

  group('playing a streamed book', () {
    late PlaybackHarness h;
    late List<String> resolvedFor;
    var generation = 0;

    setUp(() async {
      h = PlaybackHarness();
      await h.init();
      resolvedFor = [];
      generation = 0;
      h.playback.streamResolver = (bookId) async {
        resolvedFor.add(bookId);
        generation++;
        return [
          for (var i = 0; i < 2; i++)
            Uri.parse('https://server.test/t$i?token=secret-$generation'),
        ];
      };
      // A streamed two-track book, 10 s per track, resumed in track 2.
      final locators = [
        for (var i = 0; i < 2; i++)
          StreamLocator('conn', '/lib/b/t$i').toString(),
      ];
      await h.db.upsertBook(
        BooksCompanion.insert(
          id: 'b',
          title: 'Streamed',
          filePathsJson: AppDatabase.encodePaths(locators),
          addedAtMs: 0,
          totalDurationMs: const Value(20000),
          lastPositionFilePath: Value(locators[1]),
          lastPositionMs: const Value(4000),
        ),
      );
      await h.db.replaceTracks('b', [
        for (var i = 0; i < 2; i++)
          BookTracksCompanion.insert(
            bookId: 'b',
            trackIndex: i,
            filePath: locators[i],
            durationMs: const Value(10000),
          ),
      ]);
    });
    tearDown(() => h.dispose());

    test('resolves fresh URLs and resumes at the saved place', () async {
      await h.playback.loadBook('b');
      expect(resolvedFor, ['b']);
      expect(h.backend.paths, [
        'https://server.test/t0?token=secret-1',
        'https://server.test/t1?token=secret-1',
      ]);
      expect(h.backend.currentIndex, 1);
      expect(h.backend.position, const Duration(seconds: 4));
      expect(h.playback.isStreaming, isTrue);
      expect(h.playback.canStream, isTrue);
    });

    test('a file-only backend refuses with a download hint', () async {
      h.backend.supportsRemoteStreams = false;
      expect(h.playback.canStream, isFalse);
      await expectLater(
        h.playback.loadBook('b'),
        throwsA(isA<StreamUnavailableException>()),
      );
      expect(h.playback.state.status, PlaybackStatus.error);
      expect(h.playback.state.error, contains('Download it'));
      expect(resolvedFor, isEmpty, reason: 'no request without a player');
    });

    test('a broken stream reconnects once at the same place, and errors '
        'never show the token', () async {
      await h.playback.loadBook('b');
      h.backend.position = const Duration(seconds: 7);
      h.backend.fail(
        StateError('401 at https://server.test/t1?token=secret-1'),
      );
      await h.flush();
      expect(resolvedFor, ['b', 'b'], reason: 'fresh URLs were fetched');
      expect(h.backend.paths.first, contains('secret-2'));
      expect(h.backend.currentIndex, 1);
      expect(h.backend.position, const Duration(seconds: 7));
      expect(h.playback.state.status, isNot(PlaybackStatus.error));

      // A second failure within 30 seconds is reported, without the token.
      h.backend.fail(
        StateError('401 at https://server.test/t1?token=secret-2'),
      );
      await h.flush();
      expect(h.playback.state.status, PlaybackStatus.error);
      expect(h.playback.state.error, isNot(contains('secret-2')));
      expect(resolvedFor, hasLength(2));
    });
  });
}
