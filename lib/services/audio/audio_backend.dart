import 'dart:async';
import 'dart:io';

import 'package:just_audio/just_audio.dart';

import '../radio/live_recording.dart';
import '../radio/live_rewinder.dart';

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

/// A backend that can play a book's tracks from HTTP(S) URLs (with range
/// requests) instead of local files. Paths passed to [AudioBackend.load] may
/// then be `http`/`https` URLs. Backends that read local files only (desktop
/// native pipelines, Apple's portable processors) report false, and
/// streamed books must be downloaded to play there.
abstract interface class RemoteStreamBackend {
  bool get supportsRemoteStreams;
}

/// A backend that can open an unbounded network stream (internet radio).
/// Desktop transports that read only local files do not implement it.
abstract interface class LiveStreamBackend {
  bool get supportsLiveStreams;

  /// Replaces the queue with one live stream, ready to play.
  /// [hls] tells that [url] is an HLS stream even if it does not look like it.
  Future<void> loadLive(Uri url, {bool hls = false});

  /// Now-playing text published by the stream (ICY `StreamTitle`), or null.
  Stream<String?> get liveTitles;
}

/// A live backend that keeps the last part of the station's broadcast, so that
/// a listener can pause, go back and return. Positions lie on the timeline of
/// its [LiveRecording]s.
abstract interface class LiveRewindBackend implements LiveStreamBackend {
  /// What is kept of the current station; null before one was opened.
  LiveRecording? get recording;

  /// The position being heard, or last heard.
  Duration? get liveHeard;

  /// Plays [url] from [at] on, if that is still kept, else the broadcast.
  Future<void> loadLiveAt(Uri url, Duration? at, {bool hls = false});

  /// Forgets the station.
  void endRecording();
}

