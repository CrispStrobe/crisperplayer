import 'dart:convert';

/// One entry of a media playlist.
final class HlsSegment {
  HlsSegment(
    this.uri,
    this.sequence,
    this.seconds, {
    this.title,
    this.key,
    this.map,
    this.range,
  });
  final Uri uri;
  final int sequence;
  final double seconds;

  /// "Artist - Title" when the station announces songs in the playlist.
  final String? title;
  final HlsKey? key;
  final HlsMap? map;
  final HlsRange? range;
}

typedef HlsRange = ({int start, int length});
typedef HlsMap = ({Uri uri, HlsRange? range});

final class HlsKey {
  const HlsKey(this.method, this.uri, this.iv);
  final String method;
  final Uri? uri;

  /// Hexadecimal, without the prefix.
  final String? iv;
}

/// A parsed HLS playlist: either [variants] to choose from, best audio first,
/// or [segments] to play.
final class HlsPlaylist {
  HlsPlaylist._(this.variants, this.segments, this.target, this.ended);
  final List<Uri> variants;
  final List<HlsSegment> segments;

  /// The longest segment, in seconds: how often the playlist changes.
  final int target;

  /// No segments will follow.
  final bool ended;

  static bool matches(String text) =>
      text.trimLeft().replaceFirst('﻿', '').startsWith('#EXTM3U') &&
      text.contains('#EXT-X-');

  /// Relative addresses resolve against [base].
  static HlsPlaylist parse(String text, Uri base) {
    if (!matches(text)) throw const FormatException('Not an HLS playlist');
    final lines = const LineSplitter().convert(text);
    return text.contains('#EXT-X-STREAM-INF:')
        ? _master(lines, base)
        : _media(lines, base);
  }

  static HlsPlaylist _master(List<String> lines, Uri base) {
    final groups = <String, Uri>{};
    final found = <({Uri uri, int bandwidth, bool video, bool known})>[];
    Map<String, String>? info;
    for (final raw in lines) {
      final line = raw.trim();
      if (line.startsWith('#EXT-X-MEDIA:')) {
        final a = _attributes(line.substring(13));
        final group = a['GROUP-ID'], uri = a['URI'];
        if (a['TYPE'] != 'AUDIO' || group == null || uri == null) continue;
        if (!groups.containsKey(group) || a['DEFAULT'] == 'YES') {
          groups[group] = base.resolve(uri);
        }
      } else if (line.startsWith('#EXT-X-STREAM-INF:')) {
        info = _attributes(line.substring(18));
      } else if (line.isNotEmpty && !line.startsWith('#') && info != null) {
        final codecs = (info['CODECS'] ?? '')
            .split(',')
            .map((c) => c.trim().toLowerCase())
            .where((c) => c.isNotEmpty)
            .toList();
        final audio = codecs.where(_isAudio);
        final rendition = groups[info['AUDIO']];
        found.add((
          uri: rendition ?? base.resolve(line),
          bandwidth: int.tryParse(info['BANDWIDTH'] ?? '') ?? 0,
          video:
              rendition == null &&
              (info.containsKey('RESOLUTION') ||
                  codecs.any((c) => !_isAudio(c))),
          known: audio.isEmpty || audio.any(_plays),
        ));
        info = null;
      }
    }
    // Renditions can be named after the variants that use them, so this only
    // sorts at the end: playable audio first, then the best audio quality,
    // and with video the smallest, since only its audio is used.
    found.sort((a, b) {
      if (a.known != b.known) return a.known ? -1 : 1;
      if (a.video != b.video) return a.video ? 1 : -1;
      return a.video
          ? a.bandwidth.compareTo(b.bandwidth)
          : b.bandwidth.compareTo(a.bandwidth);
    });
    return HlsPlaylist._(
      {for (final v in found) v.uri}.toList(),
      const [],
      0,
      false,
    );
  }

  static bool _isAudio(String codec) => const [
    'mp4a',
    'ac-3',
    'ec-3',
    'ac-4',
    'opus',
    'flac',
    'mp3',
  ].any(codec.startsWith);

