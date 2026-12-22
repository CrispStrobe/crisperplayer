// SPDX-License-Identifier: MIT
part of 'decoder.dart';

/// Ogg pages and packets (RFC 3533), and Vorbis or Opus decoding through
/// Glint, one packet per native call. Used for local files ([_OggDecoder]) and
/// for internet radio ([_LiveDecoder]).

final class _OggInfo extends Struct {
  @Int32()
  external int sampleRate;
  @Int32()
  external int channels;
  @Int32()
  external int maxFrames;
}

typedef _VorbisCreateNative =
    Pointer<Void> Function(
      Pointer<Uint8>,
      Int32,
      Pointer<Uint8>,
      Int32,
      Pointer<_OggInfo>,
    );
typedef _VorbisCreateDart =
    Pointer<Void> Function(
      Pointer<Uint8>,
      int,
      Pointer<Uint8>,
      int,
      Pointer<_OggInfo>,
    );
typedef _OggFreeNative = Void Function(Pointer<Void>);
typedef _OggFreeDart = void Function(Pointer<Void>);
typedef _VorbisRestartNative = Int32 Function(Pointer<Void>);
typedef _VorbisRestartDart = int Function(Pointer<Void>);
typedef _VorbisDecodeNative =
    Int32 Function(Pointer<Void>, Pointer<Uint8>, Int32, Pointer<Float>, Int32);
typedef _VorbisDecodeDart =
    int Function(Pointer<Void>, Pointer<Uint8>, int, Pointer<Float>, int);
typedef _OpusCreateNative =
    Pointer<Void> Function(Int32, Int32, Int32, Pointer<Uint8>);
typedef _OpusCreateDart = Pointer<Void> Function(int, int, int, Pointer<Uint8>);

/// How each channel of the Vorbis order (also Opus mapping family 1) goes
/// into stereo: (left, right). Fronts to their side, the centre to both at
/// -3 dB, surround and rear channels to their side at -3 dB, LFE left out.
const _downmix = <int, List<(double, double)>>{
  3: [(1, 0), (.7071, .7071), (0, 1)],
  4: [(1, 0), (0, 1), (.7071, 0), (0, .7071)],
  5: [(1, 0), (.7071, .7071), (0, 1), (.7071, 0), (0, .7071)],
  6: [(1, 0), (.7071, .7071), (0, 1), (.7071, 0), (0, .7071), (0, 0)],
  7: [(1, 0), (.7071, .7071), (0, 1), (.7071, 0), (0, .7071), (.5, .5), (0, 0)],
  8: [
    (1, 0), (.7071, .7071), (0, 1), (.7071, 0), //
    (0, .7071), (.7071, 0), (0, .7071), (0, 0),
  ],
};

/// The largest page: header, 255 lacing values, 255 full segments.
const _oggMaxPage = 27 + 255 + 255 * 255;

/// Opus packets last at most 120 ms.
const _opusMaxFrames = 5760;

final Uint32List _oggCrcTable = () {
  final table = Uint32List(256);
  for (var i = 0; i < 256; i++) {
    var r = i << 24;
    for (var k = 0; k < 8; k++) {
      r = (r & 0x80000000) != 0 ? (r << 1) ^ 0x04c11db7 : r << 1;
      r &= 0xffffffff;
    }
    table[i] = r;
  }
  return table;
}();

final class _OggPage {
  _OggPage._(this.data, this.lacingCount);

  /// The whole page, header included; a copy, owned by the page.
  final Uint8List data;
  final int lacingCount;

  int get length => data.length;
  int get flags => data[5];
  bool get continued => flags & 1 != 0;
  bool get firstOfStream => flags & 2 != 0;
  bool get lastOfStream => flags & 4 != 0;

  /// The position after the last packet that ends on this page; -1 if none.
  int get granule => ByteData.sublistView(data).getInt64(6, Endian.little);
  int get serial => ByteData.sublistView(data).getUint32(14, Endian.little);

