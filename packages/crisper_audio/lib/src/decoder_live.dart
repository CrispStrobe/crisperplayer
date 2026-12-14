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

/// MP3 or ADTS AAC-LC frames from a [LiveHttpStream], decoded in order.
///
/// Joining a broadcast lands mid-frame: the first sync is accepted only when
/// another valid header follows it, and MP3 frames still waiting for their
/// bit-reservoir history are skipped. A corrupt frame is skipped too; many in
/// a row, or no audio in the first 256 KiB, end the stream with an error.
final class _LiveDecoder implements LivePcmDecoder {
  _LiveDecoder._(this._stream, DynamicLibrary library)
    : _create = library.lookupFunction<_CreateNative, _CreateDart>(
        'ca_glint_create',
      ),
      _destroy = library.lookupFunction<_DestroyNative, _DestroyDart>(
        'ca_glint_destroy',
      ),
      _decode = library.lookupFunction<_DecodeNative, _DecodeDart>(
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
  final _CreateDart _create;
  final _DestroyDart _destroy;
  final _DecodeDart _decode;
  Pointer<Void> _context = nullptr;
  Pointer<Uint8> _compressed = nullptr;
  Pointer<Float> _pcm = nullptr;
  Pointer<_GlintFrameInfo> _info = nullptr;
  late _FrameHeader _format;
  int _packet = 0, _position = 0, _bufferAt = 0, _bufferFrames = 0;
  int _lostBytes = 0, _badFrames = 0;
  bool _frameReady = true;
  bool _disposed = false;

  /// Finds the first frame, as soon as it and the next header arrived.
  void _lock() {
    var skipped = 0;
    while (true) {
      _stream.poll();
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
        _compressed = calloc<Uint8>(8191);
        _pcm = calloc<Float>(1152 * 2);
        _info = calloc<_GlintFrameInfo>();
        _context = _create(found.codec);
        if (_context == nullptr) {
          throw StateError('Cannot allocate Glint decoder');
        }
        return;
      }
      if (_stream.closed || skipped > 256 * 1024) {
        throw const FormatException(
          'The station sends neither MP3 nor AAC-LC (ADTS) audio, which '
          'direct playback supports',
        );
      }
      _stream.wait();
    }
  }

  @override
  int get sampleRate => _format.sampleRate;
  @override
  int get channels => _format.channels;
  @override
  int get totalFrames => liveTotalFrames;
  @override
  int get positionFrames => _position;
  @override
  String get format => _format.codec == 1
      ? 'mp3-live'
      : _coreOnly
      ? 'aac-plus-core-live'
      : 'aac-adts-live';
  @override
  String? get title => _stream.title;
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
            _pcm.asTypedList(_bufferFrames * channels),
            _bufferAt * channels,
          );
      written += take;
      _bufferAt += take;
    }
    _position += written;
    return written;
  }

  // Bridge values: its error for SBR data, and its codec that skips it.
  static const _sbrRefused = -4, _aacCoreOnly = 3;
  bool _coreOnly = false;

  int _decodeFrame(int bytes) =>
      _decode(_context, _compressed, bytes, _pcm, _info, _packet);

  /// Decodes the next frame; false when none is complete yet.
  bool _next() {
    while (true) {
      _stream.poll();
      if (_stream.available < 7) return _frameReady = false;
      final h = _frameHeader(_stream.peek(7));
      if (h == null ||
          h.codec != _format.codec ||
          h.sampleRate != _format.sampleRate ||
          h.channels != _format.channels) {
        // Lost sync (a dropped byte, a stray tag): look for the next frame.
        _stream.skip(1);
        if (++_lostBytes > 64 * 1024) {
          throw const FormatException('The station stream lost its framing');
        }
        continue;
      }
      if (_stream.available < h.bytes) return _frameReady = false;
      final input = _compressed.asTypedList(h.bytes);
      input.setRange(0, h.bytes, _stream.peek(h.bytes));
      _stream.skip(h.bytes);
      var frames = _decodeFrame(h.bytes);
      if (frames == _sbrRefused && !_coreOnly) {
        // AAC+ (HE-AAC): play its AAC-LC core, without the upper treble.
        _destroy(_context);
        _context = _create(_aacCoreOnly);
        if (_context == nullptr) {
          throw StateError('Cannot allocate Glint decoder');
        }
        _coreOnly = true;
        frames = _decodeFrame(h.bytes);
      }
      _packet++;
      if (frames < 0 || (frames != 0 && frames != h.frames)) {
        _badFrames++;
        if (_badFrames > 100) {
          throw const FormatException('The station stream is corrupt');
        }
        continue;
      }
      _lostBytes = _badFrames = 0;
      // MP3 joined mid-broadcast: the first frames lack reservoir history.
      if (frames == 0) continue;
      _bufferAt = 0;
      _bufferFrames = frames;
      return _frameReady = true;
    }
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
    _stream.close();
  }
}
