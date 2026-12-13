import 'dart:convert';
import 'dart:io';
import 'dart:isolate';

import 'package:flutter/services.dart' show rootBundle;

import 'radio_directory.dart';
import 'station_playlist.dart';

/// The bundled offline station catalogue: a snapshot of the most played
/// Radio Browser stations (public-domain data), built by
/// `tool/build_radio_catalogue.dart`. Searching it sends nothing anywhere.
class RadioCatalogue {
  static const asset = 'assets/radio/stations.tsv.gz';

  /// Columns every snapshot must have; later ones (favicon) are optional.
  static const _required = [
    'uuid',
    'name',
    'url',
    'homepage',
    'tags',
    'countrycode',
    'language',
    'codec',
    'bitrate',
    'hls',
  ];

  final Future<List<int>> Function() _load;
  Future<CatalogueData>? _data;

  RadioCatalogue({Future<List<int>> Function()? load})
    : _load =
          load ??
          (() async => (await rootBundle.load(asset)).buffer.asUint8List());

  /// Decoded once, off the UI isolate, on first use.
  Future<CatalogueData> get data => _data ??= _decode(_load);

  // Static so the isolate closure captures only the bytes, never `this`.
  static Future<CatalogueData> _decode(
    Future<List<int>> Function() load,
  ) async {
    final bytes = await load();
    return Isolate.run(() => parse(bytes));
  }

  /// Parses the gzip TSV. Rows that fail validation are dropped.
  static CatalogueData parse(List<int> gzipped) {
    final text = utf8.decode(gzip.decode(gzipped), allowMalformed: true);
    final meta = <String, String>{};
    final stations = <DirectoryStation>[];
    var columns = const <String>[];
    var logo = -1;
    for (final line in const LineSplitter().convert(text)) {
      if (line.isEmpty) continue;
      if (line.startsWith('#')) {
        final tab = line.indexOf('\t');
        if (tab > 1) meta[line.substring(1, tab)] = line.substring(tab + 1);
        if (line.startsWith('#columns\t')) {
          columns = line.substring(9).split('\t');
          if (columns.length < _required.length ||
              !Iterable.generate(
                _required.length,
              ).every((i) => columns[i] == _required[i])) {
            throw const RadioDirectoryException(
              'The offline station catalogue has an unknown format',
            );
          }
          logo = columns.indexOf('favicon');
        }
        continue;
      }
      final f = line.split('\t');
      if (columns.isEmpty ||
          f.length != columns.length ||
          f[0].isEmpty ||
          f[1].isEmpty) {
        continue;
      }
      final Uri url;
      try {
        url = StationPlaylist.parseStreamUrl(f[2]);
      } on StationLinkException {
        continue;
      }
      final homepage = Uri.tryParse(f[3]);
      stations.add(
        DirectoryStation(
          uuid: f[0],
          name: f[1],
          streamUrl: url,
          homepage:
              homepage != null &&
                  {'http', 'https'}.contains(homepage.scheme) &&
                  homepage.userInfo.isEmpty
              ? f[3]
              : '',
          tags: f[4].isEmpty ? const [] : f[4].split(','),
          countryCode: f[5],
          language: f[6],
          codec: f[7],
          bitrate: int.tryParse(f[8]) ?? 0,
          hls: f[9] == '1',
          logoUrl: logo < 0 ? '' : DirectoryStation.safeLogo(f[logo]),
        ),
      );
    }
    if (columns.isEmpty) {
      throw const RadioDirectoryException(
        'The offline station catalogue has an unknown format',
      );
    }
    return CatalogueData(
      stations: stations,
      snapshot: meta['snapshot'] ?? '',
      source: meta['source'] ?? '',
    );
  }

  /// Stations matching [filter], one page at a time. Text matches every
  /// word against the name and genre tags, so typing narrows as you go.
  Future<List<DirectoryStation>> query(
    StationFilter filter, {
    int offset = 0,
  }) async {
    final all = (await data).stations;
    final words = filter.words;
    final c = filter.countryCode?.toUpperCase();
    final l = filter.language?.toLowerCase();
    final t = filter.tag?.toLowerCase();
    bool matches(DirectoryStation s) {
      if (filter.httpsOnly && s.streamUrl.scheme != 'https') return false;
      if (c != null && s.countryCode != c) return false;
      if (filter.minBitrate > 0 && s.bitrate < filter.minBitrate) return false;
      if (l != null && !s.languages.contains(l)) return false;
      if (t != null && !s.tags.any((x) => x.toLowerCase() == t)) return false;
      if (words.isEmpty) return true;
      final name = s.name.toLowerCase();
      return words.every(
        (w) =>
            name.contains(w) || s.tags.any((x) => x.toLowerCase().contains(w)),
      );
    }

    final hits = all.where(matches);
    final ordered = switch (filter.sort) {
      StationSort.popular => hits,
      StationSort.name =>
        hits.toList()..sort(
          (a, b) => a.name.toLowerCase().compareTo(b.name.toLowerCase()),
        ),
      // Stable: equal bitrates keep popularity order.
      StationSort.bitrate => _stableSorted(
        hits.toList(),
        (a, b) => b.bitrate.compareTo(a.bitrate),
      ),
    };
    return ordered
        .skip(offset < 0 ? 0 : offset)
        .take(RadioDirectory.pageSize)
        .toList();
  }

