import 'dart:async';
import 'dart:io';
import 'dart:typed_data';

/// A radio station on this device, broadcasting silence at its real pace after
/// a head start of [burst].
class FakeStation {
  FakeStation._(this._server, this._frame, this._type, this.burst) {
    _server.listen((r) => _broadcast(r).catchError((Object _) {}));
  }

  static Future<FakeStation> mp3({Duration burst = _burst}) =>
      _open(mp3Frame, 'audio/mpeg', burst);
  static Future<FakeStation> aac({Duration burst = _burst}) =>
      _open(aacFrame, 'audio/aac', burst);

  /// Sends something that is neither MP3 nor AAC.
  static Future<FakeStation> other() =>
      _open(Uint8List(1000)..setAll(0, 'OggS'.codeUnits), 'audio/ogg', _burst);

  /// Ogg Opus, mono: every 20 ms packet is Opus's three-byte silence.
  static Future<FakeStation> opus({Duration burst = _burst}) =>
      _open(Uint8List.fromList([0xf8, 0xff, 0xfe]), _opusType, burst);
  static const _opusType = 'audio/ogg; codecs=opus';
  bool get isOgg => _type == _opusType;

  /// FLAC (not in Ogg), mono silence: 4096-sample frames of one constant
  /// subframe each.
  static Future<FakeStation> flac({Duration burst = _burst}) =>
      _open(Uint8List(0), 'audio/flac', burst);
  bool get isFlac => _type == 'audio/flac';

  /// AAC in HLS segments of two seconds.
  static Future<FakeStation> hls() =>
      _open(aacFrame, 'application/vnd.apple.mpegurl', _burst);
  bool get isHls => _type.endsWith('mpegurl');

  static const _burst = Duration(seconds: 12);
  static Future<FakeStation> _open(
    Uint8List frame,
    String type,
    Duration burst,
  ) async => FakeStation._(
    await HttpServer.bind(InternetAddress.loopbackIPv4, 0),
    frame,
    type,
    burst,
  );

  /// 1,152 silent samples: MPEG-1 Layer III, 128 kbit/s, 44.1 kHz, stereo.
  static final mp3Frame = Uint8List(417)..setAll(0, [0xff, 0xfb, 0x90, 0]);

  /// 1,024 silent samples: AAC-LC in ADTS, 44.1 kHz, stereo.
  static final aacFrame = Uint8List.fromList([
    0xff, 0xf1, 0x50, 0x80, 0x02, 0x1f, 0xfc, //
    0x21, 0x00, 0x49, 0x90, 0x02, 0x19, 0x00, 0x23, 0x80,
  ]);

  final HttpServer _server;
  final Uint8List _frame;
  final String _type;
  final Duration burst;
  int listeners = 0;
  final _onAir = Stopwatch()..start();

  Uri get url =>
      Uri.parse('http://127.0.0.1:${_server.port}/live${isHls ? '.m3u8' : ''}');

  Future<void> _segments(HttpRequest request) {
    final response = request.response;
    if (request.uri.path == url.path) {
      final newest = (_onAir.elapsed + burst).inSeconds ~/ 2 - 1;
      response.headers.set('content-type', _type);
      response.write(
        '#EXTM3U\n#EXT-X-VERSION:3\n#EXT-X-TARGETDURATION:2\n'
        '#EXT-X-MEDIA-SEQUENCE:${newest - 5}\n'
        '${[for (var i = newest - 5; i <= newest; i++) '#EXTINF:2.0,\n$i.aac\n'].join()}',
      );
    } else {
      response.headers.set('content-type', 'audio/aac');
      for (var i = 0; i < 86; i++) {
        response.add(_frame);
      }
    }
    return response.close();
  }

