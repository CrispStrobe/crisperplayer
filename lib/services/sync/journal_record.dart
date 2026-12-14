/// One listening-journal entry in encrypted folder sync (opt-in), by track
/// index instead of file path, and without the book or chapter title: those
/// come from the receiving device's own library.
class JournalEntryRecord {
  final String kind;
  final int index, startMs, endMs;
  final int? targetIndex, targetPositionMs;
  final int startedAtMs, endedAtMs, utcOffsetMinutes;
  final double speed;
  final String? reason;

  const JournalEntryRecord({
    required this.kind,
    required this.index,
    required this.startMs,
    required this.endMs,
    this.targetIndex,
    this.targetPositionMs,
    required this.startedAtMs,
    required this.endedAtMs,
    required this.utcOffsetMinutes,
    this.speed = 1,
    this.reason,
  });

  static final idPattern = RegExp(r'^[A-Za-z0-9_-]{1,64}$');

  factory JournalEntryRecord.fromJson(Map<String, dynamic> row) {
    final record = JournalEntryRecord(
      kind: row['kind'] as String,
      index: row['index'] as int,
      startMs: row['startMs'] as int,
      endMs: row['endMs'] as int,
      targetIndex: row['targetIndex'] as int?,
      targetPositionMs: row['targetPositionMs'] as int?,
      startedAtMs: row['startedAtMs'] as int,
      endedAtMs: row['endedAtMs'] as int,
      utcOffsetMinutes: row['utcOffsetMinutes'] as int,
      speed: (row['speed'] as num? ?? 1).toDouble(),
      reason: row['reason'] as String?,
    );
    if (record.kind.isEmpty ||
        record.kind.length > 32 ||
        record.index < 0 ||
        record.index > 10000 ||
        record.startMs < 0 ||
        record.endMs < record.startMs ||
        (record.targetIndex ?? 0) < 0 ||
        (record.targetPositionMs ?? 0) < 0 ||
        record.startedAtMs < 0 ||
        record.endedAtMs < record.startedAtMs ||
        record.utcOffsetMinutes.abs() > 18 * 60 ||
        !record.speed.isFinite ||
        record.speed <= 0 ||
        record.speed > 10 ||
        (record.reason?.length ?? 0) > 512) {
      throw const FormatException('Invalid journal record.');
    }
    return record;
  }

  Map<String, Object?> toJson() => {
    'kind': kind,
    'index': index,
    'startMs': startMs,
    'endMs': endMs,
    'targetIndex': ?targetIndex,
    'targetPositionMs': ?targetPositionMs,
    'startedAtMs': startedAtMs,
    'endedAtMs': endedAtMs,
    'utcOffsetMinutes': utcOffsetMinutes,
    'speed': speed,
    'reason': ?reason,
  };

  /// An entry grows while playback continues; the longer one is newer.
  static JournalEntryRecord later(JournalEntryRecord a, JournalEntryRecord b) {
    if (a.endedAtMs != b.endedAtMs) return a.endedAtMs > b.endedAtMs ? a : b;
    return a.endMs >= b.endMs ? a : b;
  }
}

/// A book's shared journal: entries by id, and the time before which it was
/// cleared (entries that started earlier are gone on every device).
class JournalBookRecord {
  final int clearedBeforeMs;
  final Map<String, JournalEntryRecord> entries;

  const JournalBookRecord({this.clearedBeforeMs = 0, this.entries = const {}});

  /// The newest entries shared across all books; older ones stay on the
  /// devices that have them, and are not deleted anywhere.
  static const maxEntries = 5000;

  factory JournalBookRecord.fromJson(Map<String, dynamic> row) {
    final raw = row['entries'] as Map;
    final cleared = row['clearedBeforeMs'] as int? ?? 0;
    if (raw.length > maxEntries || cleared < 0) {
      throw const FormatException('Invalid journal record.');
    }
    final entries = <String, JournalEntryRecord>{};
    for (final e in raw.entries) {
      final id = e.key;
      if (id is! String || !JournalEntryRecord.idPattern.hasMatch(id)) {
        throw const FormatException('Invalid journal id.');
      }
      entries[id] = JournalEntryRecord.fromJson(
        (e.value as Map).cast<String, dynamic>(),
      );
    }
    return JournalBookRecord(clearedBeforeMs: cleared, entries: entries);
  }

  Map<String, Object?> toJson() => {
    if (clearedBeforeMs > 0) 'clearedBeforeMs': clearedBeforeMs,
    'entries': {
      for (final id in entries.keys.toList()..sort()) id: entries[id]!.toJson(),
    },
  };

  /// [entries] added; an existing id keeps its later version.
  JournalBookRecord adding(Map<String, JournalEntryRecord> more) {
    final merged = {...entries};
    for (final MapEntry(key: id, value: entry) in more.entries) {
      if (entry.startedAtMs < clearedBeforeMs) continue;
      final old = merged[id];
      merged[id] = old == null ? entry : JournalEntryRecord.later(old, entry);
    }
    return JournalBookRecord(clearedBeforeMs: clearedBeforeMs, entries: merged);
  }

  /// Cleared on this device: everything that started before [beforeMs].
  JournalBookRecord cleared(int beforeMs) {
    final cut = beforeMs > clearedBeforeMs ? beforeMs : clearedBeforeMs;
    return JournalBookRecord(
      clearedBeforeMs: cut,
      entries: {
        for (final e in entries.entries)
          if (e.value.startedAtMs >= cut) e.key: e.value,
      },
    );
  }

  /// The same on every device, in either order.
  static JournalBookRecord merge(JournalBookRecord a, JournalBookRecord b) =>
      a.cleared(b.clearedBeforeMs).adding(b.entries);

  bool same(JournalBookRecord other) =>
      clearedBeforeMs == other.clearedBeforeMs &&
      entries.length == other.entries.length &&
      entries.entries.every((e) {
        final o = other.entries[e.key];
        return o != null &&
            o.endedAtMs == e.value.endedAtMs &&
            o.endMs == e.value.endMs;
      });

  /// Keeps the newest [maxEntries] entries across [books], by start time.
  static Map<String, JournalBookRecord> trim(
    Map<String, JournalBookRecord> books,
  ) {
    final all = [
      for (final b in books.entries)
        for (final e in b.value.entries.entries)
          (book: b.key, id: e.key, startedAt: e.value.startedAtMs),
    ];
    if (all.length <= maxEntries) return books;
    all.sort((x, y) {
      final order = y.startedAt.compareTo(x.startedAt);
      return order != 0 ? order : x.id.compareTo(y.id);
    });
    final keep = {for (final x in all.take(maxEntries)) '${x.book}/${x.id}'};
    return {
      for (final b in books.entries)
        b.key: JournalBookRecord(
          clearedBeforeMs: b.value.clearedBeforeMs,
          entries: {
            for (final e in b.value.entries.entries)
              if (keep.contains('${b.key}/${e.key}')) e.key: e.value,
          },
        ),
    };
  }
}
