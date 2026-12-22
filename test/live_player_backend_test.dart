import 'dart:async';
import 'dart:io';

import 'package:crisperplayer/services/audio/audio_backend.dart';
import 'package:crisperplayer/services/audio/speed_processing.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:just_audio/just_audio.dart';

import 'support/fake_station.dart';

/// Records the real just_audio method-channel traffic per native player.
class _Transport {
  final configurations = <String, Map<Object?, Object?>?>{};
  final calls = <String, List<String>>{};
  final loads = <String, List<Object?>>{};
  final _channels = <MethodChannel>[];
  final _messenger =
      TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger;

  void install() {
    _handle(const MethodChannel('com.ryanheise.audio_session'), (_) async {
      return null;
    });
    _handle(const MethodChannel('com.ryanheise.just_audio.methods'), (
      call,
    ) async {
      if (call.method != 'init') return <String, Object?>{};
      final request = Map<Object?, Object?>.from(call.arguments as Map);
      final id = request['id']! as String;
      configurations[id] = request['audioLoadConfiguration'] as Map?;
      calls[id] = [];
      for (final name in ['events', 'data']) {
        _handle(
          MethodChannel('com.ryanheise.just_audio.$name.$id'),
          (_) async => null,
        );
      }
      _handle(MethodChannel('com.ryanheise.just_audio.methods.$id'), (
        call,
      ) async {
        calls[id]!.add(call.method);
        if (call.method == 'load') {
          (loads[id] ??= []).add((call.arguments as Map)['audioSource']);
          // just_audio completes a load once the native player reports it.
          await report(id, ProcessingState.ready);
          return {'duration': null};
        }
        return <String, Object?>{};
      });
      return <String, Object?>{};
    });
  }

  /// What the native player says about itself.
  Future<void> report(String id, ProcessingState state) =>
      _messenger.handlePlatformMessage(
        'com.ryanheise.just_audio.events.$id',
        const StandardMethodCodec().encodeSuccessEnvelope({
          'processingState': state.index,
          'updateTime': DateTime.now().millisecondsSinceEpoch,
          'updatePosition': 0,
          'bufferedPosition': 0,
          'duration': null,
          'currentIndex': 0,
        }),
        null,
      );

  void _handle(
    MethodChannel channel,
    Future<Object?> Function(MethodCall) handler,
  ) {
    _channels.add(channel);
    _messenger.setMockMethodCallHandler(channel, handler);
  }

  void close() {
    for (final channel in _channels) {
      _messenger.setMockMethodCallHandler(channel, null);
    }
  }
}

