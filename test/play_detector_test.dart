import 'package:crisperplayer/models/playback_state.dart';
import 'package:crisperplayer/services/sync/play_reporting.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  late List<TrackPlay> plays;
  late PlayDetector detector;
  final t0 = DateTime(2026, 12, 13, 20);

  setUp(() {
    plays = [];
    detector = PlayDetector(plays.add);
  });

  /// Plays [index] of book 'b' from [from] to [to] seconds in 1 s steps.
  void play(int index, int from, int to, {int length = 60, int at = 0}) {
    for (var s = from; s <= to; s++) {
      detector.observe(
        'b',
        PlaybackState(
          status: PlaybackStatus.playing,
          position: Duration(seconds: s),
          duration: Duration(seconds: length),
          currentIndex: index,
        ),
        t0.add(Duration(seconds: at + s - from)),
      );
    }
  }

  test('half a track heard is a play, reported when the track changes', () {
    play(0, 0, 31);
    expect(plays, isEmpty, reason: 'reported only when the track ends');
    play(1, 0, 2, at: 40);
    expect(plays, hasLength(1));
    expect(plays.single.trackIndex, 0);
    expect(plays.single.startedAt, t0);
  });

  test('too little, a seek, or a very short track is not a play', () {
    play(0, 0, 20); // a third
    play(1, 0, 1); // next
    expect(plays, isEmpty);
    play(1, 50, 59); // jumped to 50 s: only 9 s heard
    play(2, 0, 1);
    expect(plays, isEmpty);
    play(2, 0, 20, length: 20); // a 20 s jingle, fully heard
    play(3, 0, 1);
    expect(plays, isEmpty);
  });

  test('four minutes of a long track is enough', () {
    play(0, 0, 241, length: 3600);
    detector.finish();
    expect(plays, hasLength(1));
  });

  test('pauses add nothing; a loop and the end each finish a play', () {
    play(0, 0, 10);
    detector.observe(
      'b',
      const PlaybackState(
        status: PlaybackStatus.paused,
        position: Duration(seconds: 10),
        duration: Duration(seconds: 60),
      ),
      t0,
    );
    play(0, 10, 25, at: 600); // resumed later: 25 s heard in total
    play(0, 0, 40, at: 700); // repeat-one loops back to the start
    expect(plays, isEmpty, reason: '25 s of 60 s is not enough');
    play(0, 40, 59, at: 741);
    detector.observe(
      'b',
      const PlaybackState(
        status: PlaybackStatus.completed,
        position: Duration(seconds: 60),
        duration: Duration(seconds: 60),
      ),
      t0,
    );
    expect(plays, hasLength(1), reason: 'the full second pass');
  });
}
