import 'package:drift/drift.dart';
import 'package:http/http.dart' as http;
import 'package:uuid/uuid.dart';

import '../db/app_database.dart';
import 'radio_directory.dart';
import 'station_playlist.dart';

/// Saved stations and the link handling around them. Playback is owned by
/// PlaybackService; this service never opens an audio stream itself.
class RadioService {
  final AppDatabase db;
  final http.Client? _client;
  final DateTime Function() now;
  RadioService(this.db, {this._client, DateTime Function()? now})
    : now = now ?? DateTime.now;

  /// Favorites first, then the most recently played, then by name.
  Stream<List<RadioStation>> watchStations() =>
      (db.select(db.radioStations)..orderBy([
            (s) => OrderingTerm.desc(s.favorite),
            (s) => OrderingTerm(
              expression: s.lastPlayedAtMs,
              mode: OrderingMode.desc,
              nulls: NullsOrder.last,
            ),
            (s) => OrderingTerm.asc(s.name),
          ]))
          .watch();

  Future<List<RadioStation>> stations() => watchStations().first;

  Future<RadioStation?> station(String id) => (db.select(
    db.radioStations,
  )..where((s) => s.id.equals(id))).getSingleOrNull();

  /// Adds a station from a link the listener typed. A playlist link is
  /// resolved to its first stream; the stored locator is the stream itself.
  Future<RadioStation> addFromLink(
    String link, {
    String? name,
    bool favorite = true,
  }) async {
    final url = StationPlaylist.parseStreamUrl(link);
    final entry = await StationPlaylist.resolve(url, client: _client);
    return save(
      name: _name(name) ?? entry.title ?? url.host,
      streamUrl: entry.url,
      favorite: favorite,
      details: DirectoryStation(
        uuid: '',
        name: '',
        streamUrl: entry.url,
        codec: entry.codec,
        bitrate: entry.bitrate,
        hls: entry.hls,
      ),
    );
  }

  /// Imports every HTTP(S) entry of an M3U/PLS file. Existing stations with the
  /// same stream locator are kept instead of duplicated.
  Future<List<RadioStation>> importPlaylist(String text, {Uri? base}) async {
    if (StationPlaylist.isHls(text)) {
      throw const StationLinkException(
        'This is a streaming segment playlist. Add its link instead.',
      );
    }
    final entries = StationPlaylist.parse(text, base: base);
    if (entries.isEmpty) {
      throw const StationLinkException(
        'The playlist contains no http:// or https:// stream',
      );
    }
    return [
      for (final entry in entries)
        await save(
          name: entry.title ?? entry.url.host,
          streamUrl: entry.url,
          favorite: true,
        ),
    ];
  }

  /// Saves a station, returning an existing row for the same stream.
  Future<RadioStation> save({
    required String name,
    required Uri streamUrl,
    bool favorite = true,
    String homepage = '',
    DirectoryStation? details,
  }) async {
    final url = StationPlaylist.parseStreamUrl(streamUrl.toString());
    final existing = await (db.select(
      db.radioStations,
    )..where((s) => s.streamUrl.equals(url.toString()))).getSingleOrNull();
    if (existing != null) {
      var updated = existing;
      if (details != null) updated = _withDetails(existing, details);
      if (favorite && !existing.favorite) {
        updated = updated.copyWith(favorite: true);
      }
      if (updated != existing) {
        await db.update(db.radioStations).replace(updated);
      }
      return updated;
    }
    final station = _withDetails(
      RadioStation(
        id: const Uuid().v4(),
        name: _name(name) ?? url.host,
        streamUrl: url.toString(),
        homepage: homepage,
        favorite: favorite,
        addedAtMs: now().millisecondsSinceEpoch,
        codec: '',
        bitrate: 0,
        hls: false,
        countryCode: '',
        language: '',
        tags: '',
        logoUrl: '',
        directoryUuid: '',
      ),
      details,
    );
    await db.into(db.radioStations).insert(station);
    return station;
  }

  /// Fills unknown details from [d]; what is already known stays.
  static RadioStation _withDetails(RadioStation s, DirectoryStation? d) {
    if (d == null) return s;
    String pick(String current, String next) =>
        current.isNotEmpty ? current : next.trim();
    final codec = d.codec.toUpperCase() == 'UNKNOWN' ? '' : d.codec;
    return s.copyWith(
      homepage: pick(s.homepage, d.homepage),
      codec: pick(s.codec, codec.toUpperCase()),
      bitrate: s.bitrate > 0 ? s.bitrate : d.bitrate,
      hls: s.hls || d.hls,
      countryCode: pick(s.countryCode, d.countryCode.toUpperCase()),
      language: pick(s.language, d.language),
      tags: pick(s.tags, d.tags.take(8).join(',')),
      logoUrl: pick(s.logoUrl, DirectoryStation.safeLogo(d.logoUrl)),
      directoryUuid: pick(s.directoryUuid, d.uuid),
    );
  }

  Future<void> rename(String id, String name) async {
    final value = _name(name);
    if (value == null) throw const StationLinkException('Enter a name');
    await (db.update(db.radioStations)..where((s) => s.id.equals(id))).write(
      RadioStationsCompanion(name: Value(value)),
    );
  }

  Future<void> setFavorite(String id, bool favorite) =>
      (db.update(db.radioStations)..where((s) => s.id.equals(id))).write(
        RadioStationsCompanion(favorite: Value(favorite)),
      );

  Future<void> markPlayed(String id) =>
      (db.update(db.radioStations)..where((s) => s.id.equals(id))).write(
        RadioStationsCompanion(
          lastPlayedAtMs: Value(now().millisecondsSinceEpoch),
        ),
      );

  Future<void> delete(String id) =>
      (db.delete(db.radioStations)..where((s) => s.id.equals(id))).go();

  /// An extended M3U of the given stations, readable by other players.
  static String exportM3u(Iterable<RadioStation> stations) {
    final buffer = StringBuffer('#EXTM3U\n');
    for (final station in stations) {
      final title = station.name.replaceAll(RegExp(r'[\r\n]+'), ' ');
      buffer
        ..writeln('#EXTINF:-1,$title')
        ..writeln(station.streamUrl);
    }
    return buffer.toString();
  }

  static String? _name(String? value) {
    final trimmed = value?.trim().replaceAll(RegExp(r'\s+'), ' ');
    return trimmed == null || trimmed.isEmpty ? null : trimmed;
  }
}
