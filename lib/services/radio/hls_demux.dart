import 'dart:convert';
import 'dart:typed_data';

/// What an HLS media segment contributes to the continuous stream: MP3 or
/// ADTS AAC frames, and the title its ID3 tag names, if any.
typedef HlsAudioData = ({Uint8List audio, String? title});

/// Takes the audio out of HLS media segments: raw MP3/ADTS ("packed audio"),
/// MPEG transport streams, and fragmented MP4 (AAC, rewrapped as ADTS).
///
/// Segments of one stream go through one instance in order; a transport
/// stream may announce its tracks only once.
final class HlsDemuxer {
  _Mp4Track? _track;
  final _ts = _TransportStream();

  /// The `EXT-X-MAP` initialization segment of fragmented MP4.
  void initialize(Uint8List data) => _track = _Mp4Track.parse(data);

  HlsAudioData demux(Uint8List data) {
    try {
      return _demux(data);
    } on RangeError {
      throw const FormatException('Damaged HLS segment');
    }
  }

  HlsAudioData _demux(Uint8List data) {
    String? title;
    var at = 0;
    while (data.length - at > 10 &&
        data[at] == 0x49 &&
        data[at + 1] == 0x44 &&
        data[at + 2] == 0x33) {
      final size = _syncSafe(data, at + 6);
      final end = at + 10 + size + (data[at + 5] & 0x10 != 0 ? 10 : 0);
      if (end > data.length) throw const FormatException('Truncated ID3 tag');
      title = _id3Title(Uint8List.sublistView(data, at, end)) ?? title;
      at = end;
    }
    final body = Uint8List.sublistView(data, at);
    if (body.isEmpty) return (audio: body, title: title);
    if (_TransportStream.matches(body)) {
      return (audio: _ts.audio(body), title: title);
    }
    if (body.length > 8 &&
        const {
          'styp',
          'moof',
          'ftyp',
          'sidx',
          'emsg',
          'prft',
        }.contains(latin1.decode(body.sublist(4, 8)))) {
      final track = _track ??= _Mp4Track.parse(body);
      return (audio: track.audio(body), title: title);
    }
    if (body.length > 2 && body[0] == 0xff && body[1] & 0xe0 == 0xe0) {
      return (audio: body, title: title);
    }
    throw const FormatException('Unknown HLS segment format');
  }
}

int _syncSafe(Uint8List d, int at) =>
    (d[at] & 0x7f) << 21 |
    (d[at + 1] & 0x7f) << 14 |
    (d[at + 2] & 0x7f) << 7 |
    (d[at + 3] & 0x7f);

int _u16(Uint8List d, int at) => d[at] << 8 | d[at + 1];
int _u32(Uint8List d, int at) => _u16(d, at) << 16 | _u16(d, at + 2);

/// "Artist - Title" from an ID3v2.3/2.4 tag's TPE1 and TIT2 frames.
String? _id3Title(Uint8List tag) {
  final version = tag[3];
  if (version != 3 && version != 4) return null;
  String? title, artist;
  var at = 10;
  while (at + 10 < tag.length && tag[at] != 0) {
    final id = latin1.decode(tag.sublist(at, at + 4));
    final size = version == 4 ? _syncSafe(tag, at + 4) : _u32(tag, at + 4);
    final end = at + 10 + size;
    if (size < 1 || end > tag.length) break;
    if (id == 'TIT2' || id == 'TPE1') {
      final body = tag.sublist(at + 11, end);
      final text = switch (tag[at + 10]) {
        0 => latin1.decode(body),
        3 => utf8.decode(body, allowMalformed: true),
        1 || 2 => _utf16(body),
        _ => '',
      }.split('\u0000').first.trim();
      // Some stations put whole XML documents here.
      if (text.isNotEmpty && !text.startsWith('<')) {
        id == 'TIT2' ? title = text : artist = text;
      }
    }
    at = end;
  }
  if (title == null) return null;
  return artist == null ? title : '$artist - $title';
}

String _utf16(Uint8List d) {
  var little = false, at = 0;
  if (d.length >= 2 && (_u16(d, 0) == 0xfeff || _u16(d, 0) == 0xfffe)) {
    little = d[0] == 0xff;
    at = 2;
  }
  return String.fromCharCodes([
    for (; at + 1 < d.length; at += 2)
      little ? d[at + 1] << 8 | d[at] : _u16(d, at),
  ]);
}

/// The first MP3 or ADTS AAC track of an MPEG transport stream.
final class _TransportStream {
  static const _packet = 188;
  int? _tablePid, _audioPid;

