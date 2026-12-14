// SPDX-License-Identifier: MIT
part of 'decoder.dart';

final class _AacInfo extends Struct {
  @Int64()
  external int firstFrame;
  @Int32()
  external int sampleRate;
  @Int32()
  external int channels;
}

/// One block of decoded PCM, valid until the next [_SystemAac.receive].
typedef _AacBlock = ({
  int first,
  int frames,
  int sampleRate,
  int channels,
  Pointer<Float> pcm,
});

/// The AAC decoder of the operating system: packets in, timestamped PCM out.
/// This package contains no AAC decoder of its own.
final class _SystemAac {
  _SystemAac(
    DynamicLibrary library, {
    required this.coreRate,
    required this.channels,
    this.sbr = false,
  }) : _create = library
           .lookupFunction<
             Pointer<Void> Function(Pointer<Uint8>, Int32, Int32, Int32, Int32),
             Pointer<Void> Function(Pointer<Uint8>, int, int, int, int)
           >('ca_aac_create'),
       _destroy = library
           .lookupFunction<
             Void Function(Pointer<Void>),
             void Function(Pointer<Void>)
           >('ca_aac_destroy'),
       _send = library
           .lookupFunction<
             Int32 Function(Pointer<Void>, Pointer<Uint8>, Int32, Int64),
             int Function(Pointer<Void>, Pointer<Uint8>, int, int)
           >('ca_aac_send'),
       _finish = library
           .lookupFunction<
             Int32 Function(Pointer<Void>),
             int Function(Pointer<Void>)
           >('ca_aac_finish'),
       _receive = library
           .lookupFunction<
             Int32 Function(
               Pointer<Void>,
               Pointer<Float>,
               Int32,
               Pointer<_AacInfo>,
               Int32,
             ),
             int Function(
               Pointer<Void>,
               Pointer<Float>,
               int,
               Pointer<_AacInfo>,
               int,
             )
           >('ca_aac_receive'),
       _error = library
           .lookupFunction<Pointer<Utf8> Function(), Pointer<Utf8> Function()>(
             'ca_aac_error',
           ) {
    _packet = calloc<Uint8>(8191);
    _pcm = calloc<Float>(_capacity * 2);
    _info = calloc<_AacInfo>();
    try {
      reset();
    } catch (_) {
      dispose();
      rethrow;
    }
  }

  static const _needInput = 0, _ended = -1;
  static const _capacity = 16384;

  /// How far the packets sent may run ahead of the audio received before the
  /// decoder is waited for. A decoder on its own threads answers late.
  static const _lookahead = 8 * 1024;

  final int coreRate, channels;

  /// Whether to announce HE-AAC, which plays at twice the core rate.
  final bool sbr;
  final Pointer<Void> Function(Pointer<Uint8>, int, int, int, int) _create;
  final void Function(Pointer<Void>) _destroy;
  final int Function(Pointer<Void>, Pointer<Uint8>, int, int) _send;
  final int Function(Pointer<Void>) _finish;
  final int Function(Pointer<Void>, Pointer<Float>, int, Pointer<_AacInfo>, int)
  _receive;
  final Pointer<Utf8> Function() _error;

  Pointer<Void> _context = nullptr;
  Pointer<Uint8> _packet = nullptr;
  Pointer<Float> _pcm = nullptr;
  Pointer<_AacInfo> _info = nullptr;

  /// In core frames: the end of the packets sent, and of the audio received.
  int _sentEnd = 0, _receivedEnd = 0;
  bool _finishing = false, ended = false;

  /// Starts over, without any history.
  void reset() {
    if (_context != nullptr) _destroy(_context);
    _context = nullptr;
    _sentEnd = _receivedEnd = 0;
    _finishing = ended = false;
    final config = _config();
    _packet.asTypedList(config.length).setAll(0, config);
    _context = _create(_packet, config.length, coreRate, channels, sbr ? 1 : 0);
    // A FormatException: the recording is fine, this system cannot play it.
    if (_context == nullptr) throw FormatException(_reason());
  }

  /// The MPEG-4 AudioSpecificConfig for AAC-LC, or HE-AAC around it.
  List<int> _config() {
    final rate = _aacRates.indexOf(coreRate);
    final extended = sbr ? _aacRates.indexOf(coreRate * 2) : 0;
    if (rate < 0 || extended < 0 || channels < 1 || channels > 2) {
      throw const FormatException('Unsupported AAC configuration');
    }
    final bits = sbr
        ? (5 << 27 | rate << 23 | channels << 19 | extended << 15 | 2 << 10)
        : (2 << 27 | rate << 23 | channels << 19);
    return [
      bits >> 24 & 0xff,
      bits >> 16 & 0xff,
      if (sbr) ...[bits >> 8 & 0xff, bits & 0xff],
    ];
  }

  /// The next decoded block, or null when more packets are needed or, with
  /// [ended], nothing is left.
  _AacBlock? receive() {
    final ahead = _sentEnd - _receivedEnd;
    final frames = _receive(
      _context,
      _pcm,
      _capacity,
      _info,
      _finishing
          ? 5000
          : ahead >= _lookahead
          ? 500
          : 0,
    );
    if (frames == _needInput) {
      if (_finishing || ahead >= _lookahead * 4) {
        throw const FormatException('The system AAC decoder does not answer');
      }
      return null;
    }
    if (frames == _ended) {
      ended = true;
      return null;
    }
    if (frames < 0) throw FormatException(_reason());
    final end = _info.ref.firstFrame + frames;
    _receivedEnd = math.max(
      _receivedEnd,
      end * coreRate ~/ _info.ref.sampleRate,
    );
    return (
      first: _info.ref.firstFrame,
      frames: frames,
      sampleRate: _info.ref.sampleRate,
      channels: _info.ref.channels,
      pcm: _pcm,
    );
  }