  /// AAC-LC, HE-AAC v1/v2 and MP3.
  static bool _plays(String codec) => const {
    'mp4a.40.2',
    'mp4a.40.02',
    'mp4a.40.5',
    'mp4a.40.05',
    'mp4a.40.29',
    'mp4a.40.34',
    'mp4a.67',
    'mp4a.69',
    'mp4a.6b',
    'mp3',
  }.contains(codec);

  static HlsPlaylist _media(List<String> lines, Uri base) {
    var sequence = 0, target = 0, ended = false;
    double? seconds;
    String? title;
    HlsKey? key;
    HlsMap? map;
    HlsRange? range;
    final segments = <HlsSegment>[];
    final ends = <Uri, int>{};
    for (final raw in lines) {
      final line = raw.trim();
      String? value(String tag) =>
          line.startsWith(tag) ? line.substring(tag.length) : null;
      if (line.isEmpty) continue;
      if (value('#EXTINF:') case final v?) {
        final comma = v.indexOf(',');
        seconds = double.tryParse(comma < 0 ? v : v.substring(0, comma));
        title = comma < 0 ? null : _title(v.substring(comma + 1).trim());
      } else if (value('#EXT-X-TARGETDURATION:') case final v?) {
        target = double.tryParse(v)?.round() ?? 0;
      } else if (value('#EXT-X-MEDIA-SEQUENCE:') case final v?) {
        sequence = int.tryParse(v) ?? 0;
      } else if (value('#EXT-X-KEY:') case final v?) {
        final a = _attributes(v);
        final method = a['METHOD'] ?? 'NONE', uri = a['URI'];
        key = method == 'NONE'
            ? null
            : HlsKey(
                method,
                uri == null ? null : base.resolve(uri),
                a['IV']?.replaceFirst(RegExp('^0[xX]'), ''),
              );
      } else if (value('#EXT-X-MAP:') case final v?) {
        final a = _attributes(v);
        final uri = a['URI'];
        map = uri == null
            ? null
            : (uri: base.resolve(uri), range: _range(a['BYTERANGE'], 0));
      } else if (value('#EXT-X-BYTERANGE:') case final v?) {
        range = _range(v, null);
      } else if (line == '#EXT-X-ENDLIST') {
        ended = true;
      } else if (!line.startsWith('#')) {
        final uri = base.resolve(line);
        if (range case (:final start, :final length) when start < 0) {
          range = (start: ends[uri] ?? 0, length: length);
        }
        if (range != null) ends[uri] = range.start + range.length;
        segments.add(
          HlsSegment(
            uri,
            sequence + segments.length,
            seconds ?? 0,
            title: title,
            key: key,
            map: map,
            range: range,
          ),
        );
        seconds = title = range = null;
      }
    }
    return HlsPlaylist._(const [], segments, target, ended);
  }

  /// `length[@start]`; a missing start continues the previous range.
  static HlsRange? _range(String? text, int? start) {
    if (text == null) return null;
    final parts = text.split('@');
    final length = int.tryParse(parts[0].trim());
    if (length == null || length <= 0) return null;
    return (
      start: parts.length > 1
          ? int.tryParse(parts[1].trim()) ?? 0
          : start ?? -1,
      length: length,
    );
  }

  static final _attribute = RegExp(r'([A-Za-z0-9_-]+)=("[^"]*"|[^",]*)');

  static Map<String, String> _attributes(String text) => {
    for (final m in _attribute.allMatches(text))
      m[1]!: m[2]!.startsWith('"')
          ? m[2]!.substring(1, m[2]!.length - 1)
          : m[2]!,
  };

  /// The song named in an `EXTINF` title. Stations write `title="…",
  /// artist="…"` or `Artist - Title`; file names, notes and markup are not
  /// titles.
  static String? _title(String text) {
    if (text.startsWith(RegExp(r'\w+="'))) {
      final a = _attributes(text);
      final title = a['title']?.trim() ?? '', artist = a['artist']?.trim();
      if (title.isEmpty) return null;
      return artist == null || artist.isEmpty ? title : '$artist - $title';
    }
    return text.contains(' - ') && !text.startsWith('<') ? text : null;
  }
}