  // Program tables being assembled, by PID.
  final _sections = <int, List<int>>{};

  static bool matches(Uint8List d) =>
      d.length >= _packet &&
      d[0] == 0x47 &&
      (d.length < _packet * 2 || d[_packet] == 0x47);

  Uint8List audio(Uint8List data) {
    final out = BytesBuilder(copy: false);
    var at = 0;
    // Each segment starts with whole tables and audio units.
    var inUnit = false;
    _sections.clear();
    while (at + _packet <= data.length) {
      if (data[at] != 0x47) {
        at++;
        continue;
      }
      final p = Uint8List.sublistView(data, at, at + _packet);
      at += _packet;
      final starts = p[1] & 0x40 != 0;
      final pid = (p[1] & 0x1f) << 8 | p[2];
      var from = 4;
      if (p[3] & 0x20 != 0) from += 1 + p[4];
      if (p[3] & 0x10 == 0 || from >= _packet) continue;
      if (pid == 0 || pid == _tablePid) {
        _section(pid, p, from, starts);
      } else if (pid == _audioPid) {
        if (starts) {
          // PES header: 00 00 01, id, length, two flag bytes, header length.
          inUnit =
              from + 9 <= _packet &&
              p[from] == 0 &&
              p[from + 1] == 0 &&
              p[from + 2] == 1;
          if (!inUnit) continue;
          from += 9 + p[from + 8];
        }
        if (inUnit && from < _packet) out.add(p.sublist(from));
      }
    }
    if (_audioPid == null) {
      throw const FormatException('No MP3 or AAC track in the HLS segment');
    }
    return out.takeBytes();
  }

  void _section(int pid, Uint8List p, int from, bool starts) {
    if (starts) {
      from += 1 + p[from];
      if (from >= _packet) return;
      _sections[pid] = p.sublist(from).toList();
    } else {
      _sections[pid]?.addAll(p.sublist(from));
    }
    if (_sections[pid] == null) return;
    final s = Uint8List.fromList(_sections[pid]!);
    if (s.length < 3) return;
    final end = 3 + ((s[1] & 0x0f) << 8 | s[2]) - 4; // without the checksum
    if (s.length < end + 4) return;
    _sections.remove(pid);
    if (pid == 0 && s[0] == 0) {
      for (var i = 8; i + 4 <= end; i += 4) {
        if (_u16(s, i) != 0) {
          _tablePid = (s[i + 2] & 0x1f) << 8 | s[i + 3];
          return;
        }
      }
    } else if (s[0] == 2 && end > 12) {
      var i = 12 + ((s[10] & 0x0f) << 8 | s[11]);
      int? found;
      for (; i + 5 <= end; i += 5 + ((s[i + 3] & 0x0f) << 8 | s[i + 4])) {
        if (const {0x03, 0x04, 0x0f}.contains(s[i])) {
          found ??= (s[i + 1] & 0x1f) << 8 | s[i + 2];
        }
      }
      _audioPid = found;
    }
  }
}

/// The AAC track of a fragmented MP4, whose samples become ADTS frames.
final class _Mp4Track {
  _Mp4Track(this.id, this.rateIndex, this.channels, this.defaultSize);
  final int id, rateIndex, channels, defaultSize;

  static Iterable<({String type, int start, int from, int to})> _boxes(
    Uint8List d,
    int at,
    int end,
  ) sync* {
    while (at + 8 <= end) {
      var size = _u32(d, at), header = 8;
      if (size == 1 && at + 16 <= end) {
        size = _u32(d, at + 8) * 0x100000000 + _u32(d, at + 12);
        header = 16;
      } else if (size == 0) {
        size = end - at;
      }
      if (size < header || at + size > end) {
        throw const FormatException('Damaged MP4 segment');
      }
      yield (
        type: latin1.decode(d.sublist(at + 4, at + 8)),
        start: at,
        from: at + header,
        to: at + size,
      );
      at += size;
    }
  }

  static _Mp4Track parse(Uint8List d) {
    final sizes = <int, int>{};
    (int, int, int)? audio;
    for (final moov in _boxes(d, 0, d.length)) {
      if (moov.type != 'moov') continue;
      for (final b in _boxes(d, moov.from, moov.to)) {
        if (b.type == 'mvex') {
          for (final x in _boxes(d, b.from, b.to)) {
            if (x.type == 'trex') {
              sizes[_u32(d, x.from + 4)] = _u32(d, x.from + 16);
            }
          }
        } else if (b.type == 'trak' && audio == null) {
          audio = _audioTrack(d, b.from, b.to);
        }
      }
    }
    if (audio == null) {
      throw const FormatException('No AAC track in the HLS stream');
    }
    return _Mp4Track(audio.$1, audio.$2, audio.$3, sizes[audio.$1] ?? 0);
  }

