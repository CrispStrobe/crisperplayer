import 'package:crisperplayer/services/podcast/podcast_extras.dart';
import 'package:crisperplayer/widgets/transcript_sheet.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import 'support/playback_harness.dart';

void main() {
  testWidgets('the transcript highlights the line and taps seek', (
    tester,
  ) async {
    final h = PlaybackHarness();
    await tester.runAsync(() async {
      await h.init();
      await h.book('book', [60, 60]);
      await h.playback.loadBook('book');
    });
    const cues = [
      TranscriptCue(
        Duration.zero,
        Duration(seconds: 5),
        'Opening line.',
        speaker: 'Ana',
      ),
      TranscriptCue(
        Duration(seconds: 70),
        Duration(seconds: 75),
        'In the second file.',
        speaker: 'Ben',
      ),
    ];
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: TranscriptSheet(cues: cues, svc: h.playback),
        ),
      ),
    );
    await tester.pumpAndSettle();
    expect(find.text('Ana'), findsOneWidget);
    expect(find.text('Ben'), findsOneWidget);

    await tester.runAsync(() async {
      await tester.tap(find.text('In the second file.'));
      await h.flush();
    });
    await tester.pumpAndSettle();
    expect(h.playback.bookPosition, const Duration(seconds: 70));

    await tester.pumpWidget(const SizedBox.shrink());
    await tester.runAsync(h.dispose);
  });
}
