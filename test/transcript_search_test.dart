import 'dart:async';

import 'package:crisperplayer/services/podcast/podcast_extras.dart';
import 'package:crisperplayer/services/transcription/passage_search_service.dart';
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

  testWidgets('search by meaning indexes once, then lists passages', (
    tester,
  ) async {
    final h = PlaybackHarness();
    await tester.runAsync(() async {
      await h.init();
      await h.book('m', [120]);
      await h.playback.loadBook('m');
    });
    var indexed = 0;
    final queries = <String>[];
    final seeks = <Duration>[];
    try {
      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: TranscriptSheet(
              svc: h.playback,
              onSeek: (to) async => seeks.add(to),
              buildMeaningIndex: () async => indexed++,
              searchMeaning: (q) async {
                queries.add(q);
                return const [
                  PassageHit(
                    'm',
                    Passage(
                      Duration(seconds: 65),
                      Duration(seconds: 95),
                      'Tomatoes in the garden.',
                    ),
                    0.8,
                  ),
                ];
              },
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
              ],
            ),
          ),
        ),
      );
      await tester.pump();
      await tester.tap(find.byKey(const Key('transcript-meaning')));
      await tester.pump();
      expect(find.text('Press Enter to search by meaning'), findsOneWidget);
      // Typing alone does not filter: a meaning search is run on Enter.
      await tester.enterText(
        find.byKey(const Key('transcript-search')),
        'vegetables',
      );
      await tester.pump();
      expect(find.text('Seven ships.'), findsOneWidget);
      await tester.testTextInput.receiveAction(TextInputAction.search);
      await tester.pump();
      await tester.pump();
      expect(indexed, 1);
      expect(queries, ['vegetables']);
      expect(find.text('1 closest passages'), findsOneWidget);
      expect(find.text('Seven ships.'), findsNothing);

      await tester.showKeyboard(find.byKey(const Key('transcript-search')));
      await tester.testTextInput.receiveAction(TextInputAction.search);
      await tester.pump();
      await tester.pump();
      expect(indexed, 1, reason: 'the index is built once');
      expect(queries, hasLength(2));

      await tester.tap(find.text('01:05'));
      await tester.pump();
      expect(seeks, [const Duration(seconds: 65)]);
      expect(find.text('Seven ships.'), findsOneWidget);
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

  testWidgets('indexing a long book shows progress and can be cancelled', (
    tester,
  ) async {
    final h = PlaybackHarness();
    await tester.runAsync(h.init);
    final index = Completer<void>();
    double? progress;
    try {
      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: TranscriptSheet(
              svc: h.playback,
              buildMeaningIndex: () => index.future,
              searchMeaning: (_) async => fail('nothing is indexed'),
              meaningProgress: () => progress,
              cancelMeaningIndex: () =>
                  index.completeError(StateError('Indexing cancelled')),
              cues: const [
                TranscriptCue(
                  Duration.zero,
                  Duration(seconds: 4),
                  'Seven ships.',
                ),
              ],
            ),
          ),
        ),
      );
      await tester.pump();
      await tester.enterText(
        find.byKey(const Key('transcript-search')),
        'fleet',
      );
      await tester.tap(find.byKey(const Key('transcript-meaning')));
      await tester.pump();
      double? shown() => tester
          .widget<LinearProgressIndicator>(find.byType(LinearProgressIndicator))
          .value;
      expect(shown(), isNull);
      progress = 0.4;
      await tester.pump(const Duration(milliseconds: 600));
      expect(shown(), 0.4);
      await tester.tap(find.text('Cancel'));
      await tester.pump();
      await tester.pump();
      expect(find.text('Indexing cancelled'), findsOneWidget);
      expect(find.byType(LinearProgressIndicator), findsNothing);
    } finally {
      await tester.pumpWidget(const SizedBox());
      await tester.runAsync(h.dispose);
    }
  });
}
