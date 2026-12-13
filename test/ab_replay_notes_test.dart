import 'package:crisperplayer/services/db/app_database.dart';
import 'package:crisperplayer/services/notes_export.dart';
import 'package:flutter_test/flutter_test.dart';

import 'support/playback_harness.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  group('A–B replay', () {
    late PlaybackHarness h;
    setUp(() async {
      h = PlaybackHarness();
      await h.init();
      await h.book('a', [60, 90]);
      await h.playback.loadBook('a');
      await h.playback.play();
      await h.flush();
    });
    tearDown(() => h.dispose());

    test('playing across B jumps back to A, across tracks', () async {
      h.backend.move(const Duration(seconds: 50));
      await h.flush();
      expect(await h.playback.setLoopStart(), const Duration(seconds: 50));
      h.backend.move(const Duration(seconds: 10), index: 1);
      await h.flush();
      expect(await h.playback.setLoopEnd(), const Duration(seconds: 70));
      // Marking B returns to A.
      await h.flush();
      expect(h.playback.bookPosition, const Duration(seconds: 50));

      // Ordinary playback runs on and crosses B in track 2.
      h.backend.move(const Duration(seconds: 58));
      await h.flush();
      h.backend.move(const Duration(seconds: 9), index: 1);
      await h.flush();
      h.backend.move(const Duration(milliseconds: 10200));
      await h.flush();
      expect(h.playback.bookPosition, const Duration(seconds: 50));
      expect(h.backend.currentIndex, 0);
      expect(h.backend.playing, isTrue);
    });

    test(
      'a seek past B is the listener\'s choice; clearing stops it',
      () async {
        h.backend.move(const Duration(seconds: 10));
        await h.flush();
        await h.playback.setLoopStart();
        h.backend.move(const Duration(seconds: 20));
        await h.flush();
        await h.playback.setLoopEnd();
        await h.flush();
        await h.playback.seekBook(const Duration(seconds: 100));
        await h.flush();
        h.backend.move(const Duration(seconds: 41), index: 1);
        await h.flush();
        expect(h.playback.bookPosition, const Duration(seconds: 101));

        await h.playback.seekBook(const Duration(seconds: 19));
        await h.flush();
        h.playback.clearLoop();
        h.backend.move(const Duration(seconds: 21));
        await h.flush();
        expect(h.playback.bookPosition, const Duration(seconds: 21));
        expect(h.playback.loopStart, isNull);
      },
    );

    test('B must follow A, and a new book clears the loop', () async {
      await expectLater(h.playback.setLoopEnd(), throwsStateError);
      h.backend.move(const Duration(seconds: 30));
      await h.flush();
      await h.playback.setLoopStart();
      h.backend.move(const Duration(milliseconds: 30500));
      await h.flush();
      await expectLater(h.playback.setLoopEnd(), throwsStateError);
      expect(h.playback.loopEnd, isNull);
      await h.book('b', [60]);
      await h.playback.loadBook('b');
      expect(h.playback.loopStart, isNull);
    });
  });

  group('Markdown notes', () {
    final at = DateTime.utc(2026, 12, 13);
    test('groups by chapter, orders by time and escapes text', () {
      final markdown = notesMarkdown(
        title: 'The *Long* Book',
        author: 'Ann Writer',
        chapters: const [
          NoteChapter('Two', 60000, 120000),
          NoteChapter('One', 5000, 60000),
        ],
        notes: const [
          NoteEntry(title: 'Later', bookPositionMs: 90000, createdAtMs: 1),
          NoteEntry(
            title: 'See [this](x)',
            note: '# not a heading\n\nsecond line',
            bookPositionMs: 3723000,
            createdAtMs: 2,
          ),
          NoteEntry(title: 'Opening', bookPositionMs: 1000, createdAtMs: 3),
          NoteEntry(title: 'First', bookPositionMs: 6000, createdAtMs: 4),
        ],
        exportedAt: at,
      );
      expect(
        markdown,
        '# The \\*Long\\* Book\n'
        '\n*Ann Writer*\n'
        '\n4 notes, exported from CrisperPlayer on 2026-12-13.\n'
        '\n## Before the first chapter\n'
        '\n- **00:01** Opening\n'
        '\n## One\n'
        '\n- **00:06** First\n'
        '\n## Two\n'
        '\n- **01:30** Later\n'
        '- **1:02:03** See \\[this\\](x)\n'
        '  > \\# not a heading\n'
        '  >\n'
        '  > second line\n',
      );
    });

    test('a book without chapters is one list', () {
      final markdown = notesMarkdown(
        title: 'Plain',
        chapters: const [],
        notes: const [
          NoteEntry(title: 'Only', bookPositionMs: 0, createdAtMs: 0),
        ],
        exportedAt: at,
      );
      expect(markdown, endsWith('on 2026-12-13.\n\n- **00:00** Only\n'));
      expect(markdown, isNot(contains('##')));
    });

    test('from the database: manual bookmarks only', () async {
      final h = PlaybackHarness();
      await h.init();
      try {
        await h.book('n', [120]);
        await h.db.replaceChapters('n', [
          ChaptersCompanion.insert(
            id: 'c',
            bookId: 'n',
            title: 'Start',
            startMs: 0,
            endMs: 120000,
          ),
        ]);
        await h.playback.bookmarks.addManual(
          bookId: 'n',
          filePath: 'f',
          position: const Duration(seconds: 5),
          bookPosition: const Duration(seconds: 5),
          title: 'Mine',
          note: 'A thought',
        );
        await h.playback.bookmarks.addAuto(
          bookId: 'n',
          filePath: 'f',
          position: const Duration(seconds: 9),
          bookPosition: const Duration(seconds: 9),
        );
        final notes = await bookNotesMarkdown(h.db, 'n', now: at);
        expect(notes.count, 1);
        expect(
          notes.markdown,
          contains('## Start\n\n- **00:05** Mine\n  > A thought\n'),
        );
        expect(notes.markdown, isNot(contains('Auto')));
      } finally {
        await h.dispose();
      }
    });
  });
}
