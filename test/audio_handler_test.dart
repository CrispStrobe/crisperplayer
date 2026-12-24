import 'package:audio_service/audio_service.dart';
import 'package:crisperplayer/services/audio/audio_handler.dart';
import 'package:crisperplayer/services/audio/media_library.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:just_audio/just_audio.dart';

import 'support/just_audio_transport.dart';

/// Stands in for the library the car and voice assistants browse.
class _Library implements MediaLibrary {
  final played = <String>[];
  @override
  Future<List<MediaItem>> children(String parentMediaId) async => [
    MediaItem(id: '$parentMediaId/1', title: 'One'),
  ];
  @override
  Future<List<MediaItem>> search(String query) async => [
    if (query.isNotEmpty) MediaItem(id: 'book/7', title: query),
  ];
  @override
  Future<void> play(String mediaId) async => played.add(mediaId);
  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  late JustAudioTransport transport;
  late CrisperAudioHandler handler;
  late List<String> calls;

  AudioPlayer player() => AudioPlayer(
    handleInterruptions: false,
    handleAudioSessionActivation: false,
  );

  setUp(() {
    transport = JustAudioTransport()..install();
    handler = CrisperAudioHandler(player());
    calls = [];
    handler.setDelegates(
      onPlay: () async => calls.add('play'),
      onPause: () async => calls.add('pause'),
      onStop: () async => calls.add('stop'),
      onSeek: (at) async => calls.add('seek ${at.inSeconds}'),
      onSkipNext: () async => calls.add('next'),
      onSkipPrev: () async => calls.add('previous'),
      onSeekIndex: (index, [at = Duration.zero]) async =>
          calls.add('track $index'),
      onSpeed: (speed) async => calls.add('speed $speed'),
      onForward: () async => calls.add('forward'),
      onBackward: () async => calls.add('back'),
    );
  });
  tearDown(() async {
    await handler.dispose();
    transport.close();
  });

  test('every system control reaches the player service', () async {
    // Lock screen, headphones, a car or a watch send these.
    await handler.play();
    await handler.pause();
    await handler.seek(const Duration(seconds: 90));
    await handler.skipToNext();
    await handler.skipToPrevious();
    await handler.skipToQueueItem(3);
    await handler.setSpeed(1.5);
    await handler.fastForward();
    await handler.rewind();
    // A held seek button fires at the start and the end: one step, at the end.
    await handler.seekForward(true);
    await handler.seekForward(false);
    await handler.seekBackward(true);
    await handler.seekBackward(false);
    await handler.stop();
    expect(calls, [
      'play',
      'pause',
      'seek 90',
      'next',
      'previous',
      'track 3',
      'speed 1.5',
      'forward',
      'back',
      'forward',
      'back',
      'stop',
    ]);
  });

  test(
    'a book offers seeking; a live station only play, pause and stop',
    () async {
      // The controls follow the player's events, as when a source loads.
      Future<PlaybackState> load(MediaItem item) async {
        handler.mediaItem.add(item);
        await handler.player.setUrl('http://127.0.0.1:9/${item.id}');
        await pumpEventQueue();
        return handler.playbackState.value;
      }

      var state = await load(const MediaItem(id: 'book/1', title: 'Book'));
      expect(state.controls, [
        MediaControl.rewind,
        MediaControl.play,
        MediaControl.fastForward,
        MediaControl.stop,
      ]);
      expect(state.systemActions, contains(MediaAction.seek));
      expect(state.androidCompactActionIndices, [0, 1, 2]);

      state = await load(
        const MediaItem(id: 'radio/1', title: 'Station', isLive: true),
      );
      expect(state.controls, [MediaControl.play, MediaControl.stop]);
      expect(state.systemActions, isEmpty);
      expect(state.androidCompactActionIndices, [0, 1]);
    },
  );

  test(
    'a paused station keeps the media session until the queue is emptied',
    () async {
      // Pausing a live station stops its player. iOS must still see a paused
      // session: idle would end it, and the next Play from an AirPlay speaker
      // or the lock screen would go to another app.
      const station = MediaItem(id: 'radio/1', title: 'Station', isLive: true);
      await handler.setQueueItems([station]);
      await handler.player.setUrl('http://127.0.0.1:9/radio/1');
      await pumpEventQueue();
      await handler.player.stop();
      await pumpEventQueue();
      expect(handler.player.processingState, ProcessingState.idle);
      var state = handler.playbackState.value;
      expect(state.processingState, AudioProcessingState.ready);
      expect(state.playing, isFalse);
      expect(state.controls, contains(MediaControl.play));

      await handler.setQueueItems([]);
      state = handler.playbackState.value;
      expect(state.processingState, AudioProcessingState.idle);
      expect(state.playing, isFalse);
    },
  );

  test('nothing loaded is reported as idle', () async {
    await handler.player.stop();
    await pumpEventQueue();
    expect(
      handler.playbackState.value.processingState,
      AudioProcessingState.idle,
    );
  });

  test('car browsing and voice search go to the library', () async {
    final library = _Library();
    handler.library = library;
    expect((await handler.getChildren('root')).single.id, 'root/1');
    expect((await handler.search('Dracula')).single.title, 'Dracula');
    await handler.playFromMediaId('book/3');
    await handler.playFromSearch('Dracula');
    // A search with nothing found plays nothing.
    await handler.playFromSearch('');
    expect(library.played, ['book/3', 'book/7']);

    handler.library = null;
    expect(await handler.getChildren('root'), isEmpty);
  });
}