  static List<T> _stableSorted<T>(List<T> items, int Function(T, T) compare) {
    final indexed = [for (var i = 0; i < items.length; i++) (i, items[i])];
    indexed.sort((a, b) {
      final c = compare(a.$2, b.$2);
      return c != 0 ? c : a.$1.compareTo(b.$1);
    });
    return [for (final e in indexed) e.$2];
  }

  /// Most played stations, optionally narrowed to a genre tag (exact,
  /// case-insensitive) and/or a country code. No query needed: this is the
  /// browse view.
  Future<List<DirectoryStation>> browse({
    String? tag,
    String? countryCode,
    int offset = 0,
    bool httpsOnly = false,
  }) async {
    final t = tag?.toLowerCase();
    final c = countryCode?.toUpperCase();
    return (await data).stations
        .where(
          (s) =>
              (!httpsOnly || s.streamUrl.scheme == 'https') &&
              (c == null || s.countryCode == c) &&
              (t == null || s.tags.any((x) => x.toLowerCase() == t)),
        )
        .skip(offset < 0 ? 0 : offset)
        .take(RadioDirectory.pageSize)
        .toList();
  }

  /// Same contract as [RadioDirectory.search]: pages of
  /// [RadioDirectory.pageSize], most played first.
  Future<List<DirectoryStation>> search(
    String query, {
    DirectoryField field = DirectoryField.name,
    int offset = 0,
    bool httpsOnly = false,
  }) async {
    final text = query.trim().toLowerCase();
    if (text.isEmpty) return const [];
    if (text.length > 100) {
      throw const RadioDirectoryException('The search is too long');
    }
    final words = text.split(RegExp(r'\s+'));
    bool matches(DirectoryStation s) => switch (field) {
      DirectoryField.name => words.every(
        (w) => s.name.toLowerCase().contains(w),
      ),
      DirectoryField.tag => s.tags.any((t) => t.toLowerCase().contains(text)),
      DirectoryField.countryCode => s.countryCode.toLowerCase() == text,
      DirectoryField.language => s.language.toLowerCase().contains(text),
    };
    return (await data).stations
        .where(
          (s) => (!httpsOnly || s.streamUrl.scheme == 'https') && matches(s),
        )
        .skip(offset < 0 ? 0 : offset)
        .take(RadioDirectory.pageSize)
        .toList();
  }
}

class CatalogueData {
  /// The most common genre tags, most frequent first. Computed once.
  late final List<String> topTags = () {
    final counts = <String, int>{};
    for (final s in stations) {
      for (final tag in s.tags) {
        final t = tag.trim().toLowerCase();
        if (t.length < 3 || t.length > 20 || t == 'music') continue;
        counts[t] = (counts[t] ?? 0) + 1;
      }
    }
    final sorted = counts.entries.toList()
      ..sort((a, b) => b.value.compareTo(a.value));
    return [for (final e in sorted.take(24)) e.key];
  }();

  /// Spoken languages with stations, most stations first.
  late final List<String> languages = () {
    final counts = <String, int>{};
    for (final s in stations) {
      for (final l in s.languages) {
        if (l.length >= 3 && l.length <= 24) counts[l] = (counts[l] ?? 0) + 1;
      }
    }
    final sorted = counts.entries.where((e) => e.value >= 5).toList()
      ..sort((a, b) => b.value.compareTo(a.value));
    return [for (final e in sorted) e.key];
  }();

  /// Country codes with stations, most stations first.
  late final List<String> countries = () {
    final counts = <String, int>{};
    for (final s in stations) {
      if (s.countryCode.length == 2) {
        counts[s.countryCode] = (counts[s.countryCode] ?? 0) + 1;
      }
    }
    final sorted = counts.entries.toList()
      ..sort((a, b) => b.value.compareTo(a.value));
    return [for (final e in sorted) e.key];
  }();

  final List<DirectoryStation> stations;

  /// ISO date the snapshot was built.
  final String snapshot;
  final String source;
  CatalogueData({
    required this.stations,
    required this.snapshot,
    required this.source,
  });
}
