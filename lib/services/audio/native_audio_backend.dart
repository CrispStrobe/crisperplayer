import 'dart:async';
import 'dart:io';

import 'package:crisper_audio/crisper_audio.dart';
import 'package:just_audio/just_audio.dart'
    show LoopMode, PlayerState, ProcessingState;

import '../radio/live_recording.dart';
import '../server/stream_proxy.dart';
import 'audio_backend.dart';

/// Desktop transport. Dart owns decoding, seeking and the DSP pipeline; native
/// code owns the output callback. No just_audio desktop platform is registered.
///
/// Streamed books play too (CP-02d): every remote URL goes through the
/// loopback [StreamProxy], which owns TLS and stall timeouts, and the
/// decoder reads it with bounded range requests.
class NativeAudioBackend
    implements AudioBackend, RemoteStreamBackend, LiveRewindBackend {
  final NativeAudioPlayer _player;
  final _positions = StreamController<Duration>.broadcast(sync: true);
  final _states = StreamController<PlayerState>.broadcast(sync: true);
  final _durations = StreamController<Duration?>.broadcast(sync: true);
  final _indices = StreamController<int?>.broadcast(sync: true);
  final _titles = StreamController<String?>.broadcast(sync: true);
  late final StreamSubscription<NativeAudioSnapshot> _snapshotSubscription;
  late final StreamSubscription<NativeAudioError> _errorSubscription;
  NativeAudioSnapshot? _previous;
  Future<void>? _disposing;

  NativeAudioBackend({
    NativeSpeedEngine engine = NativeSpeedEngine.sonic,
    NativeAudioPlayer? player,
  }) : _player = player ?? NativeAudioPlayer(engine: engine) {
    _snapshotSubscription = _player.snapshots.listen(_onSnapshot);
    _errorSubscription = _player.errors.listen(_states.addError);
  }

  void _onSnapshot(NativeAudioSnapshot next) {
    final previous = _previous;
    _previous = next;
    if (next.index != previous?.index) _indices.add(next.index);
    if (next.duration != previous?.duration || next.live != previous?.live) {
      _durations.add(next.live ? null : next.duration);
    }
    if (next.live && next.title != previous?.title) _titles.add(next.title);
    if (next.position != previous?.position || next.index != previous?.index) {
      _positions.add(next.position);
    }
    if (next.state != previous?.state || next.playing != previous?.playing) {
      _states.add(_playerState(next));
    }
  }

  @override
  bool get supportsSkipSilence => false;
  @override
  bool get supportsRemoteStreams => true;
  @override
  bool get supportsLiveStreams => true;
  @override
  Stream<String?> get liveTitles => _titles.stream;

  /// Internet radio: MP3 or AAC stations, including HLS, through the loopback
  /// relay like every remote URL, recorded so that it can be rewound.
  @override
  Future<void> loadLive(Uri url, {bool hls = false}) =>
      loadLiveAt(url, null, hls: hls);

  final _stations = HttpClient()
    ..connectionTimeout = const Duration(seconds: 15)
    ..autoUncompress = false;
  Uri? _recordedUrl;
  Duration _liveFrom = Duration.zero;
  int _openings = 0;

  @override
  LiveRecording? recording;

  @override
  Duration? get liveHeard =>
      recording == null ? null : _liveFrom + _player.position;

  @override
  Future<void> loadLiveAt(Uri url, Duration? at, {bool hls = false}) async {
    var current = recording;
    final kept =
        current != null &&
        url == _recordedUrl &&
        (at == null ? !current.done : at >= current.start && at < current.end);
    if (!kept) {
      endRecording();
      at = null;
      final opening = ++_openings;
      current = await LiveRecording.open(_stations, url, hls: hls);
      if (opening != _openings) {
        current.close();
        throw StateError('The station was closed while it was opened');
      }
      recording = current;
      _recordedUrl = url;
    }
    _liveFrom = current.positionFor(at ?? current.live);
    final local = await StreamProxy.instance.registerRecording(
      current,
      _liveFrom,
    );
    await _transport(_player.loadLive(local));
  }

  @override
  void endRecording() {
    _openings++;
    recording?.close();
    recording = null;
    _recordedUrl = null;
  }

  /// A path the decoder can open: files and loopback URLs as they are, any
  /// other http(s) URL through the loopback relay.
  static Future<String> playable(
    String path, {
    bool live = false,
    bool hls = false,
  }) async {
    final uri = Uri.tryParse(path);
    if (uri == null || (uri.scheme != 'http' && uri.scheme != 'https')) {
      return path;
    }
    if (uri.scheme == 'http' &&
        (uri.host == '127.0.0.1' || uri.host == 'localhost')) {
      return path;
    }
    final name = uri.pathSegments.isEmpty ? 'audio' : uri.pathSegments.last;
    return (await StreamProxy.instance.register(
      uri,
      const {},
      name: name,
      live: live,
      hls: hls,
    )).toString();
  }

  @override
  Duration get position => _player.position;
  @override
  Duration? get duration => _player.snapshot.live ? null : _player.duration;
  @override
  int get currentIndex => _player.index ?? 0;
  @override
  bool get playing => _player.playing;
  @override
  Stream<Duration> get positions => _positions.stream;
  @override
  Stream<PlayerState> get states => Stream<PlayerState>.multi((controller) {
    // Initialization can fail before PlaybackService subscribes. Each listener
    // receives the current transport state/error as well as subsequent events.
    final subscription = _states.stream.listen(
      controller.addSync,
      onError: controller.addErrorSync,
      onDone: controller.closeSync,
    );
    controller.onCancel = subscription.cancel;
    final current = _player.snapshot;
    controller.add(_playerState(current));
    if (current.error != null) controller.addError(current.error!);
  }, isBroadcast: true);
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
    final playablePaths = [for (final p in paths) await playable(p)];
    await _transport(
      _player.load(playablePaths, index: index, position: position),
    );
  }

  @override
  Future<void> play() => _transport(_player.play());
  @override
  Future<void> pause() => _transport(_player.pause());
  @override
  Future<void> stop() => _transport(_player.stop());
  @override
  Future<void> seek(Duration position, {int? index}) =>
      _transport(_player.seek(position, index: index));
  @override
  Future<void> setSpeed(double speed) => _transport(_player.setSpeed(speed));
  @override
  Future<void> setVolume(double volume) =>
      _transport(_player.setVolume(volume));
  @override
  Future<void> setSkipSilence(bool enabled) async {}
  // The desktop transport owns a fixed file queue. Album shuffle/repeat are
  // provided by the mobile just_audio backend; keep the saved preference valid
  // on desktop instead of failing playback.
  @override
  bool get shuffleModeEnabled => false;
  @override
  Future<void> setShuffleMode(bool enabled) async {}
  @override
  Future<void> setLoopMode(LoopMode mode) async {}

  Future<void> _transport<T>(Future<T> operation) async {
    try {
      await operation;
    } on NativeAudioCancelled {
      // A newer transport request owns playback. Real decoder/output failures
      // still reject the command and arrive on the states stream.
    }
  }

  PlayerState _playerState(NativeAudioSnapshot snapshot) =>
      PlayerState(snapshot.playing, switch (snapshot.state) {
        NativeAudioState.idle => ProcessingState.idle,
        NativeAudioState.loading => ProcessingState.loading,
        NativeAudioState.buffering => ProcessingState.buffering,
        NativeAudioState.ready => ProcessingState.ready,
        NativeAudioState.completed => ProcessingState.completed,
      });

  @override
  Future<void> dispose() => _disposing ??= _dispose();

  Future<void> _dispose() async {
    endRecording();
    _stations.close(force: true);
    try {
      await _player.dispose();
    } finally {
      await _snapshotSubscription.cancel();
      await _errorSubscription.cancel();
      await Future.wait([
        _positions.close(),
        _states.close(),
        _durations.close(),
        _indices.close(),
        _titles.close(),
      ]);
    }
  }
}