  /// Bytes needed before a page at [at] can be judged, or 0 if [data] holds
  /// enough. Call before [parse].
  static int missing(Uint8List data, int at) {
    final left = data.length - at;
    if (left < 27) return 27 - left;
    final header = 27 + data[at + 26];
    if (left < header) return header - left;
    var body = 0;
    for (var i = 0; i < data[at + 26]; i++) {
      body += data[at + 27 + i];
    }
    return math.max(0, header + body - left);
  }

  /// The page at [at], or null if none starts there or its CRC fails.
  /// [data] must hold the whole page ([missing] returned 0).
  static _OggPage? parse(Uint8List data, int at) {
    if (!_matches(data, at, 'OggS') || data[at + 4] != 0) return null;
    final count = data[at + 26];
    var body = 0;
    for (var i = 0; i < count; i++) {
      body += data[at + 27 + i];
    }
    final page = Uint8List.fromList(
      Uint8List.sublistView(data, at, at + 27 + count + body),
    );
    final stored = ByteData.sublistView(page).getUint32(22, Endian.little);
    var crc = 0;
    for (var i = 0; i < page.length; i++) {
      final byte = i >= 22 && i < 26 ? 0 : page[i];
      crc =
          ((crc << 8) & 0xffffffff) ^ _oggCrcTable[((crc >> 24) ^ byte) & 0xff];
    }
    return crc == stored ? _OggPage._(page, count) : null;
  }
}

/// Joins page segments into packets for one logical stream.
final class _OggPackets {
  _OggPackets(this.serial);
  final int serial;
  final _partial = BytesBuilder();

  /// Set after a seek or when joining a broadcast: the first page's leading
  /// fragment belongs to a packet whose start was never seen.
  bool _joined = true;

  /// The packets completed on [page]; the page's granule belongs to the last.
  List<Uint8List> add(_OggPage page) {
    final packets = <Uint8List>[];
    var dropping = page.continued && (_joined || _partial.isEmpty);
    if (!page.continued) _partial.clear();
    _joined = false;
    var at = 27 + page.lacingCount;
    for (var i = 0; i < page.lacingCount; i++) {
      final size = page.data[27 + i];
      if (!dropping) {
        _partial.add(Uint8List.sublistView(page.data, at, at + size));
      }
      at += size;
      if (size < 255) {
        if (!dropping) packets.add(_partial.takeBytes());
        dropping = false;
      }
    }
    return packets;
  }

  void restart() {
    _partial.clear();
    _joined = true;
  }
}

/// One logical Vorbis or Opus stream: its headers, then its audio packets.
final class _OggCodec {
  _OggCodec(this._library);
  final DynamicLibrary _library;

  bool opus = false;

  /// Ogg FLAC: one FLAC frame per packet.
  _FlacFrames? _flac;
  bool get flac => _flac != null;
  int sampleRate = 0, channels = 0;

  /// Opus: frames at the start of the stream that are not presented.
  int preSkip = 0;
  double _gain = 1;

  /// "Artist - Title" from the comment header, when it names a title.
  String? title;

  int _headersLeft = -1;
  Uint8List? _vorbisId;
  Pointer<Void> _context = nullptr;
  Pointer<Uint8> _packet = nullptr;
  int _packetSize = 0;

  /// Decoded interleaved frames of the last [decode], in [channels].
  Pointer<Float> get pcm => _flac?.pcm ?? (_stereo != nullptr ? _stereo : _pcm);
  Pointer<Float> _pcm = nullptr;

  /// Channels the codec decodes; more than two are mixed into [_stereo].
  int _decoded = 0;
  Pointer<Float> _stereo = nullptr;

  void _allocate() {
    channels = math.min(_decoded, 2);
    _pcm = calloc<Float>(maxFrames * _decoded);
    if (_decoded > 2) _stereo = calloc<Float>(maxFrames * 2);
  }

  int maxFrames = 0;

  bool get ready => _headersLeft == 0;

