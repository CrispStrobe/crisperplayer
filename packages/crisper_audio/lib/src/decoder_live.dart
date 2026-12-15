// SPDX-License-Identifier: MIT
part of 'decoder.dart';

/// A decoder for an endless stream: no duration, no seeking, and reads that
/// may find nothing yet without that meaning the end.
abstract interface class LivePcmDecoder implements PcmDecoder {
  /// True once the station closed the stream and all audio was read.
  bool get ended;

  /// The station's current `StreamTitle`, if it sends one.
  String? get title;
}

/// The frame count reported for a live stream: far beyond any broadcast,
/// small enough that microsecond conversions stay within 64 bits.
const liveTotalFrames = 1 << 40;

/// MP3 or ADTS AAC (with AAC+) frames from a [LiveHttpStream], decoded in order.
///
/// Joining a broadcast lands mid-frame: the first sync is accepted only when
/// another valid header follows it, and MP3 frames still waiting for their
/// bit-reservoir history are skipped. A corrupt frame is skipped too; many in
/// a row, or no audio in the first 256 KiB, end the stream with an error.
final class _LiveDecoder implements LivePcmDecoder {
  _LiveDecoder._(this._stream, this._library)
    : _create = _library.lookupFunction<_CreateNative, _CreateDart>(
        'ca_glint_create',
      ),
      _destroy = _library.lookupFunction<_DestroyNative, _DestroyDart>(
        'ca_glint_destroy',
      ),
      _decode = _library.lookupFunction<_DecodeNative, _DecodeDart>(
        'ca_glint_decode',
      );

  static _LiveDecoder open(
    Uri uri,
    DynamicLibrary library, {
    void Function()? checkCancelled,
    required Duration idleLimit,
  }) {
    final stream = LiveHttpStream(
      uri,
      checkCancelled: checkCancelled,
      idleLimit: idleLimit,
    );
    final decoder = _LiveDecoder._(stream, library);
    try {
      decoder._lock();
      return decoder;
    } catch (_) {
      decoder.dispose();
      rethrow;
    }
  }

  final LiveHttpStream _stream;
  final DynamicLibrary _library;
  final _CreateDart _create;
  final _DestroyDart _destroy;
  final _DecodeDart _decode;
  Pointer<Void> _context = nullptr;
  Pointer<Uint8> _compressed = nullptr;
  Pointer<Float> _pcm = nullptr;
  Pointer<_GlintFrameInfo> _info = nullptr;
  late _FrameHeader _format;

  /// The system's decoder, for AAC stations.
  _SystemAac? _aac;

  /// Ogg Vorbis or Opus stations: the current logical stream. Stations start
  /// a new one, with new headers, at every change of title.
  _OggCodec? _ogg;
  _OggPackets? _oggPackets;
  final _oggQueue = ListQueue<Uint8List>();

  /// Opus frames still to drop at the start of the current logical stream.
  int _oggSkip = 0;
  bool _isOgg = false;

  /// FLAC stations (not in Ogg): frames after the stream's metadata.
  _FlacFrames? _flac;

  /// The decoded audio's rate and channels; AAC+ doubles the core rate and
  /// can turn one coded channel into stereo.
  int _rate = 0, _channels = 0;

  /// Where the current block is: [_pcm], or the system decoder's.
  Pointer<Float> _block = nullptr;
  int _packet = 0, _position = 0, _bufferAt = 0, _bufferFrames = 0;
  int _lostBytes = 0, _badFrames = 0;
  bool _frameReady = true;
  bool _disposed = false;