/// just_audio on Android, iOS and macOS.
///
/// Books and albums use [player], built with the selected speed processor.
/// Apple's portable processors read downloaded files only, so when one is
/// active a live stream plays through a second, standard AVPlayer-backed
/// player created by `livePlayer`. Its streams are forwarded through the
/// same backend streams, so the coordinator never sees the swap.
class JustAudioBackend
    implements
        AudioBackend,
        AudioEffectsBackend,
        LiveRewindBackend,
        RemoteStreamBackend {
  /// The long-form player for books and albums.
  final AudioPlayer player;
  final AudioPlayer Function()? _livePlayerFactory;
  AudioPlayer? _livePlayer;
  bool _liveActive = false;

  /// Called whenever another native player starts producing audio, so system
  /// controls can follow it.
  void Function(AudioPlayer player)? onActivePlayerChanged;

  final _effects = AndroidAudioEffects();
  StreamSubscription<int?>? _sessionSubscription;
  final List<StreamSubscription<dynamic>> _forwarding = [];
  final _positions = StreamController<Duration>.broadcast(sync: true);
  final _states = StreamController<PlayerState>.broadcast(sync: true);
  final _durations = StreamController<Duration?>.broadcast(sync: true);
  final _indices = StreamController<int?>.broadcast(sync: true);
  final _titles = StreamController<String?>.broadcast(sync: true);
  double _boostDb = 0;
  String _equalizer = 'off';
  final bool _supportsSkipSilence;

  /// With [keepLive], stations that send MP3 or AAC are kept for a while, so
  /// that they can be paused and rewound.
  JustAudioBackend(
    this.player, {
    AudioPlayer Function()? livePlayer,
    this.keepLive = true,
  }) : _livePlayerFactory = livePlayer,
       _supportsSkipSilence = SpeedProcessing.supportsSkipSilence() {
    if (supportsAudioEffects) {
      _sessionSubscription = player.androidAudioSessionIdStream.listen((id) {
        unawaited(_effects.configure(id, _boostDb, _equalizer));
      });
    }
    _bind(player);
  }

  /// The native player currently producing audio.
  AudioPlayer get activePlayer => _liveActive ? _livePlayer! : player;

  /// True while a live stream plays through the separate live player.
  bool get usesSeparateLivePlayer => _liveActive;

  void _bind(AudioPlayer source) {
    for (final subscription in _forwarding) {
      unawaited(subscription.cancel());
    }
    _forwarding
      ..clear()
      ..addAll([
        source.positionStream.listen(_positions.add),
        source.playerStateStream.listen(_states.add, onError: _states.addError),
        source.durationStream.listen(_durations.add),
        source.currentIndexStream.listen(_indices.add),
        source.icyMetadataStream.listen((metadata) {
          final title = metadata?.info?.title?.trim();
          _titles.add(title == null || title.isEmpty ? null : title);
        }),
      ]);
    onActivePlayerChanged?.call(source);
  }

  Future<void> _useLongFormPlayer() async {
    if (!_liveActive) return;
    _liveActive = false;
    await _livePlayer!.stop();
    _bind(player);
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

  final bool keepLive;

  // A phone has less memory, and may pay for what it downloads in a pause.
  late final _rewinder = LiveRewinder(
    pauseLimit: _phone ? const Duration(minutes: 10) : null,
    byteLimit: _phone ? 32 << 20 : null,
    formatLimit: const Duration(seconds: 5),
    connectionTimeout: const Duration(seconds: 8),
    // Plain FLAC on Android only: the relay renumbers its frames for a
    // listener who starts mid-stream; AVPlayer cannot play FLAC streams.
    keeps: defaultTargetPlatform == TargetPlatform.android
        ? const {'audio/mpeg', 'audio/aac', 'audio/ogg', 'audio/flac'}
        : defaultTargetPlatform == TargetPlatform.iOS && !_iosPlaysOgg
        ? const {'audio/mpeg', 'audio/aac'}
        : const {'audio/mpeg', 'audio/aac', 'audio/ogg'},
  );
  static bool get _phone => defaultTargetPlatform != TargetPlatform.macOS;

  // AVPlayer rewinds Ogg through the relay on macOS 26 and iOS 26 (radio
  // test, 2026-12-15); iOS 18 refuses it ("Operation Stopped"), so earlier
  // iOS keeps MP3 and AAC stations only.
  static bool get _iosPlaysOgg => iosMajorVersion(iosVersion()) >= 26;

  /// The system version on iOS; tests stand in another.
  @visibleForTesting
  static String Function() iosVersion = () =>
      kIsWeb ? '' : Platform.operatingSystemVersion;

  /// Stations left to the platform player itself until the given time: it
  /// alone can play them, or it copes better with a weak connection.
  final _unkept = <Uri, DateTime>{};
  static const _unkeptFor = Duration(hours: 1);

  /// How long an HLS station can stand still before the platform player takes
  /// over, which adapts the quality to the connection.
  @visibleForTesting
  Duration stallLimit = const Duration(seconds: 8);
  Timer? _stallWatch;

  void _watchForStalls(Uri url) {
    const step = Duration(milliseconds: 500);
    var heard = position, still = Duration.zero;
    _stallWatch = Timer.periodic(step, (_) {
      final now = position;
      if (!playing || now != heard) {
        heard = now;
        still = Duration.zero;
      } else if ((still += step) >= stallLimit) {
        _unkept[url] = DateTime.now().add(_unkeptFor);
        endRecording();
        // The coordinator connects again.
        _states.addError(StateError('The station stalled'));
      }
    });
  }

  @override
  LiveRecording? get recording => keepLive ? _rewinder.recording : null;
  @override
  Duration? get liveHeard =>
      recording == null ? null : _rewinder.heard(position);
  @override
  void endRecording() {
    _stallWatch?.cancel();
    _stallWatch = null;
    if (keepLive) _rewinder.close();
  }

  @override
  Future<void> loadLive(Uri url, {bool hls = false}) =>
      loadLiveAt(url, null, hls: hls);

  /// What cannot be kept plays directly.
  @override
  Future<void> loadLiveAt(Uri url, Duration? at, {bool hls = false}) async {
    _stallWatch?.cancel();
    if (keepLive && !(_unkept[url]?.isAfter(DateTime.now()) ?? false)) {
      try {
        final local = await _rewinder
            .open(url, at, hls: hls)
            .timeout(const Duration(seconds: 12));
        await _playLive(
          AudioSource.uri(local),
        ).timeout(const Duration(seconds: 10));
        if (hls || url.path.toLowerCase().contains('.m3u8')) {
          _watchForStalls(url);
        }
        return;
      } on LiveOpeningCancelled {
        rethrow;
      } on PlayerInterruptedException {
        rethrow;
      } on FormatException {
        _unkept[url] = DateTime.now().add(_unkeptFor);
      } on Object {
        // Perhaps only this time; the platform player may manage.
      }
    }
    endRecording();
    await _playLive(hls ? HlsAudioSource(url) : AudioSource.uri(url));
  }

  Future<void> _playLive(AudioSource source) async {
    final factory = _livePlayerFactory;
    if (factory == null) {
      await player.setAudioSource(source);
      return;
    }
    final live = _livePlayer ??= factory();
    if (!_liveActive) {
      // Release the long-form source; the coordinator reloads it at its saved
      // place when a book or album is opened again.
      await player.stop();
      _liveActive = true;
      await live.setVolume(player.volume);
      _bind(live);
    }
    await live.setAudioSource(source);
  }

  @override
  Stream<String?> get liveTitles => _titles.stream;

  /// The standard players stream with range requests. With a portable Apple
  /// processor the long-form player reads files only.
  @override
  bool get supportsRemoteStreams => !kIsWeb && _livePlayerFactory == null;

  @override
  bool get supportsSkipSilence => _supportsSkipSilence;
  @override
  Duration get position => activePlayer.position;
  @override
  Duration? get duration => activePlayer.duration;
  @override
  int get currentIndex => activePlayer.currentIndex ?? 0;
  @override
  bool get playing => activePlayer.playing;
  @override
  Stream<Duration> get positions => _positions.stream;
  @override
  Stream<PlayerState> get states => _states.stream;
  @override
  Stream<Duration?> get durations => _durations.stream;
  @override
  Stream<int?> get indices => _indices.stream;
  @override
  Future<void> load(
    List<String> paths, {
    required int index,
    required Duration position,
  }) async {
    await _useLongFormPlayer();
    await player.setAudioSources(
      paths
          .map(
            (path) => AudioSource.uri(
              path.startsWith('https://') || path.startsWith('http://')
                  ? Uri.parse(path)
                  : Uri.file(path),
            ),
          )
          .toList(),
      initialIndex: index,
      initialPosition: position,
    );
  }

  @override
  Future<void> play() => activePlayer.play();
  @override
  Future<void> pause() => activePlayer.pause();
  @override
  Future<void> stop() => activePlayer.stop();
  @override
  Future<void> seek(Duration position, {int? index}) =>
      activePlayer.seek(position, index: index);
  @override
  Future<void> setSpeed(double speed) => activePlayer.setSpeed(speed);
  @override
  Future<void> setVolume(double volume) async {
    await player.setVolume(volume);
    await _livePlayer?.setVolume(volume);
  }

  @override
  Future<void> setSkipSilence(bool enabled) async {
    // Experimental processors cannot skip silence. Keep the saved preference
    // intact and leave the native player at its disabled default in this mode.
    if (_liveActive) return;
    if (supportsSkipSilence) await player.setSkipSilenceEnabled(enabled);
  }

  @override
  bool get shuffleModeEnabled => activePlayer.shuffleModeEnabled;
  @override
  Future<void> setShuffleMode(bool enabled) =>
      activePlayer.setShuffleModeEnabled(enabled);
  @override
  Future<void> setLoopMode(LoopMode mode) => activePlayer.setLoopMode(mode);

  @override
  Future<void> dispose() async {
    _stallWatch?.cancel();
    if (keepLive) _rewinder.dispose();
    await _sessionSubscription?.cancel();
    for (final subscription in _forwarding) {
      await subscription.cancel();
    }
    if (supportsAudioEffects) await _effects.dispose();
    await _livePlayer?.dispose();
    await player.dispose();
    await Future.wait([
      _positions.close(),
      _states.close(),
      _durations.close(),
      _indices.close(),
      _titles.close(),
    ]);
  }
}

/// The major version in [Platform.operatingSystemVersion] on iOS, such as
/// "Version 26.3 (Build 23D5103d)"; 0 if there is none.
@visibleForTesting
int iosMajorVersion(String version) =>
    int.tryParse(RegExp(r'(\d+)\.').firstMatch(version)?.group(1) ?? '') ?? 0;