  /// Takes the next header packet. Throws for anything but Vorbis, Opus
  /// (mono, stereo or surround, which is mixed into stereo) or FLAC.
  void header(Uint8List packet) {
    if (_headersLeft < 0) {
      if (_matches(packet, 0, 'OpusHead') && packet.length >= 19) {
        final b = ByteData.sublistView(packet);
        if (packet[8] >> 4 != 0) {
          throw const FormatException('Unsupported Opus version');
        }
        final count = packet[9], family = packet[18];
        preSkip = b.getUint16(10, Endian.little);
        _gain = math.pow(10, b.getInt16(16, Endian.little) / 5120).toDouble();
        // Family 0: mono or stereo, one stream. Family 1: the Vorbis
        // layouts up to 7.1, as several streams.
        final layout = switch (family) {
          0 when count >= 1 && count <= 2 => (
            streams: 1,
            coupled: count - 1,
            mapping: [0, 1].sublist(0, count),
          ),
          1 when count >= 1 && count <= 8 && packet.length >= 21 + count => (
            streams: packet[19],
            coupled: packet[20],
            mapping: packet.sublist(21, 21 + count),
          ),
          _ => null,
        };
        if (layout == null) {
          throw const FormatException('Unsupported Opus channel layout');
        }
        opus = true;
        sampleRate = 48000;
        maxFrames = _opusMaxFrames;
        _decoded = count;
        final mapping = calloc<Uint8>(count);
        try {
          mapping.asTypedList(count).setAll(0, layout.mapping);
          _context = _library
              .lookupFunction<_OpusCreateNative, _OpusCreateDart>(
                'ca_glint_opus_create',
              )(count, layout.streams, layout.coupled, mapping);
        } finally {
          calloc.free(mapping);
        }
        if (_context == nullptr) {
          throw const FormatException('Unsupported Opus channel layout');
        }
        _allocate();
        _headersLeft = 1;
        return;
      }
      if (packet.length >= 51 &&
          packet[0] == 0x7f &&
          _matches(packet, 1, 'FLAC') &&
          _matches(packet, 9, 'fLaC') &&
          packet[13] & 0x7f == 0) {
        final frames = _FlacFrames(
          Uint8List.fromList(Uint8List.sublistView(packet, 17, 51)),
          _library,
        );
        _flac = frames;
        sampleRate = frames.sampleRate;
        channels = frames.channels;
        maxFrames = frames.maxBlock;
        // The further metadata packets; 0 means their number is not stated,
        // and decode() passes over them.
        _headersLeft = packet[7] << 8 | packet[8];
        return;
      }
      if (_vorbisHeader(packet, 1)) {
        _vorbisId = packet;
        _headersLeft = 2;
        return;
      }
      throw const FormatException(
        'The Ogg stream holds neither Vorbis, Opus nor FLAC',
      );
    }
    if (flac) {
      // A metadata block; a comment block may name the title.
      if (packet.isNotEmpty && packet[0] & 0x7f == 4) {
        title = _comments(packet, 4) ?? title;
      }
      _headersLeft--;
      return;
    }
    if (opus) {
      if (!_matches(packet, 0, 'OpusTags')) {
        throw const FormatException('Missing Opus comment header');
      }
      title = _comments(packet, 8);
      _headersLeft = 0;
      return;
    }
    if (_headersLeft == 2) {
      if (!_vorbisHeader(packet, 3)) {
        throw const FormatException('Missing Vorbis comment header');
      }
      title = _comments(packet, 7);
      _headersLeft = 1;
      return;
    }
    if (!_vorbisHeader(packet, 5)) {
      throw const FormatException('Missing Vorbis setup header');
    }
    final id = _vorbisId!;
    final idBytes = calloc<Uint8>(id.length);
    final setupBytes = calloc<Uint8>(packet.length);
    final info = calloc<_OggInfo>();
    try {
      idBytes.asTypedList(id.length).setAll(0, id);
      setupBytes.asTypedList(packet.length).setAll(0, packet);
      _context = _library
          .lookupFunction<_VorbisCreateNative, _VorbisCreateDart>(
            'ca_glint_vorbis_create',
          )(idBytes, id.length, setupBytes, packet.length, info);
      if (_context == nullptr) {
        throw const FormatException('Unsupported or corrupt Vorbis stream');
      }
      sampleRate = info.ref.sampleRate;
      _decoded = info.ref.channels;
      maxFrames = info.ref.maxFrames;
    } finally {
      calloc.free(idBytes);
      calloc.free(setupBytes);
      calloc.free(info);
    }
    _allocate();
    _headersLeft = 0;
  }