  /// Finds the first frame, as soon as it and the next header arrived.
  void _lock() {
    var skipped = 0;
    while (true) {
      _stream.poll();
      // Ogg stations send whole pages, beginning with the stream's headers.
      if (_stream.available >= 4 && _matches(_stream.peek(4), 0, 'OggS')) {
        _openOgg();
        return;
      }
      // So do FLAC stations, with the stream's metadata first.
      if (_stream.available >= 4 && _matches(_stream.peek(4), 0, 'fLaC')) {
        _openFlac();
        return;
      }
      var at = 0;
      _FrameHeader? found;
      while (at + 7 <= _stream.available) {
        final data = _stream.peek(_stream.available);
        final h = _frameHeader(Uint8List.sublistView(data, at, at + 7));
        if (h != null) {
          final end = at + h.bytes;
          if (end + 7 > data.length) {
            if (!_stream.closed) break; // Wait for the next header.
          } else {
            final next = _frameHeader(
              Uint8List.sublistView(data, end, end + 7),
            );
            if (next != null &&
                next.codec == h.codec &&
                next.sampleRate == h.sampleRate &&
                next.channels == h.channels) {
              found = h;
              break;
            }
          }
        }
        at++;
      }
      _stream.skip(at);
      skipped += at;
      if (found != null) {
        _format = found;
        found.codec == 1 ? _openMp3() : _openAac();
        return;
      }
      if (_stream.closed || skipped > 256 * 1024) {
        throw const FormatException(
          'The station sends neither MP3, AAC, FLAC nor Ogg Vorbis, Opus or '
          'FLAC audio, which direct playback supports',
        );
      }
      _stream.wait();
    }
  }

  void _openMp3() {
    _compressed = calloc<Uint8>(8191);
    _pcm = calloc<Float>(1152 * 2);
    _info = calloc<_GlintFrameInfo>();
    _context = _create(_format.codec);
    if (_context == nullptr) throw StateError('Cannot allocate Glint decoder');
    _block = _pcm;
    _rate = _format.sampleRate;
    _channels = _format.channels;
  }

  void _openFlac() {
    void need(int bytes) {
      while (true) {
        _stream.poll();
        if (_stream.available >= bytes) return;
        if (_stream.closed) {
          throw const FormatException('The station ended inside its header');
        }
        _stream.wait();
      }
    }

    _stream.skip(4);
    Uint8List? streamInfo;
    for (var last = false; !last;) {
      need(4);
      final header = Uint8List.fromList(_stream.peek(4));
      last = header[0] & 0x80 != 0;
      final type = header[0] & 0x7f;
      var size = header[1] << 16 | header[2] << 8 | header[3];
      if (type == 127) throw const FormatException('Invalid FLAC metadata');
      _stream.skip(4);
      if (type == 0) {
        if (size != 34) throw const FormatException('Invalid FLAC STREAMINFO');
        need(34);
        streamInfo = Uint8List.fromList(_stream.peek(34));
        _stream.skip(34);
        continue;
      }
      // Pictures and comments: passed over as they arrive.
      while (size > 0) {
        need(1);
        final take = math.min(size, _stream.available);
        _stream.skip(take);
        size -= take;
      }
    }
    if (streamInfo == null) {
      throw const FormatException('The FLAC station sent no STREAMINFO');
    }
    final frames = _flac = _FlacFrames(streamInfo, _library);
    _rate = frames.sampleRate;
    _channels = frames.channels;
    while (!_next()) {
      if (_stream.closed) {
        throw const FormatException('The station ended before any audio');
      }
      _stream.wait();
    }
  }

  bool _nextFlac(_FlacFrames frames) {
    while (true) {
      _stream.poll();
      final available = _stream.available;
      if (available == 0) return false;
      final decoded = frames.decode(
        _stream.peek(math.min(available, frames.window)),
      );
      if (decoded != null) {
        _stream.skip(decoded.$2);
        _lostBytes = _badFrames = 0;
        _block = frames.pcm;
        _bufferAt = 0;
        _bufferFrames = decoded.$1;
        return true;
      }
      // Perhaps the frame has not arrived whole yet.
      if (!_stream.closed && available < frames.window) return false;
      _stream.skip(1);
      if (++_lostBytes > frames.window + 64 * 1024) {
        throw const FormatException('The station stream lost its framing');
      }
    }
  }

  void _openOgg() {
    _isOgg = true;
    // Only decoded audio tells the real output format.
    while (!_next()) {
      if (_stream.closed) {
        throw const FormatException('The station ended before any audio');
      }
      _stream.wait();
    }
  }

