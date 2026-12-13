import 'package:crisperplayer/services/podcast/podcast_extras.dart';
import 'package:crisperplayer/widgets/transcript_sheet.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import 'support/playback_harness.dart';

void main() {
  testWidgets('literal search lists matches and jumps to one', (tester) async {
    final h = PlaybackHarness();
    await tester.runAsync(() async {
      await h.init();
      await h.book('w', [120]);
      await h.playback.loadBook('w');
    });
    var deleted = false;
    final seeks = <Duration>[];
    try {
      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: TranscriptSheet(
              svc: h.playback,
              generated: true,
              onDelete: () async => deleted = true,
              onSeek: (to) async => seeks.add(to),
              cues: const [
                TranscriptCue(
                  Duration.zero,
                  Duration(seconds: 4),
                  'Seven ships.',
                ),
                TranscriptCue(
                  Duration(seconds: 65),
                  Duration(seconds: 70),
                  'Tomatoes in the garden.',
                ),
                TranscriptCue(
                  Duration(seconds: 90),
                  Duration(seconds: 95),
                  'More TOMATOES later.',
                ),
              ],
            ),
          ),
        ),
      );
      await tester.pump();
      expect(find.text('Made on this device'), findsOneWidget);
      await tester.enterText(
        find.byKey(const Key('transcript-search')),
        'tomato',
      );
      await tester.pump();
      expect(find.text('2 matches'), findsOneWidget);
      expect(find.text('01:05'), findsOneWidget);
      expect(find.text('Seven ships.'), findsNothing);
      await tester.tap(find.text('01:30'));
      await tester.pump();
      expect(seeks, [const Duration(seconds: 90)]);
      // Back to the following list once a match is chosen.
      expect(find.text('Seven ships.'), findsOneWidget);
      await tester.tap(find.byKey(const Key('transcript-delete')));
      await tester.pump(const Duration(milliseconds: 300));
      await tester.tap(find.text('Delete'));
      await tester.pump(const Duration(milliseconds: 300));
      expect(deleted, isTrue);
    } finally {
      await tester.pumpWidget(const SizedBox());
      var closed = false;
      h.dispose().whenComplete(() => closed = true);
      final deadline = Stopwatch()..start();
      while (!closed && deadline.elapsed < const Duration(seconds: 5)) {
        await tester.runAsync(
          () => Future<void>.delayed(const Duration(milliseconds: 2)),
        );
        await tester.pump();
      }
    }
  });
}