  static bool _vorbisHeader(Uint8List packet, int type) =>
      packet.length >= 7 && packet[0] == type && _matches(packet, 1, 'vorbis');

  /// Vorbis comments (also used by Opus) after a [prefix] of bytes.
  static String? _comments(Uint8List packet, int prefix) {
    try {
      final b = ByteData.sublistView(packet);
      var at = prefix;
      at += 4 + b.getUint32(at, Endian.little);
      final count = b.getUint32(at, Endian.little);
      at += 4;
      String? artist, title;
      for (var i = 0; i < count && i < 1000; i++) {
        final length = b.getUint32(at, Endian.little);
        at += 4;
        if (at + length > packet.length) break;
        final text = utf8.decode(
          Uint8List.sublistView(packet, at, at + length),
          allowMalformed: true,
        );
        at += length;
        final equals = text.indexOf('=');
        if (equals < 0) continue;
        final value = text.substring(equals + 1).trim();
        if (value.isEmpty) continue;
        switch (text.substring(0, equals).toUpperCase()) {
          case 'ARTIST':
            artist ??= value;
          case 'TITLE':
            title ??= value;
        }
      }
      if (title == null) return null;
      return artist == null ? title : '$artist - $title';
    } on RangeError {
      return null;
    }
  }

  /// Decodes one audio packet into [pcm]: frames, which may be 0 (Vorbis
  /// after a restart), or -1 for a corrupt packet.
  int decode(Uint8List packet) {
    if (packet.isEmpty) return 0;
    if (_flac case final frames?) {
      // Metadata packets whose number was not stated, or a frame.
      if (packet[0] != 0xff) return 0;
      return frames.decode(packet)?.$1 ?? -1;
    }
    if (packet.length > _packetSize) {
      if (_packet != nullptr) calloc.free(_packet);
      _packetSize = math.max(packet.length, 4096);
      _packet = calloc<Uint8>(_packetSize);
    }
    _packet.asTypedList(packet.length).setAll(0, packet);
    final frames = _library
        .lookupFunction<_VorbisDecodeNative, _VorbisDecodeDart>(
          opus ? 'ca_glint_opus_decode' : 'ca_glint_vorbis_decode',
        )(_context, _packet, packet.length, _pcm, maxFrames);
    if (frames < 0) return -1;
    if (_stereo != nullptr) _mixDown(frames);
    if (_gain != 1) {
      final samples = pcm.asTypedList(frames * channels);
      for (var i = 0; i < samples.length; i++) {
        samples[i] *= _gain;
      }
    }
    return frames;
  }

  /// Mixes the [_decoded] channels of [frames] into [_stereo], keeping the
  /// sum of each side's weights at 1 so that nothing clips.
  void _mixDown(int frames) {
    final weights = _downmix[_decoded]!;
    var left = 0.0, right = 0.0;
    for (final (l, r) in weights) {
      left += l;
      right += r;
    }
    final input = _pcm.asTypedList(frames * _decoded);
    final output = _stereo.asTypedList(frames * 2);
    for (var i = 0; i < frames; i++) {
      var l = 0.0, r = 0.0;
      for (var c = 0; c < _decoded; c++) {
        final v = input[i * _decoded + c];
        l += v * weights[c].$1;
        r += v * weights[c].$2;
      }
      output[i * 2] = l / left;
      output[i * 2 + 1] = r / right;
    }
  }

