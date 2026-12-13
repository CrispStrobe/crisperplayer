import 'package:crisperplayer/services/audio/audio_backend.dart';
import 'package:crisperplayer/services/audio/speed_processing.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:just_audio/just_audio.dart';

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
          await _messenger.handlePlatformMessage(
            'com.ryanheise.just_audio.events.$id',
            const StandardMethodCodec().encodeSuccessEnvelope({
              'processingState': 3,
              'updateTime': DateTime.now().millisecondsSinceEpoch,
              'updatePosition': 0,
              'bufferedPosition': 0,
              'duration': null,
              'currentIndex': 0,
            }),
            null,
          );
          return {'duration': null};
        }
        return <String, Object?>{};
      });
      return <String, Object?>{};
    });
  }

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
}
