import 'package:audio_session/audio_session.dart';
import 'package:flutter_test/flutter_test.dart';

import 'support/playback_harness.dart';

/// Calls, alarms and other apps interrupt; unplugged headphones end output.
void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  late PlaybackHarness h;
  setUp(() async {
    h = PlaybackHarness();
    await h.init();
    await h.book('a', [600]);
    await h.playback.loadBook('a');
  });
  tearDown(() => h.dispose());

  Future<void> settle() => pumpEventQueue(times: 50);

  AudioInterruptionEvent began(AudioInterruptionType type) =>
      AudioInterruptionEvent(true, type);
  AudioInterruptionEvent ended(AudioInterruptionType type) =>
      AudioInterruptionEvent(false, type);

  test('an interruption pauses, and playback resumes when it ends', () async {
    await h.playback.play();
    h.playback.onAudioInterruption(began(AudioInterruptionType.pause));
    await settle();
    expect(h.backend.playing, isFalse);
    h.playback.onAudioInterruption(ended(AudioInterruptionType.pause));
    await settle();
    expect(h.backend.playing, isTrue);
  });

  test('a book that was paused stays paused after an interruption', () async {
    h.playback.onAudioInterruption(began(AudioInterruptionType.pause));
    await settle();
    h.playback.onAudioInterruption(ended(AudioInterruptionType.pause));
    await settle();
    expect(h.backend.playing, isFalse);
  });

  test('an interruption whose kind is unknown is not resumed', () async {
    await h.playback.play();
    h.playback.onAudioInterruption(began(AudioInterruptionType.unknown));
    await settle();
    h.playback.onAudioInterruption(ended(AudioInterruptionType.unknown));
    await settle();
    expect(h.backend.playing, isFalse);
  });

  test(
    'unplugged headphones pause for good: a later end does not resume',
    () async {
      await h.playback.play();
      h.playback.onAudioInterruption(began(AudioInterruptionType.duck));
      await settle();
      h.playback.onAudioOutputLost();
      await settle();
      expect(h.backend.playing, isFalse);
      h.playback.onAudioInterruption(ended(AudioInterruptionType.duck));
      await settle();
      expect(h.backend.playing, isFalse);
    },
  );

  test('a pause by unplugging keeps the place', () async {
    await h.playback.play();
    h.backend.move(const Duration(seconds: 42));
    h.playback.onAudioOutputLost();
    await settle();
    expect(h.backend.playing, isFalse);
    expect(h.backend.position, const Duration(seconds: 42));
  });
}
