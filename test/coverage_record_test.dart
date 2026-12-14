import 'package:crisperplayer/services/sync/coverage_record.dart';
import 'package:flutter_test/flutter_test.dart';

Map<int, List<Span>> t(List<(int, int, int)> spans) {
  final out = <int, List<Span>>{};
  for (final (i, s, e) in spans) {
    out.putIfAbsent(i, () => []).add((start: s, end: e));
  }
  return out;
}

void main() {
  test('normalize joins touching ranges but never fills a gap', () {
    expect(
      CoverageRecord.normalize([
        (start: 50, end: 60),
        (start: 0, end: 10),
        (start: 10, end: 20),
        (start: 15, end: 18),
      ]),
      [(start: 0, end: 20), (start: 50, end: 60)],
    );
  });

  test('equal clears merge by union, in either order', () {
    final a = CoverageRecord(tracks: t([(0, 0, 10), (1, 5, 9)]));
    final b = CoverageRecord(tracks: t([(0, 8, 30)]));
    final ab = CoverageRecord.merge(a, b), ba = CoverageRecord.merge(b, a);
    expect(ab.toJson(), ba.toJson());
    expect(ab.tracks[0], [(start: 0, end: 30)]);
    expect(ab.covers(a) && ab.covers(b), isTrue);
  });

  test(
    'a clear the other side has not seen wins; concurrent clears keep both',
    () {
      final before = CoverageRecord(tracks: t([(0, 0, 100)]));
      final cleared = before.cleared('A', t([(0, 200, 210)]));
      expect(
        CoverageRecord.merge(
          before.adding(t([(0, 300, 310)])),
          cleared,
        ).toJson(),
        cleared.toJson(),
      );
      final other = before.cleared('B', t([(0, 400, 410)]));
      final both = CoverageRecord.merge(cleared, other);
      expect(both.clears, {'A': 1, 'B': 1});
      expect(both.tracks[0], [(start: 200, end: 210), (start: 400, end: 410)]);
      expect(CoverageRecord.merge(other, cleared).toJson(), both.toJson());
    },
  );

  test('round-trips and rejects malformed input', () {
    final r = CoverageRecord(
      clears: const {'A': 2},
      tracks: t([(1, 0, 5), (0, 3, 4)]),
    );
    expect(CoverageRecord.fromJson(r.toJson()).toJson(), r.toJson());
    for (final bad in [
      {
        'tracks': {'x': []},
      },
      {
        'tracks': {
          '0': [
            [5, 5],
          ],
        },
      },
      {
        'tracks': {
          '0': [
            [-1, 5],
          ],
        },
      },
      {
        'clears': {'A': 0},
        'tracks': {},
      },
    ]) {
      expect(() => CoverageRecord.fromJson(bad), throwsFormatException);
    }
  });
}
