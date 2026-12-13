import 'dart:async';

import 'package:just_audio/just_audio.dart';

import 'android_audio_effects.dart';
import 'speed_processing.dart';

import 'package:flutter/foundation.dart';

/// The player boundary used by playback coordination and its regression tests.
abstract interface class AudioBackend {
  bool get supportsSkipSilence;
  Duration get position;
  Duration? get duration;
  int get currentIndex;
  bool get playing;
  Stream<Duration> get positions;
  Stream<PlayerState> get states;
  Stream<Duration?> get durations;
  Stream<int?> get indices;
  Future<void> load(
    List<String> paths, {
    required int index,
    required Duration position,
  });
  Future<void> play();
  Future<void> pause();
  Future<void> stop();
  Future<void> seek(Duration position, {int? index});
  Future<void> setSpeed(double speed);
  Future<void> setVolume(double volume);
  Future<void> setSkipSilence(bool enabled);
  bool get shuffleModeEnabled;
  Future<void> setShuffleMode(bool enabled);
  Future<void> setLoopMode(LoopMode mode);
  Future<void> dispose();
}

/// A backend that can open an unbounded network stream (internet radio).
/// Desktop transports that read only local files do not implement it.
abstract interface class LiveStreamBackend {
  bool get supportsLiveStreams;

  /// Replaces the queue with one live stream, ready to play.
  Future<void> loadLive(Uri url);

  /// Now-playing text published by the stream (ICY `StreamTitle`), or null.
  Stream<String?> get liveTitles;
}

class JustAudioBackend
    implements AudioBackend, AudioEffectsBackend, LiveStreamBackend {
  final AudioPlayer player;
  final _effects = AndroidAudioEffects();
  StreamSubscription<int?>? _sessionSubscription;
  double _boostDb = 0;
  String _equalizer = 'off';
  final bool _supportsSkipSilence;
  JustAudioBackend(this.player)
    : _supportsSkipSilence = SpeedProcessing.supportsSkipSilence() {
    if (supportsAudioEffects) {
      _sessionSubscription = player.androidAudioSessionIdStream.listen((id) {
        unawaited(_effects.configure(id, _boostDb, _equalizer));
      });
    }
  }
  @override
  bool get supportsAudioEffects =>
      !kIsWeb && defaultTargetPlatform == TargetPlatform.android;
  @override
  String? get audioEffectsError => _effects.error;
  @override
  Future<void> setAudioEffects({
    required double boostDb,
    required String equalizer,
  }) async {
    _boostDb = boostDb;
    _equalizer = equalizer;
    if (supportsAudioEffects) {
      await _effects.configure(
        player.androidAudioSessionId,
        boostDb,
        equalizer,
      );
    }
  }

  @override
  bool get supportsLiveStreams => !kIsWeb;
  @override
  Future<void> loadLive(Uri url) async {
    await player.setAudioSource(AudioSource.uri(url));
  }

  @override
  Stream<String?> get liveTitles => player.icyMetadataStream.map((metadata) {
    final title = metadata?.info?.title?.trim();
    return title == null || title.isEmpty ? null : title;
  });

  @override
  bool get supportsSkipSilence => _supportsSkipSilence;
  @override
  Duration get position => player.position;
  @override
  Duration? get duration => player.duration;
  @override
  int get currentIndex => player.currentIndex ?? 0;
  @override
  bool get playing => player.playing;
  @override
  Stream<Duration> get positions => player.positionStream;
  @override
  Stream<PlayerState> get states => player.playerStateStream;
  @override
  Stream<Duration?> get durations => player.durationStream;
  @override
  Stream<int?> get indices => player.currentIndexStream;
  @override
  Future<void> load(
    List<String> paths, {
    required int index,
    required Duration position,
  }) async {
    await player.setAudioSources(
      paths.map((path) => AudioSource.uri(Uri.file(path))).toList(),
      initialIndex: index,
      initialPosition: position,
    );
  }

  @override
  Future<void> play() => player.play();
  @override
  Future<void> pause() => player.pause();
  @override
  Future<void> stop() => player.stop();
  @override
  Future<void> seek(Duration position, {int? index}) =>
      player.seek(position, index: index);
  @override
  Future<void> setSpeed(double speed) => player.setSpeed(speed);
  @override
  Future<void> setVolume(double volume) => player.setVolume(volume);
  @override
  Future<void> setSkipSilence(bool enabled) async {
    // Experimental processors cannot skip silence. Keep the saved preference
    // intact and leave the native player at its disabled default in this mode.
    if (supportsSkipSilence) await player.setSkipSilenceEnabled(enabled);
  }

  @override
  bool get shuffleModeEnabled => player.shuffleModeEnabled;
  @override
  Future<void> setShuffleMode(bool enabled) =>
      player.setShuffleModeEnabled(enabled);
  @override
  Future<void> setLoopMode(LoopMode mode) => player.setLoopMode(mode);

  @override
  Future<void> dispose() async {
    await _sessionSubscription?.cancel();
    if (supportsAudioEffects) await _effects.dispose();
    await player.dispose();
  }
}
