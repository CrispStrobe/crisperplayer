import 'dart:convert';

import 'package:crypto/crypto.dart';

/// The Up next queue in encrypted folder sync: one ordered list of books by
/// audio-content identity (never titles or paths), with a vector clock.
///
/// Books a device does not have stay in the list at their place, so a
/// device never drops what it cannot see. Concurrent changes merge against
/// the last version both sides started from: a removal on either side
/// sticks, an addition on either side is kept, and the order comes from a
/// fixed content rule, so every device reaches the same list.
class QueueRecord {
  final Map<String, int> clock;
  final List<String> items;

  const QueueRecord({required this.clock, required this.items});

  static const maxItems = 1000;
  static final _bookKey = RegExp(r'^[a-f0-9]{64}$');

  factory QueueRecord.fromJson(Map<String, dynamic> row) {
    final clock = Map<String, int>.from(row['clock'] as Map);
    final items = (row['items'] as List).cast<String>();
    if (clock.isEmpty ||
        clock.length > 100 ||
        clock.values.any((v) => v < 1 || v > 1 << 52) ||
        items.length > maxItems ||
        items.toSet().length != items.length ||
        items.any((i) => !_bookKey.hasMatch(i))) {
      throw const FormatException('Invalid queue record.');
    }
    return QueueRecord(clock: clock, items: List.unmodifiable(items));
  }

  Map<String, Object?> toJson() => {'clock': clock, 'items': items};

  String get _content =>
      sha256.convert(utf8.encode(jsonEncode(items))).toString();

  bool dominates(QueueRecord other) =>
      other.clock.entries.every((e) => (clock[e.key] ?? 0) >= e.value) &&
      clock.entries.any((e) => e.value > (other.clock[e.key] ?? 0));

  bool sameClock(QueueRecord other) =>
      clock.length == other.clock.length &&
      clock.entries.every((e) => other.clock[e.key] == e.value);

  bool sameItems(QueueRecord other) =>
      items.length == other.items.length &&
      List.generate(
        items.length,
        (i) => i,
      ).every((i) => items[i] == other.items[i]);

  static Map<String, int> _max(Map<String, int> a, Map<String, int> b) {
    final clock = {...a};
    for (final e in b.entries) {
      if ((clock[e.key] ?? 0) < e.value) clock[e.key] = e.value;
    }
    return clock;
  }

  /// Of two versions with the same clock, the one every device keeps.
  static QueueRecord pick(QueueRecord a, QueueRecord b) =>
      a._content.compareTo(b._content) >= 0 ? a : b;

  /// This device's change to [items], having seen [observed] too.
  QueueRecord change(
    String device,
    List<String> items, [
    QueueRecord? observed,
  ]) {
    final clock = observed == null
        ? {...this.clock}
        : _max(this.clock, observed.clock);
    clock[device] = (clock[device] ?? 0) + 1;
    return QueueRecord(clock: clock, items: List.unmodifiable(items));
  }

  /// The deterministic merge of concurrent [a] and [b], both derived from
  /// [base] (the last version this device agreed on; null if none). The
  /// version with the larger content hash gives the order; the other's
  /// additions follow in its own order; a removal by either side holds.
  static QueueRecord merge(QueueRecord a, QueueRecord b, QueueRecord? base) {
    final clock = _max(a.clock, b.clock);
    final ordered = a._content.compareTo(b._content) >= 0 ? [a, b] : [b, a];
    final first = ordered[0], second = ordered[1];
    final before = (base?.items ?? const <String>[]).toSet();
    final removed = {
      for (final item in before)
        if (!first.items.contains(item) || !second.items.contains(item)) item,
    };
    final result = <String>[
      for (final item in first.items)
        if (!removed.contains(item)) item,
    ];
    final seen = result.toSet();
    for (final item in second.items) {
      if (!removed.contains(item) && seen.add(item)) result.add(item);
    }
    return QueueRecord(
      clock: clock,
      items: List.unmodifiable(result.take(maxItems)),
    );
  }

  /// [known] in order, with every item of [old] that [foreign] (one this
  /// side cannot see or change) placed after the nearest item before it in
  /// [old] that is still in [known]; before everything if there is none.
  static List<T> weave<T>(
    List<T> known,
    List<T> old,
    bool Function(T) foreign,
  ) {
    final keep = known.toSet();
    final leading = <T>[];
    final after = <T, List<T>>{};
    T? anchor;
    for (final item in old) {
      if (foreign(item)) {
        if (anchor == null) {
          leading.add(item);
        } else {
          after.putIfAbsent(anchor, () => []).add(item);
        }
      } else if (keep.contains(item)) {
        anchor = item;
      }
    }
    return [
      ...leading,
      for (final item in known) ...[item, ...?after[item]],
    ];
  }
}