AudioPlayer _player(AudioLoadConfiguration? configuration) => AudioPlayer(
  handleInterruptions: false,
  handleAudioSessionActivation: false,
  audioLoadConfiguration: configuration,
);

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  tearDown(() {
    debugDefaultTargetPlatformOverride = null;
    SpeedProcessing.configureAppleForStartup(
      'timeDomain',
      platform: TargetPlatform.iOS,
    );
  });

  test('Apple processors play radio on the long-form player', () {
    debugDefaultTargetPlatformOverride = TargetPlatform.iOS;
    for (final mode in ['timeDomain', 'spectral']) {
      SpeedProcessing.configureAppleForStartup(mode);
      expect(SpeedProcessing.needsSeparateLivePlayer, isFalse, reason: mode);
    }
    SpeedProcessing.configureAppleForStartup('bungee');
    expect(SpeedProcessing.needsSeparateLivePlayer, isTrue);
    debugDefaultTargetPlatformOverride = TargetPlatform.android;
    expect(SpeedProcessing.needsSeparateLivePlayer, isFalse);
  });

  test(
    'a portable Apple processor hands radio to a standard player and back',
    () async {
      debugDefaultTargetPlatformOverride = TargetPlatform.iOS;
      SpeedProcessing.configureAppleForStartup('sonic');
      final transport = _Transport()..install();
      final active = <AudioPlayer>[];
      final main = _player(SpeedProcessing.audioLoadConfiguration);
      final backend = JustAudioBackend(
        main,
        livePlayer: () => _player(SpeedProcessing.liveLoadConfiguration),
      )..onActivePlayerChanged = active.add;
      try {
        await backend.load(['/book.mp3'], index: 0, position: Duration.zero);
        await backend.setVolume(.4);
        final mainId = transport.configurations.keys.single;
        final darwin = transport.configurations[mainId]!['darwinLoadControl'];
        expect((darwin as Map)['portableSpeedProcessor'], 'sonic');

        await backend.loadLive(Uri.parse('https://radio.example/live'));
        expect(backend.usesSeparateLivePlayer, isTrue);
        final liveId = transport.configurations.keys.firstWhere(
          (id) => id != mainId,
        );
        final liveDarwin =
            transport.configurations[liveId]!['darwinLoadControl'] as Map;
        expect(liveDarwin['portableSpeedProcessor'], isNull);
        expect(
          transport.loads[liveId]!.single.toString(),
          contains('https://radio.example/live'),
        );
        expect(transport.loads[mainId], hasLength(1));
        expect(main.processingState, ProcessingState.idle);
        expect(backend.activePlayer.volume, .4);
        expect(active.last, same(backend.activePlayer));
        expect(active.last, isNot(same(main)));

        await backend.load(['/book.mp3'], index: 0, position: Duration.zero);
        expect(backend.usesSeparateLivePlayer, isFalse);
        // just_audio's stop releases the native live player entirely.
        expect(active[active.length - 2].processingState, ProcessingState.idle);
        // After a stop just_audio creates a fresh native player; it must keep
        // the selected portable processor for the book.
        final reopened = transport.configurations.keys.last;
        expect(reopened, isNot(anyOf(mainId, liveId)));
        expect(
          (transport.configurations[reopened]!['darwinLoadControl']
              as Map)['portableSpeedProcessor'],
          'sonic',
        );
        expect(transport.loads[reopened], hasLength(1));
        expect(active.last, same(main));
      } finally {
        await backend.dispose();
        transport.close();
      }
    },
  );

  test('without a live factory radio uses the long-form player', () async {
    final transport = _Transport()..install();
    final backend = JustAudioBackend(_player(null));
    try {
      await backend.loadLive(Uri.parse('https://radio.example/live'));
      expect(backend.usesSeparateLivePlayer, isFalse);
      expect(transport.configurations, hasLength(1));
      expect(transport.loads.values.single, hasLength(1));
    } finally {
      await backend.dispose();
      transport.close();
    }
  });

  group('a kept station', () {
    late _Transport transport;
    late JustAudioBackend backend;
    setUp(() {
      // The test binding answers every request with an error; stations are real.
      HttpOverrides.global = null;
      transport = _Transport()..install();
      backend = JustAudioBackend(_player(null));
    });
    tearDown(() async {
      await backend.dispose();
      transport.close();
    });
    String loaded() => transport.loads.values.last.last.toString();

    test('plays through the relay, goes back, and is forgotten', () async {
      final station = await FakeStation.mp3();
      addTearDown(station.close);
      await backend.loadLive(station.url);
      final recording = backend.recording!;
      expect(await recording.format, 'audio/mpeg');
      expect(loaded(), isNot(contains(station.url.toString())));
      expect(loaded(), contains('http://127.0.0.1:'));

      await backend.loadLiveAt(station.url, Duration.zero);
      expect(backend.recording, same(recording));
      expect(backend.liveHeard, lessThan(const Duration(seconds: 1)));
      expect(station.listeners, 1);

      backend.endRecording();
      expect(backend.recording, isNull);
      expect(backend.liveHeard, isNull);
    });

    test('an Ogg Opus station is kept, except before iOS 26', () async {
      final station = await FakeStation.opus();
      addTearDown(station.close);
      await backend.loadLive(station.url);
      expect(await backend.recording!.format, 'audio/ogg');
      expect(loaded(), isNot(contains(station.url.toString())));

      // AVPlayer rewinds Ogg through the relay from iOS 26, not on iOS 18.
      debugDefaultTargetPlatformOverride = TargetPlatform.iOS;
      final version = JustAudioBackend.iosVersion;
      addTearDown(() {
        debugDefaultTargetPlatformOverride = null;
        JustAudioBackend.iosVersion = version;
      });
      JustAudioBackend.iosVersion = () => 'Version 18.6 (Build 22G86)';
      final old = JustAudioBackend(_player(null));
      addTearDown(old.dispose);
      await old.loadLive(station.url);
      expect(old.recording, isNull);
      expect(loaded(), contains(station.url.toString()));

      JustAudioBackend.iosVersion = () => 'Version 26.3 (Build 23D5103d)';
      final recent = JustAudioBackend(_player(null));
      addTearDown(recent.dispose);
      await recent.loadLive(station.url);
      expect(await recent.recording!.format, 'audio/ogg');

      expect(iosMajorVersion('Version 26.3 (Build 23D5103d)'), 26);
      expect(iosMajorVersion('Version 18.6 (Build 22G86)'), 18);
      expect(iosMajorVersion(''), 0);
    });

    test('a FLAC station is kept on Android only', () async {
      final station = await FakeStation.flac();
      addTearDown(station.close);
      await backend.loadLive(station.url);
      expect(await backend.recording!.format, 'audio/flac');
      expect(loaded(), isNot(contains(station.url.toString())));

      for (final platform in [TargetPlatform.iOS, TargetPlatform.macOS]) {
        debugDefaultTargetPlatformOverride = platform;
        final version = JustAudioBackend.iosVersion;
        JustAudioBackend.iosVersion = () => 'Version 26.3 (Build 23D5103d)';
        final apple = JustAudioBackend(_player(null));
        try {
          await apple.loadLive(station.url);
          expect(apple.recording, isNull, reason: '$platform');
        } finally {
          await apple.dispose();
          debugDefaultTargetPlatformOverride = null;
          JustAudioBackend.iosVersion = version;
        }
      }
    });

    test('another format plays directly, and is not tried again', () async {
      final station = await FakeStation.other();
      addTearDown(station.close);
      for (var i = 0; i < 2; i++) {
        final watch = Stopwatch()..start();
        await backend.loadLive(station.url);
        expect(loaded(), contains(station.url.toString()));
        expect(backend.recording, isNull);
        if (i == 1) expect(watch.elapsed, lessThan(const Duration(seconds: 2)));
      }
    });

    test('an HLS station that stalls goes to the platform player', () async {
      final station = await FakeStation.hls();
      addTearDown(station.close);
      final errors = <Object>[];
      final states = backend.states.listen((_) {}, onError: errors.add);
      addTearDown(states.cancel);
      backend.stallLimit = const Duration(seconds: 1);
      await backend.loadLive(station.url, hls: true);
      expect(await backend.recording!.format, 'audio/aac');
      expect(loaded(), contains('/live'));
      expect(loaded(), isNot(contains('.m3u8')));
      // Paused: nothing moves, and nothing is wrong.
      await Future<void>.delayed(const Duration(milliseconds: 1700));
      expect(errors, isEmpty);
      expect(backend.recording, isNotNull);
      unawaited(backend.play());
      await Future<void>.delayed(const Duration(milliseconds: 1700));
      expect(errors, isEmpty);
      await transport.report(
        transport.loads.keys.last,
        ProcessingState.buffering,
      );
      while (errors.isEmpty) {
        await Future<void>.delayed(const Duration(milliseconds: 100));
      }
      expect(errors.single.toString(), contains('stalled'));
      expect(backend.recording, isNull);
      await backend.loadLive(station.url, hls: true);
      expect(loaded(), contains(station.url.toString()));
      expect(loaded(), contains('hls'));
      expect(backend.recording, isNull);
    });

    test('a refused connection goes to the platform player', () async {
      final station = await FakeStation.mp3();
      final url = station.url;
      await station.close();
      await backend.loadLive(url);
      expect(backend.recording, isNull);
      expect(loaded(), contains(url.toString()));
    });
  });
}
