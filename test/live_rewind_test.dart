import 'dart:async';
import 'dart:io';

import 'package:crisperplayer/models/playback_state.dart';
import 'package:crisperplayer/services/db/app_database.dart';
import 'package:crisperplayer/services/radio/hls_audio.dart';
import 'package:crisperplayer/services/radio/live_recording.dart';
import 'package:crisperplayer/services/radio/radio_service.dart';
import 'package:crisperplayer/widgets/live_mini_player.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import 'support/playback_harness.dart';

final _aac = File(
  'packages/crisper_audio/test/fixtures/stereo_lc.aac',
).readAsBytesSync();

void main() {
  late PlaybackHarness h;
  late RewindingAudioBackend backend;
  late RadioStation station;
  late StreamController<LiveAudio> onAir;
  final burst = LiveRecording.burst;

  /// The station broadcasts about [seconds] more.
  Future<void> broadcast(int seconds) async {
    for (var i = 0; i < seconds ~/ 4; i++) {
      onAir.add((audio: _aac, title: null));
    }
    await pumpEventQueue();
  }

  Future<void> start() async {
    LiveRecording.burst = Duration.zero;
    onAir = StreamController<LiveAudio>();
    backend = RewindingAudioBackend(() => onAir.stream);
    h = PlaybackHarness(backend: backend);
    await h.init();
    station = await RadioService(
      h.db,
      now: () => h.clock,
    ).save(name: 'Test FM', streamUrl: Uri.parse('https://radio.example/live'));
  }

  Future<void> stop() async {
    LiveRecording.burst = burst;
    await h.dispose();
    await onAir.close();
  }

  Matcher about(int seconds) => isA<Duration>().having(
    (d) => d.inMilliseconds / 1000,
    'seconds',
    closeTo(seconds, 2.5),
  );

  test(
    'pause keeps the place, rewind and live move on the broadcast',
    () async {
      await start();
      addTearDown(stop);
      await h.playback.playStation(station);
      expect(h.playback.canRewindLive, isTrue);
      expect(h.playback.liveBehind, Duration.zero);
      await broadcast(100);
      backend.move(const Duration(seconds: 98));

      await h.playback.pause();
      final paused = backend.liveHeard!;
      expect(backend.recording, isNotNull);
      h.clock = h.clock.add(const Duration(seconds: 60));
      await broadcast(60);
      expect(h.playback.liveBehind, about(60));
      await h.playback.play();
      expect(h.playback.state.status, PlaybackStatus.playing);
      expect(backend.liveHeard! - paused, about(0));
      expect(h.playback.liveBehind, about(60));

      await h.playback.rewindLive(const Duration(seconds: 30));
      expect(h.playback.liveBehind, about(90));
      expect(paused - backend.liveHeard!, about(30));
      // Not further than what was kept.
      await h.playback.rewindLive(const Duration(hours: 1));
      expect(backend.liveHeard, Duration.zero);
      await h.playback.rewindLive(const Duration(seconds: -30));
      expect(backend.liveHeard, about(30));
      // Forward ends at the broadcast.
      await h.playback.rewindLive(const Duration(hours: -1));
      expect(h.playback.liveBehind, Duration.zero);
      expect(backend.liveHeard, about(158));

      await h.playback.rewindLive(const Duration(seconds: 30));
      await h.playback.goLive();
      expect(h.playback.liveBehind, Duration.zero);
      expect(h.playback.state.status, PlaybackStatus.playing);

      await h.playback.stopStation();
      expect(backend.recording, isNull);
      expect(h.playback.canRewindLive, isFalse);
      expect(onAir.hasListener, isFalse);
    },
  );

  test('the sleep timer ends the download instead of keeping it', () async {
    await start();
    addTearDown(stop);
    await h.playback.playStation(station);
    await h.playback.pause(keepStation: false);
    expect(backend.recording, isNull);
    expect(h.playback.state.status, PlaybackStatus.paused);
    expect(h.playback.liveBehind, Duration.zero);
  });

  testWidgets('buttons appear where the station is kept', (tester) async {
    await tester.runAsync(start);
    Future<void> show() async {
      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: Column(
              children: [
                LivePlayButton(
                  svc: h.playback,
                  playing: h.playback.state.isPlaying,
                ),
                LiveRewindControls(svc: h.playback),
                Text(liveStatusText(h.playback, h.playback.state)),
              ],
            ),
          ),
        ),
      );
    }

    await show();
    expect(find.byTooltip('Back 30 seconds'), findsNothing);
    await tester.runAsync(() async {
      await h.playback.playStation(station);
      await broadcast(100);
      backend.move(const Duration(seconds: 98));
    });
    await show();
    expect(find.byTooltip('Pause'), findsOneWidget);
    expect(find.text('Live'), findsOneWidget);
    expect(find.text('Back to live'), findsNothing);
    await tester.runAsync(() async {
      await tester.tap(find.byTooltip('Back 30 seconds'));
      await h.flush();
    });
    await show();
    expect(
      find.textContaining(RegExp(r'^0:(29|30|31) behind')),
      findsOneWidget,
    );
    await tester.runAsync(() async {
      await tester.tap(find.text('Back to live'));
      await h.flush();
    });
    await show();
    expect(find.text('Live'), findsOneWidget);
    await tester.pumpWidget(const SizedBox.shrink());
    await tester.runAsync(stop);
  });
}