  /// Forgets decoder history before decoding from somewhere else.
  void restart() {
    if (flac) return; // FLAC frames are independent.
    final failed = _library
        .lookupFunction<_VorbisRestartNative, _VorbisRestartDart>(
          opus ? 'ca_glint_opus_restart' : 'ca_glint_vorbis_restart',
        )(_context);
    if (failed != 0) throw StateError('Cannot restart the Glint decoder');
  }

  void dispose() {
    _flac?.dispose();
    _flac = null;
    if (_context != nullptr) {
      _library.lookupFunction<_OggFreeNative, _OggFreeDart>(
        opus ? 'ca_glint_opus_destroy' : 'ca_glint_vorbis_destroy',
      )(_context);
    }
    if (_packet != nullptr) calloc.free(_packet);
    if (_pcm != nullptr) calloc.free(_pcm);
    if (_stereo != nullptr) calloc.free(_stereo);
    _context = nullptr;
    _packet = nullptr;
    _pcm = nullptr;
    _stereo = nullptr;
  }
}

/// A decoded block whose place in the stream is known: [start] counts
/// samples from the beginning of the stream, as Ogg granules do.
typedef _OggBlock = ({int start, Float32List samples});

/// An Ogg Vorbis or Opus file. The first logical stream is played; the
/// last page's granule gives the exact length, and seeks bisect the file by
/// granule, so neither needs an index or a full scan.
final class _OggDecoder implements PcmDecoder {
  _OggDecoder._(
    this._reader,
    this._codec,
    this._serial,
    this._audioStart,
    this._end,
    this._ownsReader,
  ) : _packets = _OggPackets(_serial),
      _offset = _audioStart;

  /// An Ogg file: one logical stream, or several one after the other (a
  /// chained file, such as `cat a.ogg b.ogg`).
  static PcmDecoder openFile(_FileReader reader, DynamicLibrary library) {
    final first = open(reader, library, owner: false);
    try {
      // Chained only if the file ends in another stream; checked by the last
      // page alone, so that a plain remote file is not scanned.
      final last = first._lastSerial();
      if (last == null || last == first._serial) {
        first._end = reader.length;
        first.totalFrames = first._findLength();
        first._ownsReader = true;
        return first;
      }
      first.dispose();
      return _ChainedOggDecoder.open(reader, library);
    } catch (_) {
      // PcmDecoder.openSource closes the file.
      first.dispose();
      rethrow;
    }
  }

  /// The stream whose headers begin at [start], ending at [end] (by default
  /// the end of the file). Its length is left to the caller.
  static _OggDecoder open(
    _FileReader reader,
    DynamicLibrary library, {
    int start = 0,
    int? end,
    bool owner = true,
  }) {
    final limit = end ?? reader.length;
    final codec = _OggCodec(library);
    try {
      var offset = start;
      _OggPackets? packets;
      while (!codec.ready) {
        final page = _readPage(reader, offset, end: limit);
        if (page == null) {
          throw const FormatException('Ogg file ends inside its headers');
        }
        offset += page.length;
        packets ??= _OggPackets(page.serial).._joined = false;
        if (page.serial != packets.serial) continue;
        for (final packet in packets.add(page)) {
          if (codec.ready) {
            throw const FormatException('Ogg audio shares a page with headers');
          }
          codec.header(packet);
        }
      }
      return _OggDecoder._(
        reader,
        codec,
        packets!.serial,
        offset,
        limit,
        owner,
      );
    } catch (_) {
      codec.dispose();
      rethrow;
    }
  }

  final _FileReader _reader;
  final _OggCodec _codec;
  final int _serial;
  final int _audioStart;

  /// Where this stream's part of the file ends.
  int _end;
  bool _ownsReader;
  final _OggPackets _packets;

  /// The next page to read.
  int _offset;

  /// Packets not yet decoded, each with the granule it ends at, or -1.
  final _queue = ListQueue<(Uint8List, int)>();

