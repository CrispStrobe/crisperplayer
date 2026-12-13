import '../utils/format.dart' show formatDuration;
import 'db/app_database.dart';

/// The Markdown notes of one book: its manual bookmarks and their notes.
Future<({int count, String markdown})> bookNotesMarkdown(
  AppDatabase db,
  String bookId, {
  DateTime? now,
}) async {
  final book = await db.getBook(bookId);
  if (book == null) throw StateError('Book not found');
  final notes = [
    for (final b in await db.bookmarksFor(bookId))
      if (b.kind == 'manual')
        NoteEntry(
          title: b.title,
          note: b.note,
          bookPositionMs: b.bookPositionMs,
          createdAtMs: b.createdAtMs,
        ),
  ];
  return (
    count: notes.length,
    markdown: notesMarkdown(
      title: book.title,
      author: book.author,
      chapters: [
        for (final c in await db.chaptersFor(bookId))
          NoteChapter(c.title, c.startMs, c.endMs),
      ],
      notes: notes,
      exportedAt: now ?? DateTime.now(),
    ),
  );
}

/// One personal note: a manual bookmark with its book-time position.
class NoteEntry {
  final String title;
  final String? note;
  final int bookPositionMs;
  final int createdAtMs;

  const NoteEntry({
    required this.title,
    required this.bookPositionMs,
    required this.createdAtMs,
    this.note,
  });
}

/// A chapter span in book time.
class NoteChapter {
  final String title;
  final int startMs;
  final int endMs;

  const NoteChapter(this.title, this.startMs, this.endMs);
}

/// Renders personal notes as Markdown, grouped by chapter, with timestamps
/// (CP-12). Only user-written text is escaped; nothing is dropped.
String notesMarkdown({
  required String title,
  String? author,
  required List<NoteChapter> chapters,
  required List<NoteEntry> notes,
  required DateTime exportedAt,
}) {
  final out = StringBuffer('# ${_escape(title)}\n');
  if (author != null && author.trim().isNotEmpty) {
    out.write('\n*${_escape(author.trim())}*\n');
  }
  final date = exportedAt.toUtc().toIso8601String().substring(0, 10);
  out.write(
    '\n${notes.length} ${notes.length == 1 ? 'note' : 'notes'}, '
    'exported from CrisperPlayer on $date.\n',
  );
  if (notes.isEmpty) return out.toString();

  final ordered = [...chapters]..sort((a, b) => a.startMs.compareTo(b.startMs));
  final sorted = [...notes]
    ..sort((a, b) {
      final byPosition = a.bookPositionMs.compareTo(b.bookPositionMs);
      return byPosition != 0
          ? byPosition
          : a.createdAtMs.compareTo(b.createdAtMs);
    });
  String? heading;
  var first = true;
  for (final entry in sorted) {
    final chapter = _chapterAt(ordered, entry.bookPositionMs);
    final next =
        chapter?.title ?? (ordered.isEmpty ? null : 'Before the first chapter');
    if (first || next != heading) {
      if (next != null) out.write('\n## ${_escape(next)}\n');
      out.write('\n');
      heading = next;
      first = false;
    }
    final time = formatDuration(Duration(milliseconds: entry.bookPositionMs));
    out.write('- **$time** ${_escape(entry.title.trim())}\n');
    final note = entry.note?.trim();
    if (note != null && note.isNotEmpty) {
      for (final line in note.split(RegExp(r'\r?\n'))) {
        out.write(line.trim().isEmpty ? '  >\n' : '  > ${_escape(line)}\n');
      }
    }
  }
  return out.toString();
}

NoteChapter? _chapterAt(List<NoteChapter> chapters, int positionMs) {
  NoteChapter? found;
  for (final chapter in chapters) {
    if (chapter.startMs > positionMs) break;
    found = chapter;
    if (positionMs < chapter.endMs) return chapter;
  }
  // Past the last chapter's end (rounding at the very end): keep the last.
  return found;
}

/// Escapes characters that would otherwise turn text into Markdown syntax:
/// emphasis, links, headings, HTML, code and table pipes.
String _escape(String text) =>
    text.replaceAllMapped(RegExp(r'[\\`*_\[\]<>#|]'), (m) => '\\${m[0]}');
