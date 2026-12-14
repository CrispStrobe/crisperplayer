import 'package:crisperplayer/services/sync/queue_record.dart';
import 'package:flutter_test/flutter_test.dart';

String k(String c) => c * 64;

QueueRecord q(Map<String, int> clock, List<String> items) =>
    QueueRecord(clock: clock, items: [for (final i in items) k(i)]);

List<String> letters(QueueRecord r) => [for (final i in r.items) i[0]];

void main() {
  test('weave keeps foreign items after their neighbour', () {
    // x and y belong to another device; this one reordered a, b, c to c, a
    // and dropped b.
    expect(
      QueueRecord.weave(
        ['c', 'a'],
        ['x', 'a', 'y', 'b', 'c'],
        (i) => i == 'x' || i == 'y',
      ),
      ['x', 'c', 'a', 'y'],
    );
    expect(QueueRecord.weave(['a'], const [], (_) => false), ['a']);
  });

  test('concurrent changes merge the same way on both sides', () {
    final base = q({'A': 1}, ['a', 'b', 'c']);
    // A removed b and added d; B moved c first and added e.
    final fromA = base.change('A', [k('a'), k('c'), k('d')]);
    final fromB = base.change('B', [k('c'), k('a'), k('b'), k('e')]);
    final onA = QueueRecord.merge(fromA, fromB, base);
    final onB = QueueRecord.merge(fromB, fromA, base);
    expect(letters(onA), letters(onB));
    expect(onA.clock, {'A': 2, 'B': 1});
    expect(letters(onA).toSet(), {
      'a',
      'c',
      'd',
      'e',
    }, reason: 'b stays removed');
    expect(onA.dominates(fromA) && onA.dominates(fromB), isTrue);
  });

  test('without a common base, both lists are kept', () {
    final merged = QueueRecord.merge(
      q({'A': 1}, ['a', 'b']),
      q({'B': 1}, ['b', 'c']),
      null,
    );
    expect(letters(merged).toSet(), {'a', 'b', 'c'});
    expect(letters(merged), hasLength(3));
  });

  test('pick settles equal clocks the same way everywhere', () {
    final one = q({'A': 2}, ['a']), two = q({'A': 2}, ['b']);
    expect(
      identical(QueueRecord.pick(one, two), QueueRecord.pick(two, one)),
      isTrue,
    );
  });

  test('rejects malformed records', () {
    for (final row in [
      {'clock': <String, int>{}, 'items': <String>[]},
      {
        'clock': {'A': 0},
        'items': <String>[],
      },
      {
        'clock': {'A': 1},
        'items': ['not-a-key'],
      },
      {
        'clock': {'A': 1},
        'items': [k('a'), k('a')],
      },
      {
        'clock': {'A': 1},
        'items': List.generate(
          1001,
          (i) => i.toRadixString(16).padLeft(64, '0'),
        ),
      },
    ]) {
      expect(() => QueueRecord.fromJson(row), throwsFormatException);
    }
    final ok = QueueRecord.fromJson({
      'clock': {'A': 1},
      'items': [k('a')],
    });
    expect(ok.toJson(), {
      'clock': {'A': 1},
      'items': [k('a')],
    });
  });
}
