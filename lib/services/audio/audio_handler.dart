import 'media_library.dart';
import 'dart:async';
import 'package:audio_service/audio_service.dart';
import 'package:just_audio/just_audio.dart';

/// Publishes native media controls. Every command delegates to PlaybackService.
class CrisperAudioHandler extends BaseAudioHandler
    with QueueHandler, SeekHandler {
  AudioPlayer player;
  MediaLibrary? library;
  StreamSubscription<PlaybackEvent>? _events;
  Future<void> Function()? _play,
      _pause,
      _stop,
      _next,
      _previous,
      _forward,
      _backward;
  Future<void> Function(Duration)? _seek;
  Future<void> Function(int, [Duration])? _seekIndex;
  Future<void> Function(double)? _speed;
  CrisperAudioHandler(this.player) {
    _listen();
  }

  /// Follows another native player, such as the separate live-radio player.
  void bindPlayer(AudioPlayer next) {
    if (identical(next, player) && _events != null) return;
    player = next;
    _listen();
  }

  void _listen() {
    unawaited(_events?.cancel());
    final player = this.player;
    _events = player.playbackEventStream.listen(
      (event) {
        // A live station has nothing to seek or skip through.
        final live = mediaItem.value?.isLive == true;
        playbackState.add(
          PlaybackState(
            controls: [
              if (!live) MediaControl.rewind,
              if (player.playing) MediaControl.pause else MediaControl.play,
              if (!live) MediaControl.fastForward,
              MediaControl.stop,
            ],
            systemActions: live
                ? const {}
                : const {
                    MediaAction.seek,
                    MediaAction.seekForward,
                    MediaAction.seekBackward,
                  },
            androidCompactActionIndices: live ? const [0, 1] : const [0, 1, 2],
            processingState: _reported(player.processingState),
            playing: player.playing,
            updatePosition: player.position,
            bufferedPosition: player.bufferedPosition,
            speed: player.speed,
            queueIndex: event.currentIndex,
          ),
        );
      },
      onError: (Object error) {
        playbackState.add(
          playbackState.value.copyWith(
            processingState: AudioProcessingState.error,
            errorCode: 1,
            errorMessage: error.toString(),
          ),
        );
      },
    );
  }

  void setDelegates({
    required Future<void> Function() onPlay,
    required Future<void> Function() onPause,
    required Future<void> Function() onStop,
    required Future<void> Function(Duration) onSeek,
    required Future<void> Function() onSkipNext,
    required Future<void> Function() onSkipPrev,
    required Future<void> Function(int, [Duration]) onSeekIndex,
    required Future<void> Function(double) onSpeed,
    required Future<void> Function() onForward,
    required Future<void> Function() onBackward,
  }) {
    _play = onPlay;
    _pause = onPause;
    _stop = onStop;
    _seek = onSeek;
    _next = onSkipNext;
    _previous = onSkipPrev;
    _seekIndex = onSeekIndex;
    _speed = onSpeed;
    _forward = onForward;
    _backward = onBackward;
  }

  /// An idle player with something still loaded is reported as paused.
  ///
  /// audio_service ends the media session as soon as it sees idle: on iOS it
  /// clears Now Playing and drops the remote-command handlers. A paused live
  /// station stops its player (the recording continues without it), so
  /// reporting idle would make iOS send the next Play, from an AirPlay
  /// speaker, headphones or the lock screen, to whichever app played before.
  /// Only an emptied queue or [stop] ends the session.
  AudioProcessingState _reported(ProcessingState state) => switch (state) {
    ProcessingState.idle when mediaItem.value != null =>
      AudioProcessingState.ready,
    ProcessingState.idle => AudioProcessingState.idle,
    ProcessingState.loading => AudioProcessingState.loading,
    ProcessingState.buffering => AudioProcessingState.buffering,
    ProcessingState.ready => AudioProcessingState.ready,
    ProcessingState.completed => AudioProcessingState.completed,
  };

  Future<void> setQueueItems(List<MediaItem> items) async {
    queue.add(List.unmodifiable(items));
    mediaItem.add(items.isEmpty ? null : items.first);
    if (items.isEmpty &&
        playbackState.value.processingState != AudioProcessingState.idle) {
      playbackState.add(
        playbackState.value.copyWith(
          processingState: AudioProcessingState.idle,
          playing: false,
        ),
      );
    }
  }

  Future<void> setCurrentIndex(int index) async {
    final items = queue.value;
    if (index >= 0 && index < items.length) mediaItem.add(items[index]);
  }

  @override
  Future<void> play() async {
    await _play?.call();
  }

  @override
  Future<void> pause() async {
    await _pause?.call();
  }

  @override
  Future<void> stop() async {
    await _stop?.call();
    await super.stop();
  }

  @override
  Future<void> seek(Duration position) async {
    await _seek?.call(position);
  }

  @override
  Future<void> skipToNext() async {
    await _next?.call();
  }

  @override
  Future<void> skipToPrevious() async {
    await _previous?.call();
  }

  @override
  Future<void> skipToQueueItem(int index) async {
    await _seekIndex?.call(index);
  }

  @override
  Future<void> seekForward(bool begin) async {
    if (!begin) await _forward?.call();
  }

  @override
  Future<void> seekBackward(bool begin) async {
    if (!begin) await _backward?.call();
  }

  @override
  Future<void> fastForward() async {
    await _forward?.call();
  }

  @override
  Future<void> rewind() async {
    await _backward?.call();
  }

  @override
  Future<void> setSpeed(double speed) async {
    await _speed?.call(speed);
  }

  @override
  Future<List<MediaItem>> getChildren(
    String parentMediaId, [
    Map<String, dynamic>? options,
  ]) async => await library?.children(parentMediaId) ?? [];
  @override
  Future<List<MediaItem>> search(
    String query, [
    Map<String, dynamic>? extras,
  ]) async => await library?.search(query) ?? [];
  @override
  Future<void> playFromMediaId(
    String mediaId, [
    Map<String, dynamic>? extras,
  ]) async {
    await library?.play(mediaId);
  }

  @override
  Future<void> playFromSearch(
    String query, [
    Map<String, dynamic>? extras,
  ]) async {
    final results = await library?.search(query) ?? [];
    if (results.isNotEmpty) await library?.play(results.first.id);
  }

  Future<void> dispose() async {
    await _events?.cancel();
    await super.stop();
  }
}