  Future<void> _broadcast(HttpRequest request) async {
    if (isHls) return _segments(request);
    listeners++;
    // ignore: close_sinks, it broadcasts until the listener leaves.
    final response = request.response
      ..bufferOutput = false
      ..headers.set('content-type', _type);
    final age = Stopwatch()..start();
    final rate = isOgg ? 48000 : 44100;
    final samples = isFlac
        ? 4096
        : isOgg
        ? 960
        : _frame.length == 417
        ? 1152
        : 1024;
    var sent = 0;
    final ogg = isOgg ? _OggWriter() : null;
    if (ogg != null) {
      final head = ByteData(19)
        ..setUint8(8, 1) // version
        ..setUint8(9, 1) // mono
        ..setUint32(12, 48000, Endian.little);
      final headBytes = head.buffer.asUint8List()
        ..setAll(0, 'OpusHead'.codeUnits);
      response.add(ogg.page([headBytes], granule: 0, first: true));
      response.add(
        ogg.page([
          Uint8List.fromList([...'OpusTags'.codeUnits, 0, 0, 0, 0, 0, 0, 0, 0]),
        ], granule: 0),
      );
    }
    if (isFlac) response.add(_flacHead());
    try {
      while (true) {
        final due =
            (age.elapsed + burst).inMicroseconds * rate ~/ 1000000 ~/ samples;
        final part = BytesBuilder(copy: false);
        if (ogg != null) {
          while (sent < due) {
            // Pages of at most a second, as encoders write them.
            final count = (due - sent).clamp(0, 50);
            sent += count;
            part.add(
              ogg.page(List.filled(count, _frame), granule: sent * samples),
            );
          }
        }
        for (; sent < due; sent++) {
          part.add(isFlac ? _flacFrame(sent) : _frame);
        }
        response.add(part.takeBytes());
        await response.flush();
        await Future<void>.delayed(const Duration(milliseconds: 100));
      }
    } finally {
      listeners--;
    }
  }

  Future<void> close() => _server.close(force: true);

  /// `fLaC` and STREAMINFO: 44.1 kHz mono 16-bit, 4096-sample blocks.
  static Uint8List _flacHead() {
    const rate = 44100;
    final info = Uint8List(34);
    info[0] = info[2] = 0x10; // min and max block size 4096
    info[10] = rate >> 12;
    info[11] = rate >> 4 & 0xff;
    info[12] = (rate & 15) << 4 | 0 << 1 | 15 >> 4; // mono, 16 bits
    info[13] = (15 & 15) << 4;
    return Uint8List.fromList([...'fLaC'.codeUnits, 0x80, 0, 0, 34, ...info]);
  }

  /// Frame [number]: header, one constant subframe of 0, CRC-16.
  static Uint8List _flacFrame(int number) {
    final coded = <int>[];
    if (number < 0x80) {
      coded.add(number);
    } else if (number < 0x800) {
      coded.addAll([0xc0 | number >> 6, 0x80 | number & 0x3f]);
    } else {
      coded.addAll([
        0xe0 | number >> 12,
        0x80 | number >> 6 & 0x3f,
        0x80 | number & 0x3f,
      ]);
    }
    // Fixed blocking; 4096 samples (code 12), 44.1 kHz (code 9); mono;
    // 16 bits (code 4).
    final header = [0xff, 0xf8, 12 << 4 | 9, 0 << 4 | 4 << 1, ...coded];
    var crc8 = 0;
    for (final byte in header) {
      crc8 ^= byte;
      for (var b = 0; b < 8; b++) {
        crc8 = (crc8 & 0x80) != 0
            ? ((crc8 << 1) ^ 7) & 0xff
            : (crc8 << 1) & 0xff;
      }
    }
    final frame = [...header, crc8, 0x00, 0, 0];
    var crc16 = 0;
    for (final byte in frame) {
      crc16 ^= byte << 8;
      for (var b = 0; b < 8; b++) {
        crc16 = (crc16 & 0x8000) != 0
            ? ((crc16 << 1) ^ 0x8005) & 0xffff
            : (crc16 << 1) & 0xffff;
      }
    }
    return Uint8List.fromList([...frame, crc16 >> 8, crc16 & 0xff]);
  }
}

/// Ogg pages (RFC 3533) for one logical stream.
final class _OggWriter {
  int _sequence = 0;
  static final _table = () {
    final table = List<int>.filled(256, 0);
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

  /// Whole [packets], each shorter than 255 bytes.
  Uint8List page(
    List<Uint8List> packets, {
    required int granule,
    bool first = false,
  }) {
    final body = [for (final p in packets) ...p];
    final page = Uint8List(27 + packets.length + body.length);
    final b = ByteData.sublistView(page);
    page.setAll(0, 'OggS'.codeUnits);
    page[5] = first ? 2 : 0;
    b.setInt64(6, granule, Endian.little);
    b.setUint32(14, 0x0c11, Endian.little);
    b.setUint32(18, _sequence++, Endian.little);
    page[26] = packets.length;
    for (var i = 0; i < packets.length; i++) {
      page[27 + i] = packets[i].length;
    }
    page.setAll(27 + packets.length, body);
    var crc = 0;
    for (final byte in page) {
      crc = ((crc << 8) & 0xffffffff) ^ _table[((crc >> 24) ^ byte) & 0xff];
    }
    b.setUint32(22, crc, Endian.little);
    return page;
  }
}
