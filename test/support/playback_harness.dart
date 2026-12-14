import 'dart:async';
import 'dart:io';

import 'package:crisperplayer/services/audio/audio_backend.dart';
import 'package:crisperplayer/services/audio/android_audio_effects.dart';
import 'package:crisperplayer/services/audio/playback_service.dart';
import 'package:crisperplayer/services/bookmark_service.dart';
import 'package:crisperplayer/services/db/app_database.dart';
import 'package:crisperplayer/services/history_service.dart';
import 'package:crisperplayer/services/library_service.dart';
import 'package:crisperplayer/services/radio/hls_audio.dart';
import 'package:crisperplayer/services/radio/live_recording.dart';
import 'package:crisperplayer/services/settings_service.dart';
import 'package:drift/drift.dart';
import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart' show pumpEventQueue;
import 'package:just_audio/just_audio.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// Implements the native player's completion semantics: play stays pending until
/// paused or stopped. Tests exercise the real coordinator and database above it.
class FakeAudioBackend
    implements
        AudioBackend,
        AudioEffectsBackend,
        LiveStreamBackend,
        RemoteStreamBackend {
  @override
  bool supportsLiveStreams = true;
  @override
  bool supportsRemoteStreams = true;
  int loads = 0;

  /// The native player reports a failure (lost connection, 401, decoder).
  void fail(Object error) => _states.addError(error);
  final _liveTitles = StreamController<String?>.broadcast(sync: true);
  @override
  Stream<String?> get liveTitles => _liveTitles.stream;
  Uri? liveUrl;
  int liveLoads = 0;
  bool failLive = false;
  @override
  Future<void> loadLive(Uri url, {bool hls = false}) async {
    liveLoads++;
    if (failLive) throw StateError('Connection refused');
    liveUrl = url;
    paths = [];
    currentIndex = 0;
    position = Duration.zero;
    duration = null;
    playing = false;
    _states.add(PlayerState(false, ProcessingState.ready));
  }

  /// The station publishes a new ICY StreamTitle.
  void title(String? value) => _liveTitles.add(value);

  /// The server closes the live stream while it plays.
  void drop() {
    playing = false;
    _playback?.complete();
    _playback = null;
    _states.add(PlayerState(false, ProcessingState.completed));
  }

  @override
  bool get supportsAudioEffects => true;
  @override
  String? get audioEffectsError => null;
  double boostDb = 0;
  String equalizer = 'off';
  @override
  Future<void> setAudioEffects({
    required double boostDb,
    required String equalizer,
  }) async {
    this.boostDb = boostDb;
    this.equalizer = equalizer;
  }

  @override
  bool get supportsSkipSilence => true;
  final _positions = StreamController<Duration>.broadcast(sync: true);
  final _states = StreamController<PlayerState>.broadcast(sync: true);
  final _durations = StreamController<Duration?>.broadcast(sync: true);
  final _indices = StreamController<int?>.broadcast(sync: true);
  @override
  Duration position = Duration.zero;
  @override
  Duration? duration;
  @override
  int currentIndex = 0;
  @override
  bool playing = false;
  double speed = 1;
  double volume = 1;
  bool skipSilence = false;
  @override
  bool shuffleModeEnabled = false;
  LoopMode loopMode = LoopMode.off;
  bool failLoad = false;
  bool disposed = false;
  Completer<void>? _playback;
  List<String> paths = [];
  @override
  Stream<Duration> get positions => _positions.stream;
  @override
  Stream<PlayerState> get states => _states.stream;
  @override
  Stream<Duration?> get durations => _durations.stream;
  @override
  Stream<int?> get indices => _indices.stream;
  void move(Duration position, {int? index}) {
    if (index != null) {
      currentIndex = index;
      _indices.add(index);
    }
    this.position = position;
    _positions.add(position);
  }

  void complete() {
    _states.add(PlayerState(playing, ProcessingState.completed));
  }

  void buffer() {
    _states.add(PlayerState(playing, ProcessingState.buffering));
  }

  void ready() {
    _states.add(PlayerState(playing, ProcessingState.ready));
  }

  @override
  Future<void> load(
    List<String> paths, {
    required int index,
    required Duration position,
  }) async {
    if (failLoad) throw StateError('Decoder failed');
    loads++;
    this.paths = paths;
    currentIndex = index;
    this.position = position;
    playing = false;
    _indices.add(index);
    _positions.add(position);
    _states.add(PlayerState(false, ProcessingState.ready));
  }

  @override
  Future<void> play() {
    if (playing) return Future.value();
    playing = true;
    _playback = Completer<void>();
    ready();
    return _playback!.future;
  }

  @override
  Future<void> pause() async {
    playing = false;
    _playback?.complete();
    _playback = null;
    _states.add(PlayerState(false, ProcessingState.ready));
  }

  @override
  Future<void> stop() async {
    await pause();
  }

  @override
  Future<void> seek(Duration position, {int? index}) async {
    move(position, index: index);
  }

  @override
  Future<void> setSpeed(double speed) async {
    this.speed = speed;
  }

  @override
  Future<void> setVolume(double volume) async {
    this.volume = volume;
  }

  @override
  Future<void> setSkipSilence(bool enabled) async {
    skipSilence = enabled;
  }

  @override
  Future<void> setShuffleMode(bool enabled) async {
    shuffleModeEnabled = enabled;
  }

  @override
  Future<void> setLoopMode(LoopMode mode) async {
    loopMode = mode;
  }

  @override
  Future<void> dispose() async {
    disposed = true;
    _playback?.complete();
    _playback = null;
    await _positions.close();
    await _states.close();
    await _durations.close();
    await _indices.close();
    await _liveTitles.close();
  }
}

