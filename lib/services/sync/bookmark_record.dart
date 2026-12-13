import 'dart:convert';

import 'package:crypto/crypto.dart';

/// One manual bookmark in encrypted folder sync (CP-13), keyed by its stable
/// id. It carries its own vector clock; a deletion is kept as a tombstone so
/// it reaches devices that were offline.
///
/// Concurrent changes merge the same way on every device, so they converge
/// without a prompt and nothing is lost: an edit beats a delete, and of two
/// edits a fixed content order picks the title while both notes are kept.
/// The merged clock is the pointwise maximum, which dominates both sides.
class BookmarkRecord {
  final Map<String, int> clock;

  /// The book's audio-content identity, as for progress records.
  final String book;
  final bool deleted;
  final String title;
  final String? note;
  final int index, positionMs, createdAtMs;

  const BookmarkRecord({
    required this.clock,
    required this.book,
    this.deleted = false,
    this.title = '',
    this.note,
    this.index = 0,
    this.positionMs = 0,
    this.createdAtMs = 0,
  });

  static final _bookKey = RegExp(r'^[a-f0-9]{64}$');
  static final idPattern = RegExp(r'^[A-Za-z0-9_-]{1,64}$');

  factory BookmarkRecord.fromJson(Map<String, dynamic> row) {
    final clock = Map<String, int>.from(row['clock'] as Map);
    final record = BookmarkRecord(
      clock: clock,
      book: row['book'] as String,
      deleted: row['deleted'] == true,
      title: row['title'] as String? ?? '',
      note: row['note'] as String?,
      index: row['index'] as int? ?? 0,
      positionMs: row['positionMs'] as int? ?? 0,
      createdAtMs: row['createdAtMs'] as int? ?? 0,
    );
    if (clock.isEmpty ||
        clock.length > 100 ||
        clock.values.any((v) => v < 1 || v > 1 << 52) ||
        !_bookKey.hasMatch(record.book) ||
        record.title.length > 500 ||
        (record.note?.length ?? 0) > 20000 ||
        record.index < 0 ||
        record.index > 10000 ||
        record.positionMs < 0 ||
        record.createdAtMs < 0) {
      throw const FormatException('Invalid bookmark record.');
    }
    return record;
  }

  Map<String, Object?> toJson() => {
    'clock': clock,
    'book': book,
    if (deleted) 'deleted': true,
    if (!deleted) ...{
      'title': title,
      'note': ?note,
      'index': index,
      'positionMs': positionMs,
      'createdAtMs': createdAtMs,
    },
  };

  String get _content {
    final json = toJson()..remove('clock');
    return sha256.convert(utf8.encode(jsonEncode(json))).toString();
  }

  bool dominates(BookmarkRecord other) =>
      other.clock.entries.every((e) => (clock[e.key] ?? 0) >= e.value) &&
      clock.entries.any((e) => e.value > (other.clock[e.key] ?? 0));

  bool sameClock(BookmarkRecord other) =>
      clock.length == other.clock.length &&
      clock.entries.every((e) => other.clock[e.key] == e.value);

  bool sameContent(BookmarkRecord other) => _content == other._content;

  BookmarkRecord _with(Map<String, int> clock, {String? note}) =>
      BookmarkRecord(
        clock: clock,
        book: book,
        deleted: deleted,
        title: title,
        note: note ?? this.note,
        index: index,
        positionMs: positionMs,
        createdAtMs: createdAtMs,
      );

  /// This version with [clock].
  BookmarkRecord withClock(Map<String, int> clock) => _with(clock);

  /// This device's change: the next clock, having seen [observed] too.
  BookmarkRecord change(String device, BookmarkRecord next) {
    final merged = {...clock};
    for (final e in next.clock.entries) {
      if ((merged[e.key] ?? 0) < e.value) merged[e.key] = e.value;
    }
    merged[device] = (merged[device] ?? 0) + 1;
    return next._with(merged);
  }

  /// The deterministic merge of two concurrent versions.
  static BookmarkRecord merge(BookmarkRecord a, BookmarkRecord b) {
    final clock = {...a.clock};
    for (final e in b.clock.entries) {
      if ((clock[e.key] ?? 0) < e.value) clock[e.key] = e.value;
    }
    if (a.deleted != b.deleted) return (a.deleted ? b : a)._with(clock);
    if (a.deleted) return a._with(clock);
    final ordered = a._content.compareTo(b._content) >= 0 ? [a, b] : [b, a];
    final winner = ordered[0], other = ordered[1];
    final notes = <String>[
      for (final n in [winner.note, other.note])
        if (n != null && n.trim().isNotEmpty) n.trim(),
    ];
    final note = notes.toSet().join('\n\n');
    final kept = note.isEmpty ? null : note;
    return BookmarkRecord(
      clock: clock,
      book: winner.book,
      title: winner.title,
      note: kept,
      index: winner.index,
      positionMs: winner.positionMs,
      createdAtMs: winner.createdAtMs,
    );
  }
}