  /// Sends one access unit of [length] bytes that [fill] writes.
  void send(int length, int coreFrame, void Function(Uint8List) fill) {
    if (length <= 0 || length > 8191) {
      throw const FormatException('Compressed frame exceeds decoder limit');
    }
    fill(_packet.asTypedList(length));
    if (_send(_context, _packet, length, coreFrame) != 0) {
      throw FormatException(_reason());
    }
    if (_sentEnd == 0) _receivedEnd = coreFrame;
    _sentEnd = coreFrame + 1024;
  }

  void finish() {
    if (_finishing) return;
    _finishing = true;
    if (_finish(_context) != 0) throw FormatException(_reason());
  }

  String _reason() {
    final text = _error().toDartString();
    return text.isEmpty ? 'The system AAC decoder failed' : text;
  }

  void dispose() {
    if (_context != nullptr) _destroy(_context);
    if (_packet != nullptr) calloc.free(_packet);
    if (_pcm != nullptr) calloc.free(_pcm);
    if (_info != nullptr) calloc.free(_info);
    _context = nullptr;
    _packet = nullptr;
    _pcm = nullptr;
    _info = nullptr;
  }
}

/// AAC-LC recordings (MP4/M4B or ADTS) on their exact source timeline.
///
/// The decoder's timestamps place every block, so a decoder that buffers
/// packets, or drops a broken one, cannot shift the position.
final class _AacDecoder implements PcmDecoder {
  _AacDecoder(this._reader, this._source, DynamicLibrary library)
    : _aac = _SystemAac(
        library,
        coreRate: _source.sampleRate,
        channels: _source.channels,
      ) {
    _wantedRaw = _source.trimStartFrames;
  }

  final _FileReader _reader;
  final _EncodedSource _source;
  final _SystemAac _aac;
  int _nextPacket = 0;
  int _position = 0;

  /// The next frame to hand out, counted before trimming.
  int _wantedRaw = 0;
  _AacBlock? _block;
  bool _disposed = false;
  Object? _failure;

  @override
  int get sampleRate => _source.sampleRate;
  @override
  int get channels => _source.channels;
  @override
  int get totalFrames => _source.totalFrames;
  @override
  int get positionFrames => _position;
  @override
  String get format => _source.format;

  void _checkOpen() {
    if (_disposed) throw StateError('Decoder has been disposed');
    if (_failure != null) throw StateError('Decoder failed: $_failure');
  }

  @override
  int readFrames(Pointer<Float> destination, int maxFrames) {
    _checkOpen();
    if (maxFrames < 0) throw RangeError.value(maxFrames, 'maxFrames');
    if (maxFrames == 0 || _position >= totalFrames) return 0;
    if (destination == nullptr) throw ArgumentError.notNull('destination');
    final wanted = math.min(
      math.min(maxFrames, _maxReadFrames),
      totalFrames - _position,
    );
    var written = 0;
    try {
      while (written < wanted) {
        final block = _blockAt(_wantedRaw);
        final at = _wantedRaw - block.first;
        final target = destination.asTypedList(wanted * channels);
        final int take;
        if (at < 0) {
          // The decoder dropped a broken packet: silence keeps the timeline.
          take = math.min(wanted - written, -at);
          target.fillRange(written * channels, (written + take) * channels, 0);
        } else {
          take = math.min(wanted - written, block.frames - at);
          target.setRange(
            written * channels,
            (written + take) * channels,
            block.pcm.asTypedList(block.frames * channels),
            at * channels,
          );
        }
        written += take;
        _wantedRaw += take;
      }
      _position += written;
      return written;
    } catch (error) {
      _failure = error;
      rethrow;
    }
  }

  /// The decoded block containing [frame], or the first one after it.
  _AacBlock _blockAt(int frame) {
    while (true) {
      final block = _block;
      if (block != null && frame < block.first + block.frames) return block;
      _block = null;
      final next = _aac.receive();
      if (next != null) {
        if (next.sampleRate != sampleRate || next.channels != channels) {
          throw const FormatException(
            'This recording is HE-AAC, which is not supported here yet',
          );
        }
        _block = next;
      } else if (_aac.ended) {
        throw const FormatException('Audio ends before declared duration');
      } else if (_nextPacket < _source.sampleCount) {
        _sendPacket(_source.packetAt(_nextPacket++));
      } else {
        _aac.finish();
      }
    }
  }

  void _sendPacket(_Packet packet) {
    var skip = 0;
    if (_source.hasAdtsHeaders) {
      skip = (_reader.bytes(packet.offset, 2)[1] & 1) == 1 ? 7 : 9;
    }
    final length = packet.length - skip;
    _aac.send(
      length,
      packet.startFrame,
      (target) => _reader.readInto(packet.offset + skip, target, 0, length),
    );
  }

  @override
  void seek(int sourceFrame) {
    _checkOpen();
    if (sourceFrame < 0) throw RangeError.value(sourceFrame, 'sourceFrame');
    try {
      final wanted = math.min(sourceFrame, totalFrames);
      final raw = wanted + _source.trimStartFrames;
      final packet = math.min(raw ~/ 1024, _source.sampleCount);
      _aac.reset();
      _block = null;
      // Two packets rebuild the overlap before the wanted one.
      _nextPacket = math.max(0, packet - 2);
      _wantedRaw = raw;
      _position = wanted;
    } catch (error) {
      _failure = error;
      rethrow;
    }
  }

  @override
  void dispose() {
    if (_disposed) return;
    _disposed = true;
    _aac.dispose();
    _reader.file.close();
  }
}