/// A live backend that keeps what the station sent: [recording] is fed by the
/// test, and playing from a position starts there.
class RewindingAudioBackend extends FakeAudioBackend
    implements LiveRewindBackend {
  RewindingAudioBackend(this.source);
  final Stream<LiveAudio> Function() source;
  @override
  LiveRecording? recording;
  Duration _from = Duration.zero;
  @override
  Duration? get liveHeard => recording == null ? null : _from + position;
  @override
  Future<void> loadLiveAt(Uri url, Duration? at, {bool hls = false}) async {
    final current = recording ??= LiveRecording.of(source());
    await pumpEventQueue();
    _from = current.positionFor(at ?? current.live);
    await loadLive(url, hls: hls);
  }

  @override
  void endRecording() {
    recording?.close();
    recording = null;
  }
}

class PlaybackHarness {
  PlaybackHarness({FakeAudioBackend? backend})
    : backend = backend ?? FakeAudioBackend();
  final db = AppDatabase.forTesting(NativeDatabase.memory());
  final FakeAudioBackend backend;
  final Directory root = Directory.systemTemp.createTempSync('crisper_test_');
  late final SettingsService settings;
  late final LibraryService library;
  late final PlaybackService playback;
  DateTime clock = DateTime(2026);
  Future<void> init({Map<String, Object> preferences = const {}}) async {
    SharedPreferences.setMockInitialValues(preferences);
    settings = SettingsService(await SharedPreferences.getInstance());
    library = LibraryService(
      db,
      storageDirectory: () async => root,
      probeDuration: (_) async => null,
    );
    playback = PlaybackService(
      db: db,
      library: library,
      bookmarks: BookmarkService(db),
      history: HistoryService(db),
      backend: backend,
      settings: settings,
      now: () => clock,
    );
    await playback.init();
  }

  Future<void> book(
    String id,
    List<int> durationSeconds, {
    String mediaType = 'audiobook',
    String albumArtist = '',
    List<String>? trackTitles,
  }) async {
    final music = mediaType == 'music';
    final paths = List.generate(durationSeconds.length, (i) => '/$id/$i.mp3');
    await db.upsertBook(
      BooksCompanion.insert(
        id: id,
        title: id,
        author: const Value('Author'),
        mediaType: Value(mediaType),
        albumArtist: Value(albumArtist),
        filePathsJson: AppDatabase.encodePaths(paths),
        addedAtMs: 0,
        totalDurationMs: Value(durationSeconds.fold(0, (a, b) => a + b) * 1000),
      ),
    );
    await db.replaceTracks(id, [
      for (var i = 0; i < paths.length; i++)
        BookTracksCompanion.insert(
          bookId: id,
          trackIndex: i,
          filePath: paths[i],
          durationMs: Value(durationSeconds[i] * 1000),
          trackTitle: Value(trackTitles?[i]),
          trackNumber: Value(music ? i + 1 : null),
          discNumber: Value(music ? 1 : null),
        ),
    ]);
    var start = 0;
    await db.replaceChapters(id, [
      if (!music)
        for (var i = 0; i < paths.length; i++)
          ChaptersCompanion.insert(
            id: '$id-$i',
            bookId: id,
            title: 'Chapter $i',
            startMs: start,
            endMs: start += durationSeconds[i] * 1000,
            filePath: Value(paths[i]),
            trackIndex: Value(i),
          ),
    ]);
  }

  /// Lifecycle flush is a public command and waits behind pending player events.
  Future<void> flush() => playback.handleAppPaused();
  Future<void> dispose() async {
    await playback.dispose();
    await db.close();
    settings.dispose();
    await root.delete(recursive: true);
  }
}
