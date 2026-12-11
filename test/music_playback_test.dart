import 'package:flutter_test/flutter_test.dart';
import 'package:just_audio/just_audio.dart' show LoopMode;

import 'support/playback_harness.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  late PlaybackHarness h;
  setUp(() async {
    h = PlaybackHarness();
    await h.init();
    await h.book('book', [60, 60]);
    await h.book(
      'album',
      [30, 30],
      mediaType: 'music',
      albumArtist: 'The Band',
      trackTitles: ['One', 'Two'],
    );
  });
  tearDown(() => h.dispose());

  test('albums default to 1.0x and keep shuffle/repeat off books', () async {
    h.settings.playbackSpeed = 1.5;
    await h.playback.loadBook('album');
    expect(h.playback.isMusic, isTrue);
    expect(h.backend.speed, 1.0);
    expect(await h.db.chaptersFor('album'), isEmpty);

    await h.playback.play();
    await h.flush();
    await h.playback.playTrack(1);
    expect(h.backend.currentIndex, 1);
    expect(h.backend.playing, isTrue);
    expect(h.playback.currentTrackTitle, 'Two');

    await h.playback.setShuffle(true);
    expect(h.backend.shuffleModeEnabled, isTrue);
    expect(h.playback.shuffleEnabled, isTrue);
    await h.playback.setRepeatMode('all');
    expect(h.backend.loopMode, LoopMode.all);
    await h.playback.cycleRepeatMode();
    expect(h.backend.loopMode, LoopMode.one);
    await h.playback.cycleRepeatMode();
    expect(h.backend.loopMode, LoopMode.off);

    await expectLater(
      h.playback.previewReturnTrail(),
      throwsA(isA<StateError>()),
    );
    await expectLater(
      h.playback.listeningCoverage(bookId: 'album'),
      throwsA(isA<StateError>()),
    );

    await h.playback.loadBook('book');
    expect(h.playback.isMusic, isFalse);
    expect(h.backend.speed, 1.5);
    expect(h.backend.shuffleModeEnabled, isFalse);
    expect(h.backend.loopMode, LoopMode.off);
  });

  test(
    'playAlbum starts a chosen track with shuffle before playback',
    () async {
      await h.playback.playAlbum('album', trackIndex: 1, shuffle: true);
      expect(h.playback.currentBookId, 'album');
      expect(h.playback.isMusic, isTrue);
      expect(h.backend.currentIndex, 1);
      expect(h.backend.position, Duration.zero);
      expect(h.backend.shuffleModeEnabled, isTrue);
      expect(h.backend.playing, isTrue);
    },
  );

  test(
    'returning to a partially heard audiobook resumes after an album',
    () async {
      await h.playback.loadBook('book');
      await h.playback.play();
      await h.flush();
      h.backend.move(const Duration(seconds: 42));
      await h.playback.pause();
      await h.flush();
      expect((await h.db.getBook('book'))!.lastPositionMs, 42000);

      await h.playback.loadBook('album');
      await h.playback.play();
      await h.flush();
      h.backend.move(const Duration(seconds: 15));
      await h.playback.pause();
      await h.flush();
      expect((await h.db.getBook('album'))!.lastPositionMs, 15000);
      expect((await h.db.getBook('album'))!.lastPlayedAtMs, isNotNull);

      // Launch restore deliberately prefers audiobooks even though the album
      // was played more recently.
      await h.playback.restoreLastBook();
      expect(h.playback.currentBookId, 'book');
      expect(h.playback.isMusic, isFalse);
      expect(h.backend.currentIndex, 0);
      expect(h.backend.position, const Duration(seconds: 42));
      expect(await h.db.chaptersFor('book'), isNotEmpty);
    },
  );
}