  static (int, int, int)? _audioTrack(Uint8List d, int from, int to) {
    int? id;
    (int, int)? config;
    void walk(int from, int to) {
      for (final b in _boxes(d, from, to)) {
        switch (b.type) {
          case 'tkhd':
            id = _u32(d, b.from + (d[b.from] == 1 ? 20 : 12));
          case 'mdia' || 'minf' || 'stbl':
            walk(b.from, b.to);
          case 'stsd':
            walk(b.from + 8, b.to);
          case 'mp4a':
            walk(b.from + 28, b.to);
          case 'esds':
            config = _config(Uint8List.sublistView(d, b.from + 4, b.to));
        }
      }
    }

    walk(from, to);
    return id == null || config == null ? null : (id!, config!.$1, config!.$2);
  }

  /// Core sample rate index and channel count from an `esds` descriptor.
  static (int, int)? _config(Uint8List d) {
    var at = 0;
    while (at + 2 <= d.length) {
      final tag = d[at++];
      var size = 0;
      for (var i = 0; i < 4 && at < d.length; i++) {
        final b = d[at++];
        size = size << 7 | b & 0x7f;
        if (b & 0x80 == 0) break;
      }
      switch (tag) {
        case 3:
          at += 3; // Stream id and flags; nothing optional is used here.
        case 4:
          at += 13;
        case 5:
          if (size < 2 || at + 2 > d.length) return null;
          final type = d[at] >> 3;
          // 2 is AAC-LC; 5 and 29 wrap it as AAC+.
          if (type != 2 && type != 5 && type != 29) return null;
          final rate = (d[at] & 7) << 1 | d[at + 1] >> 7;
          final channels = d[at + 1] >> 3 & 0xf;
          return rate > 12 || channels < 1 || channels > 7
              ? null
              : (rate, channels);
        default:
          at += size;
      }
    }
    return null;
  }

  Uint8List audio(Uint8List d) {
    final out = BytesBuilder(copy: false);
    for (final moof in _boxes(d, 0, d.length)) {
      if (moof.type != 'moof') continue;
      for (final traf in _boxes(d, moof.from, moof.to)) {
        if (traf.type != 'traf') continue;
        var size = defaultSize, ours = false, relative = true;
        int? next;
        for (final b in _boxes(d, traf.from, traf.to)) {
          final flags = _u32(d, b.from) & 0xffffff;
          var at = b.from + 4;
          if (b.type == 'tfhd') {
            ours = _u32(d, at) == id;
            at += 4;
            if (flags & 1 != 0) {
              // An absolute position in a whole file that segments do not
              // have: the data simply follows the fragment.
              relative = false;
              at += 8;
            }
            if (flags & 2 != 0) at += 4;
            if (flags & 8 != 0) at += 4;
            if (flags & 0x10 != 0) size = _u32(d, at);
          } else if (b.type == 'trun' && ours) {
            final count = _u32(d, at);
            at += 4;
            var from = next ?? moof.to + 8;
            if (flags & 1 != 0) {
              if (relative) from = moof.start + _u32(d, at).toSigned(32);
              at += 4;
            }
            if (flags & 4 != 0) at += 4;
            for (var i = 0; i < count; i++) {
              if (flags & 0x100 != 0) at += 4;
              var length = size;
              if (flags & 0x200 != 0) {
                length = _u32(d, at);
                at += 4;
              }
              if (flags & 0x400 != 0) at += 4;
              if (flags & 0x800 != 0) at += 4;
              if (length <= 0 || length > 8184 || from + length > d.length) {
                throw const FormatException('Damaged MP4 segment');
              }
              out
                ..add(_adts(length))
                ..add(Uint8List.sublistView(d, from, from + length));
              from += length;
            }
            next = from;
          }
        }
      }
    }
    return out.takeBytes();
  }

  Uint8List _adts(int payload) {
    final n = payload + 7;
    return Uint8List.fromList([
      0xff,
      0xf1,
      1 << 6 | rateIndex << 2 | channels >> 2,
      (channels & 3) << 6 | n >> 11,
      n >> 3 & 0xff,
      (n & 7) << 5 | 0x1f,
      0xfc,
    ]);
  }
}
