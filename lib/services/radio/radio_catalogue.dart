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
  static const _columns =
      'uuid\tname\turl\thomepage\ttags\tcountrycode\tlanguage\tcodec\tbitrate\thls';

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
    for (final line in const LineSplitter().convert(text)) {
      if (line.isEmpty) continue;
      if (line.startsWith('#')) {
        final tab = line.indexOf('\t');
        if (tab > 1) meta[line.substring(1, tab)] = line.substring(tab + 1);
        continue;
      }
      final f = line.split('\t');
      if (f.length != 10 || f[0].isEmpty || f[1].isEmpty) continue;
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
        ),
      );
    }
    if (meta['columns'] != _columns) {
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