  void _openAac() {
    _aac = _SystemAac(
      _library,
      coreRate: _format.sampleRate,
      channels: _format.channels,
      // ADTS cannot announce AAC+. At these core rates it is expected, and
      // plain AAC decodes the same way, only resampled to twice the rate.
      sbr: _format.sampleRate <= 24000,
    );
    // Only decoded audio tells the real output format.
    while (!_next()) {
      if (_stream.closed) {
        throw const FormatException('The station ended before any audio');
      }
      _stream.wait();
    }
  }

  @override
  int get sampleRate => _rate;
  @override
  int get channels => _channels;
  @override
  int get totalFrames => liveTotalFrames;
  @override
  int get positionFrames => _position;
  @override
  String get format => _flac != null
      ? 'flac-live'
      : _ogg != null
      ? (_ogg!.opus
            ? 'opus-live'
            : _ogg!.flac
            ? 'ogg-flac-live'
            : 'vorbis-live')
      : _aac == null
      ? 'mp3-live'
      : _rate > _format.sampleRate
      ? 'aac-plus-live'
      : 'aac-adts-live';
  @override
  String? get title => _ogg?.title ?? _stream.title;
  @override
  bool get ended =>
      _stream.closed && !_frameReady && _bufferAt == _bufferFrames;

  @override
  int readFrames(Pointer<Float> destination, int maxFrames) {
    if (_disposed) throw StateError('Decoder has been disposed');
    if (maxFrames <= 0) return 0;
    final wanted = math.min(maxFrames, _maxReadFrames);
    var written = 0;
    while (written < wanted) {
      if (_bufferAt == _bufferFrames && !_next()) break;
      final take = math.min(wanted - written, _bufferFrames - _bufferAt);
      destination
          .asTypedList(wanted * channels)
          .setRange(
            written * channels,
            (written + take) * channels,
            _block.asTypedList(_bufferFrames * channels),
            _bufferAt * channels,
          );
      written += take;
      _bufferAt += take;
    }
    _position += written;
    return written;
  }

  /// Decodes the next block; false when the station has not sent enough.
  bool _next() => _frameReady = _flac != null
      ? _nextFlac(_flac!)
      : _isOgg
      ? _nextOgg()
      : _aac == null
      ? _nextMp3()
      : _nextAac(_aac!);

  bool _nextOgg() {
    while (true) {
      final codec = _ogg;
      if (_oggQueue.isNotEmpty && codec != null && codec.ready) {
        final frames = codec.decode(_oggQueue.removeFirst());
        if (frames < 0) {
          _countBadFrame();
          continue;
        }
        _badFrames = 0;
        final skip = math.min(_oggSkip, frames);
        _oggSkip -= skip;
        if (frames == skip) continue;
        if (skip > 0) {
          final samples = codec.pcm.asTypedList(frames * codec.channels);
          samples.setRange(
            0,
            (frames - skip) * codec.channels,
            samples,
            skip * codec.channels,
          );
        }
        _block = codec.pcm;
        _bufferAt = 0;
        _bufferFrames = frames - skip;
        return true;
      }
      _stream.poll();
      final data = _stream.peek(_stream.available);
      if (data.length < 4) return false;
      if (!_matches(data, 0, 'OggS')) {
        // Lost the page framing: find the next page. A damaged page can be
        // as long as the largest, and FLAC fills them.
        _stream.skip(1);
        if (++_lostBytes > 4 * _oggMaxPage) {
          throw const FormatException('The station stream lost its framing');
        }
        continue;
      }
      if (_OggPage.missing(data, 0) > 0) {
        if (_stream.available >= _oggMaxPage || _stream.closed) {
          _stream.skip(1); // No page is this long: a false "OggS".
          continue;
        }
        return false;
      }
      final page = _OggPage.parse(data, 0);
      if (page == null) {
        _stream.skip(1);
        _countBadFrame();
        continue;
      }
      _stream.skip(page.length);
      _lostBytes = 0;
      if (page.firstOfStream || _oggPackets == null) {
        // A new logical stream: its headers come first.
        _oggQueue.clear();
        _oggPackets = _OggPackets(page.serial).._joined = false;
        final previous = _ogg;
        _ogg = _OggCodec(_library);
        previous?.dispose();
      }
      if (page.serial != _oggPackets!.serial) continue;
      for (final packet in _oggPackets!.add(page)) {
        final codec = _ogg!;
        if (!codec.ready) {
          codec.header(packet);
          if (codec.ready) _startOgg(codec);
        } else {
          _oggQueue.add(packet);
        }
      }
    }
  }

