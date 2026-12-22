import 'dart:async';
import 'dart:io';

import 'package:crisperplayer/services/audio/audio_backend.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:integration_test/integration_test.dart';
import 'package:just_audio/just_audio.dart';

import '../test/support/fake_station.dart';

/// The platform's own player hears a kept station through the local relay.
void main() {
  IntegrationTestWidgetsFlutterBinding.ensureInitialized();
  for (final (name, open) in [
    ('MP3', FakeStation.mp3),
    ('AAC', FakeStation.aac),
    ('HLS', FakeStation.hls),
    ('Opus', FakeStation.opus),
    ('FLAC', FakeStation.flac),
  ]) {
    testWidgets(
      'the platform player pauses and rewinds $name radio',
      (tester) async {
        await tester.runAsync(() async {
          final station = await open();
          final backend = JustAudioBackend(AudioPlayer());
          Object? failure;
          final states = backend.states.listen(
            (_) {},
            onError: (Object error) => failure = error,
          );
          Future<void> hears(Duration wanted) async {
            final from = backend.liveHeard!;
            unawaited(backend.play());
            final waited = Stopwatch()..start();
            while (backend.liveHeard! - from < wanted) {
              if (failure != null) fail('$failure');
              if (waited.elapsed > const Duration(seconds: 40)) {
                fail('heard only ${backend.liveHeard! - from} from $from');
              }
              await Future<void>.delayed(const Duration(milliseconds: 100));
            }
          }

          try {
            await backend.loadLive(station.url);
            expect(backend.recording, isNotNull);
            await hears(const Duration(seconds: 3));

            final paused = backend.liveHeard!;
            await backend.stop();
            await Future<void>.delayed(const Duration(seconds: 2));
            await backend.loadLiveAt(station.url, paused);
            expect(
              (backend.liveHeard! - paused).inMilliseconds.abs(),
              lessThan(1000),
            );
            await hears(const Duration(seconds: 2));

            await backend.loadLiveAt(station.url, Duration.zero);
            expect(backend.liveHeard!.inMilliseconds, lessThan(1000));
            await hears(const Duration(seconds: 2));
            // One download throughout.
            if (!station.isHls) expect(station.listeners, 1);
          } finally {
            await states.cancel();
            await backend.dispose();
            await station.close();
          }
        });
      },
      timeout: const Timeout(Duration(minutes: 4)),
      // Before iOS 26, iOS keeps MP3 and AAC stations only; see
      // JustAudioBackend.
      skip:
          (name == 'Opus' &&
              Platform.isIOS &&
              iosMajorVersion(Platform.operatingSystemVersion) < 26) ||
          // Plain FLAC is kept on Android only: AVPlayer cannot play it.
          (name == 'FLAC' && !Platform.isAndroid),
    );
  }
}