  /// Decoded blocks whose position is not known yet: that takes a granule.
  final _unplaced = <Float32List>[];
  int? _nextStart;
  final _ready = ListQueue<_OggBlock>();
  bool _ended = false;
  int _position = 0, _badPackets = 0;
  bool _disposed = false;

  @override
  int get sampleRate => _codec.sampleRate;
  @override
  int get channels => _codec.channels;
  @override
  late final int totalFrames;
  @override
  int get positionFrames => _position;
  @override
  String get format => _codec.opus
      ? 'opus'
      : _codec.flac
      ? 'ogg-flac'
      : 'vorbis';

  /// The whole page at [offset], or null at the end or on damage.
  static _OggPage? _readPage(_FileReader reader, int offset, {int? end}) {
    final left = (end ?? reader.length) - offset;
    if (left < 27) return null;
    var view = reader.bytes(offset, math.min(left, 27 + 255));
    if (!_matches(view, 0, 'OggS')) return null;
    final missing = _OggPage.missing(view, 0);
    if (missing > 0) {
      if (view.length + missing > left) return null;
      view = reader.bytes(offset, view.length + missing);
    }
    return _OggPage.parse(view, 0);
  }

  /// The first page of this stream at or after [from], with its offset.
  (int, _OggPage)? _pageAfter(int from, {int limit = 4 * _oggMaxPage}) {
    var at = from;
    final end = math.min(_end, from + limit);
    while (at + 27 <= end) {
      // A copy: reading a page replaces the reader's cache.
      final chunk = Uint8List.fromList(
        _reader.bytes(at, math.min(end - at, 64 * 1024)),
      );
      for (var i = 0; i + 4 <= chunk.length; i++) {
        if (chunk[i] != 0x4f || !_matches(chunk, i, 'OggS')) continue;
        final page = _readPage(_reader, at + i, end: _end);
        if (page != null && page.serial == _serial) return (at + i, page);
      }
      at += math.max(1, chunk.length - 3);
    }
    return null;
  }

  int _findLength() {
    var granule = -1;
    var from = math.max(_audioStart, _end - 2 * _oggMaxPage);
    while (granule < 0 && from >= _audioStart) {
      var at = from;
      while (true) {
        final found = _pageAfter(at, limit: _end - at);
        if (found == null) break;
        if (found.$2.granule >= 0) granule = found.$2.granule;
        at = found.$1 + found.$2.length;
      }
      if (from == _audioStart) break;
      from = math.max(_audioStart, from - 4 * _oggMaxPage);
    }
    if (granule < 0) throw const FormatException('Ogg file holds no audio');
    return math.max(0, granule - _codec.preSkip);
  }

  /// Fills [_ready]; false at the end of the stream.
  bool _fill() {
    while (_ready.isEmpty) {
      if (_queue.isEmpty) {
        if (_ended) return false;
        var page = _readPage(_reader, _offset, end: _end);
        if (page == null && _offset < _end) {
          // Damage: go on at the next intact page of this stream.
          final next = _pageAfter(_offset + 1);
          if (next != null) {
            _offset = next.$1;
            page = next.$2;
            _packets.restart();
          }
        }
        if (page == null) {
          _ended = true;
          continue;
        }
        _offset += page.length;
        if (page.serial != _serial) {
          // Another logical stream: multiplexed, or chained after this one.
          if (page.firstOfStream) _ended = true;
          continue;
        }
        final packets = _packets.add(page);
        for (var i = 0; i < packets.length; i++) {
          _queue.add((packets[i], i == packets.length - 1 ? page.granule : -1));
        }
        if (page.lastOfStream) _ended = true;
        continue;
      }
      final (packet, granule) = _queue.removeFirst();
      final frames = _codec.decode(packet);
      if (frames < 0) {
        // A damaged packet is passed over; many in a row are not audio.
        if (++_badPackets > 100) {
          throw const FormatException('Corrupt Ogg audio');
        }
        continue;
      }
      _badPackets = 0;
      if (frames > 0) {
        final samples = Float32List.fromList(
          _codec.pcm.asTypedList(frames * channels),
        );
        final start = _nextStart;
        if (start == null) {
          _unplaced.add(samples);
        } else {
          _ready.add((start: start, samples: samples));
          _nextStart = start + frames;
        }
      }
      if (granule >= 0 && _nextStart == null) {
        // The first granule after a seek places everything decoded since.
        var start = granule;
        for (final block in _unplaced) {
          start -= block.length ~/ channels;
        }
        for (final block in _unplaced) {
          _ready.add((start: start, samples: block));
          start += block.length ~/ channels;
        }
        _unplaced.clear();
        _nextStart = granule;
      }
    }
    return true;
  }

