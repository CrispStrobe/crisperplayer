import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:just_audio/just_audio.dart';

/// Records the real just_audio method-channel traffic per native player.
class JustAudioTransport {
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