  void _startOgg(_OggCodec codec) {
    if (_rate == 0) {
      _rate = codec.sampleRate;
      _channels = codec.channels;
    } else if (codec.sampleRate != _rate || codec.channels != _channels) {
      throw const NetworkSourceException('The station changed its format');
    }
    _oggSkip = codec.preSkip;
  }

  /// The next frame's header once the frame arrived whole, or null.
  _FrameHeader? _frame() {
    while (true) {
      _stream.poll();
      if (_stream.available < 7) return null;
      final h = _frameHeader(_stream.peek(7));
      if (h != null &&
          h.codec == _format.codec &&
          h.sampleRate == _format.sampleRate &&
          h.channels == _format.channels) {
        return _stream.available < h.bytes ? null : h;
      }
      // Lost sync (a dropped byte, a stray tag): look for the next frame.
      _stream.skip(1);
      if (++_lostBytes > 64 * 1024) {
        throw const FormatException('The station stream lost its framing');
      }
    }
  }

  void _countBadFrame() {
    if (++_badFrames > 100) {
      throw const FormatException('The station stream is corrupt');
    }
  }

  bool _nextMp3() {
    while (true) {
      final h = _frame();
      if (h == null) return false;
      _compressed
          .asTypedList(h.bytes)
          .setRange(0, h.bytes, _stream.peek(h.bytes));
      _stream.skip(h.bytes);
      final frames = _decode(
        _context,
        _compressed,
        h.bytes,
        _pcm,
        _info,
        _packet++,
      );
      if (frames < 0 || (frames != 0 && frames != h.frames)) {
        _countBadFrame();
        continue;
      }
      _lostBytes = _badFrames = 0;
      // MP3 joined mid-broadcast: the first frames lack reservoir history.
      if (frames == 0) continue;
      _bufferAt = 0;
      _bufferFrames = frames;
      return true;
    }
  }

  bool _nextAac(_SystemAac aac) {
    while (!aac.ended) {
      try {
        final block = aac.receive();
        if (block != null) {
          if (_rate == 0) {
            _rate = block.sampleRate;
            _channels = block.channels;
          } else if (block.sampleRate != _rate || block.channels != _channels) {
            throw const NetworkSourceException(
              'The station changed its format',
            );
          }
          _lostBytes = _badFrames = 0;
          _block = block.pcm;
          _bufferAt = 0;
          _bufferFrames = block.frames;
          return true;
        }
        final h = _frame();
        if (h == null) {
          if (!_stream.closed) return false;
          // The station ended: play what the decoder still holds.
          aac.finish();
          continue;
        }
        final length = h.bytes - h.headerBytes;
        if (length > 0) {
          aac.send(
            length,
            _packet * 1024,
            (target) => target.setRange(
              0,
              length,
              _stream.peek(h.bytes),
              h.headerBytes,
            ),
          );
        }
        _packet++;
        _stream.skip(h.bytes);
      } on FormatException {
        // A broken frame: skip it and go on with a fresh decoder.
        _countBadFrame();
        final h = _frame();
        if (h != null) _stream.skip(h.bytes);
        aac.reset();
      }
    }
    return false;
  }

  @override
  void seek(int sourceFrame) {
    if (sourceFrame != _position) {
      throw UnsupportedError('A live stream cannot seek');
    }
  }

  @override
  void dispose() {
    if (_disposed) return;
    _disposed = true;
    if (_context != nullptr) _destroy(_context);
    if (_compressed != nullptr) calloc.free(_compressed);
    if (_pcm != nullptr) calloc.free(_pcm);
    if (_info != nullptr) calloc.free(_info);
    _context = nullptr;
    _compressed = _pcm = nullptr;
    _info = nullptr;
    _aac?.dispose();
    _ogg?.dispose();
    _ogg = null;
    _flac?.dispose();
    _flac = null;
    _stream.close();
  }
}