  @override
  int readFrames(Pointer<Float> destination, int maxFrames) {
    if (_disposed) throw StateError('Decoder has been disposed');
    final wanted = math.min(
      math.min(maxFrames, _maxReadFrames),
      totalFrames - _position,
    );
    if (wanted <= 0) return 0;
    final out = destination.asTypedList(wanted * channels);
    var written = 0;
    while (written < wanted && _fill()) {
      final block = _ready.first;
      final frames = block.samples.length ~/ channels;
      final first = block.start - _codec.preSkip;
      if (first + frames <= _position) {
        _ready.removeFirst();
        continue;
      }
      // A gap would only follow a misplaced seek, which seek() rules out.
      final from = math.max(0, _position - first);
      final take = math.min(wanted - written, frames - from);
      out.setRange(
        written * channels,
        (written + take) * channels,
        block.samples,
        from * channels,
      );
      written += take;
      _position += take;
      if (from + take == frames) _ready.removeFirst();
    }
    return written;
  }

  @override
  void seek(int sourceFrame) {
    if (_disposed) throw StateError('Decoder has been disposed');
    if (sourceFrame < 0) throw RangeError.value(sourceFrame, 'sourceFrame');
    final target = math.min(sourceFrame, totalFrames);
    // Decoders need history: Opus about 80 ms, Vorbis one long block. The
    // fragment of a packet cut by the page boundary is lost as well.
    final preroll = _codec.opus
        ? 12000
        : _codec.flac
        ? 2 * _codec.maxFrames
        : 3 * _codec.maxFrames * 2;
    _restart(_pageBefore(target + _codec.preSkip - preroll));
    _position = target;
    if (target == totalFrames) return;
    if (!_fill() || _ready.first.start - _codec.preSkip > target) {
      _restart(_audioStart);
      _position = target;
    }
  }

  void _restart(int offset) {
    _codec.restart();
    _packets.restart();
    if (offset == _audioStart) _packets._joined = false;
    _queue.clear();
    _unplaced.clear();
    _ready.clear();
    _nextStart = null;
    _ended = false;
    _offset = offset;
  }

  /// The offset of the first page after the last page whose granule is at or
  /// before [granule]: decoding from there reaches [granule] early enough.
  int _pageBefore(int granule) {
    if (granule <= 0) return _audioStart;
    var low = _audioStart, high = _end;
    while (high - low > 2 * _oggMaxPage) {
      final middle = low + (high - low) ~/ 2;
      final found = _pageAfter(middle);
      if (found == null || found.$1 >= high) {
        high = middle;
        continue;
      }
      final (at, page) = found;
      if (page.granule >= 0 && page.granule > granule) {
        high = middle;
      } else {
        low = at;
      }
    }
    var start = _audioStart;
    var at = low;
    while (true) {
      final page = _readPage(_reader, at, end: _end);
      if (page == null) break;
      if (page.serial == _serial && page.granule >= 0) {
        if (page.granule > granule) break;
        start = at + page.length;
      }
      at += page.length;
    }
    return start;
  }

  @override
  void dispose() {
    if (_disposed) return;
    _disposed = true;
    _codec.dispose();
    if (_ownsReader) _reader.file.close();
  }

