import 'dart:math' as math;

typedef Span = ({int start, int end});

/// A book's listening map in encrypted folder sync (opt-in): for each track
/// by index, the union of the ranges played on any device, in milliseconds.
///
/// Listening only ever adds coverage, so two versions with the same history
/// of clears merge by union, in any order, on any device. Clearing the
/// history counts in [clears], a vector of clears per device: a version that
/// has seen a clear the other has not wins with its own ranges (the other's
/// were heard before that clear); concurrent clears keep both sides' ranges.
class CoverageRecord {
  final Map<String, int> clears;
  final Map<int, List<Span>> tracks;

  const CoverageRecord({this.clears = const {}, this.tracks = const {}});

  static const maxSpansPerTrack = 4000;

  factory CoverageRecord.fromJson(Map<String, dynamic> row) {
    final clears = Map<String, int>.from(row['clears'] as Map? ?? const {});
    final raw = row['tracks'] as Map;
    if (clears.length > 100 ||
        clears.values.any((v) => v < 1 || v > 1 << 52) ||
        raw.length > 10000) {
      throw const FormatException('Invalid coverage record.');
    }
    final tracks = <int, List<Span>>{};
    for (final e in raw.entries) {
      final index = int.tryParse('${e.key}');
      final spans = e.value as List;
      if (index == null || index < 0 || spans.length > maxSpansPerTrack) {
        throw const FormatException('Invalid coverage record.');
      }
      tracks[index] = normalize([
        for (final s in spans)
          if (s is List &&
              s.length == 2 &&
              s[0] is int &&
              s[1] is int &&
              s[0] >= 0 &&
              s[1] > s[0])
            (start: s[0] as int, end: s[1] as int)
          else
            throw const FormatException('Invalid coverage range.'),
      ]);
    }
    return CoverageRecord(clears: clears, tracks: tracks);
  }

  Map<String, Object?> toJson() => {
    if (clears.isNotEmpty) 'clears': clears,
    'tracks': {
      for (final e
          in (tracks.entries.toList()..sort((a, b) => a.key.compareTo(b.key))))
        if (e.value.isNotEmpty)
          '${e.key}': [
            for (final s in e.value) [s.start, s.end],
          ],
    },
  };

  bool get isEmpty => tracks.values.every((s) => s.isEmpty);

  /// Sorted, with overlapping or touching ranges joined. Gaps stay gaps: a
  /// skipped stretch is never filled in.
  static List<Span> normalize(Iterable<Span> spans) {
    final sorted = spans.toList()..sort((a, b) => a.start.compareTo(b.start));
    final result = <Span>[];
    for (final s in sorted) {
      if (result.isNotEmpty && s.start <= result.last.end) {
        final last = result.removeLast();
        result.add((start: last.start, end: math.max(last.end, s.end)));
      } else {
        result.add(s);
      }
    }
    return result.length > maxSpansPerTrack
        ? result.sublist(result.length - maxSpansPerTrack)
        : result;
  }

  static Map<int, List<Span>> _union(
    Map<int, List<Span>> a,
    Map<int, List<Span>> b,
  ) => {
    for (final index in {...a.keys, ...b.keys})
      index: normalize([...?a[index], ...?b[index]]),
  };

  /// Whether every range of [other] is inside this one's.
  bool covers(CoverageRecord other) {
    for (final MapEntry(key: index, value: spans) in other.tracks.entries) {
      final mine = tracks[index] ?? const <Span>[];
      for (final s in spans) {
        if (!mine.any((m) => m.start <= s.start && s.end <= m.end)) {
          return false;
        }
      }
    }
    return true;
  }

  bool sameClears(CoverageRecord other) =>
      clears.length == other.clears.length &&
      clears.entries.every((e) => other.clears[e.key] == e.value);

  bool _clearsDominate(CoverageRecord other) =>
      other.clears.entries.every((e) => (clears[e.key] ?? 0) >= e.value) &&
      clears.entries.any((e) => e.value > (other.clears[e.key] ?? 0));

  /// This record with [spans] added.
  CoverageRecord adding(Map<int, List<Span>> spans) =>
      CoverageRecord(clears: clears, tracks: _union(tracks, spans));

  /// [device] cleared the history; [spans] were played since.
  CoverageRecord cleared(String device, Map<int, List<Span>> spans) =>
      CoverageRecord(
        clears: {...clears, device: (clears[device] ?? 0) + 1},
        tracks: {for (final e in spans.entries) e.key: normalize(e.value)},
      );

  /// The same on every device, in either order.
  static CoverageRecord merge(CoverageRecord a, CoverageRecord b) {
    if (a.sameClears(b)) return a.adding(b.tracks);
    if (a._clearsDominate(b)) return a;
    if (b._clearsDominate(a)) return b;
    final clears = {...a.clears};
    for (final e in b.clears.entries) {
      if ((clears[e.key] ?? 0) < e.value) clears[e.key] = e.value;
    }
    return CoverageRecord(clears: clears, tracks: _union(a.tracks, b.tracks));
  }
}
