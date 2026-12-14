import 'package:crisperplayer/services/sync/journal_record.dart';
import 'package:flutter_test/flutter_test.dart';

JournalEntryRecord played(int startedAt, {int ended = 0, int end = 10}) =>
    JournalEntryRecord(
      kind: 'played',
      index: 0,
      startMs: 0,
      endMs: end,
      startedAtMs: startedAt,
      endedAtMs: startedAt + ended,
      utcOffsetMinutes: 60,
    );

void main() {
  test('a growing entry keeps its later version, in either order', () {
    final short = JournalBookRecord(entries: {'e': played(100, ended: 5)});
    final long = JournalBookRecord(
      entries: {'e': played(100, ended: 50, end: 40)},
    );
    for (final merged in [
      JournalBookRecord.merge(short, long),
      JournalBookRecord.merge(long, short),
    ]) {
      expect(merged.entries['e']!.endMs, 40);
    }
  });

  test('a clear removes earlier entries everywhere, keeps later ones', () {
    final a = JournalBookRecord(
      entries: {'old': played(100), 'new': played(900)},
    );
    final b = const JournalBookRecord().cleared(500).adding({
      'after': played(600),
    });
    final ab = JournalBookRecord.merge(a, b),
        ba = JournalBookRecord.merge(b, a);
    expect(ab.toJson(), ba.toJson());
    expect(ab.entries.keys.toSet(), {'new', 'after'});
    expect(ab.clearedBeforeMs, 500);
    // A late copy of the old entry does not come back.
    expect(ab.adding({'old': played(100)}).entries.containsKey('old'), isFalse);
  });

  test('trim shares only the newest entries across books', () {
    final books = {
      'x': JournalBookRecord(
        entries: {
          for (var i = 0; i < JournalBookRecord.maxEntries; i++)
            'x$i': played(i * 2),
        },
      ),
      'y': JournalBookRecord(entries: {'y0': played(1 << 40), 'y1': played(1)}),
    };
    final trimmed = JournalBookRecord.trim(books);
    final total = trimmed.values.fold(0, (n, b) => n + b.entries.length);
    expect(total, JournalBookRecord.maxEntries);
    expect(trimmed['y']!.entries.keys, ['y0']);
    expect(trimmed['x']!.entries.containsKey('x0'), isFalse);
  });

  test('round-trips and rejects malformed input', () {
    final r = JournalBookRecord(clearedBeforeMs: 7, entries: {'e': played(9)});
    expect(JournalBookRecord.fromJson(r.toJson()).toJson(), r.toJson());
    for (final bad in [
      {
        'entries': {'bad id!': played(1).toJson()},
      },
      {
        'entries': {
          'e': {...played(1).toJson(), 'endedAtMs': 0},
        },
      },
      {
        'entries': {
          'e': {...played(1).toJson(), 'utcOffsetMinutes': 5000},
        },
      },
    ]) {
      expect(() => JournalBookRecord.fromJson(bad), throwsFormatException);
    }
  });
}