  /// The serial number of the file's last page, found near its end.
  int? _lastSerial() {
    int? serial;
    var at = math.max(_audioStart, _reader.length - 2 * _oggMaxPage);
    while (at + 27 <= _reader.length) {
      final chunk = Uint8List.fromList(
        _reader.bytes(at, math.min(_reader.length - at, 64 * 1024)),
      );
      var next = -1;
      for (var i = 0; i + 4 <= chunk.length; i++) {
        if (chunk[i] != 0x4f || !_matches(chunk, i, 'OggS')) continue;
        final page = _readPage(_reader, at + i);
        if (page != null) {
          serial = page.serial;
          next = at + i + page.length;
          break;
        }
      }
      if (next < 0) {
        if (chunk.length < 64 * 1024) break;
        at += chunk.length - 3;
      } else {
        at = next;
      }
    }
    return serial;
  }
}

/// A chained Ogg file: logical streams one after the other, each a
/// [_OggDecoder] over its part of the file. They play as one recording;
/// a link whose rate or channels differ from the first ends it.
final class _ChainedOggDecoder implements PcmDecoder {
  _ChainedOggDecoder._(this._reader, this._links, this._starts);

  static _ChainedOggDecoder open(_FileReader reader, DynamicLibrary library) {
    // Where each stream's first page (beginning of stream) is.
    final starts = <int>[];
    var at = 0;
    while (true) {
      final page = _OggDecoder._readPage(reader, at);
      if (page == null) break;
      if (page.firstOfStream) starts.add(at);
      at += page.length;
    }
    if (starts.isEmpty) throw const FormatException('Ogg file holds no stream');
    final links = <_OggDecoder>[];
    final frames = <int>[0];
    try {
      for (var i = 0; i < starts.length; i++) {
        final end = i + 1 < starts.length ? starts[i + 1] : reader.length;
        final link = _OggDecoder.open(
          reader,
          library,
          start: starts[i],
          end: end,
          owner: false,
        );
        if (links.isNotEmpty &&
            (link.sampleRate != links.first.sampleRate ||
                link.channels != links.first.channels)) {
          link.dispose();
          break;
        }
        link.totalFrames = link._findLength();
        links.add(link);
        frames.add(frames.last + link.totalFrames);
      }
    } catch (_) {
      for (final link in links) {
        link.dispose();
      }
      rethrow;
    }
    return _ChainedOggDecoder._(reader, links, frames);
  }

  final _FileReader _reader;
  final List<_OggDecoder> _links;

  /// The first frame of each link, and the total at the end.
  final List<int> _starts;
  int _link = 0;
  bool _disposed = false;

  @override
  int get sampleRate => _links.first.sampleRate;
  @override
  int get channels => _links.first.channels;
  @override
  int get totalFrames => _starts.last;
  @override
  int get positionFrames => _starts[_link] + _links[_link].positionFrames;
  @override
  String get format => _links.first.format;

  @override
  int readFrames(Pointer<Float> destination, int maxFrames) {
    if (_disposed) throw StateError('Decoder has been disposed');
    while (true) {
      final n = _links[_link].readFrames(destination, maxFrames);
      if (n > 0 || _link + 1 >= _links.length) return n;
      _link++;
      _links[_link].seek(0);
    }
  }

  @override
  void seek(int sourceFrame) {
    if (_disposed) throw StateError('Decoder has been disposed');
    if (sourceFrame < 0) throw RangeError.value(sourceFrame, 'sourceFrame');
    final target = math.min(sourceFrame, totalFrames);
    var link = 0;
    while (link + 1 < _links.length && target >= _starts[link + 1]) {
      link++;
    }
    _link = link;
    _links[link].seek(target - _starts[link]);
  }

  @override
  void dispose() {
    if (_disposed) return;
    _disposed = true;
    for (final link in _links) {
      link.dispose();
    }
    _reader.file.close();
  }
}
