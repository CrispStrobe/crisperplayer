import 'dart:ffi';
import 'dart:io';
import 'dart:isolate';
import 'dart:typed_data';

import 'package:crisper_audio/src/byte_source.dart';
import 'package:crisper_audio/src/decoder.dart';
import 'package:ffi/ffi.dart';
import 'package:flutter_test/flutter_test.dart';

import 'decoder_test.dart' show fixture, waveBytes;

/// A range-capable HTTP server over [bytes], with failure modes.
class FakeServer {
  FakeServer(this.bytes);
  final Uint8List bytes;
  late HttpServer _server;
  int requests = 0, served = 0;
  bool ranges = true, chunked = false;

  /// Requests (1-based) after which the response is cut short.
  Set<int> cutAfter = {};

  /// From this request on, every response is cut short.
  int? cutFrom;

  Future<String> start() async {
    _server = await HttpServer.bind(InternetAddress.loopbackIPv4, 0);
    _server.listen(_handle);
    return 'http://127.0.0.1:${_server.port}/book/track.bin?token=x';
  }

  Future<void> _handle(HttpRequest r) async {
    final n = ++requests;
    final res = r.response;
    var from = 0, to = bytes.length - 1;
    final range = RegExp(
      r'bytes=(\d+)-(\d*)',
    ).firstMatch(r.headers.value('range') ?? '');
    if (ranges && range != null) {
      from = int.parse(range[1]!);
      if (range[2]!.isNotEmpty) {
        to = int.parse(range[2]!).clamp(0, bytes.length - 1);
      }
      res.statusCode = 206;
      res.headers.set('content-range', 'bytes $from-$to/${bytes.length}');
    }
    final body = Uint8List.sublistView(bytes, from, to + 1);
    if (chunked) {
      res.headers.chunkedTransferEncoding = true;
    } else {
      res.contentLength = body.length;
    }
    final cut = cutAfter.contains(n) || (cutFrom != null && n >= cutFrom!);
    if (cut) {
      // Send part of the body, then drop the connection.
      final socket = await res.detachSocket(writeHeaders: true);
      socket.add(Uint8List.sublistView(body, 0, body.length ~/ 3));
      await socket.flush();
      socket.destroy();
      return;
    }
    served += body.length;
    if (chunked) {
      for (var i = 0; i < body.length; i += 5000) {
        res.add(
          Uint8List.sublistView(body, i, (i + 5000).clamp(0, body.length)),
        );
      }
    } else {
      res.add(body);
    }
    await res.close();
  }

  Future<void> stop() => _server.close(force: true);
}

typedef Read = ({List<double> pcm, int total, Map<String, int> stats});

/// Decodes in another isolate (the server lives in this one): optional seek,
/// then up to [frames] frames.
Future<Read> decode(
  String location, {
  int? seekTo,
  int frames = 1 << 30,
  int bufferLimit = HttpRangeSource.defaultBufferLimit,
  int blockSize = 64 * 1024,
  int readAhead = 8,
}) => Isolate.run(() {
  final ByteSource source = location.startsWith('http')
      ? HttpRangeSource(
          Uri.parse(location),
          bufferLimit: bufferLimit,
          blockSize: blockSize,
          readAhead: readAhead,
          retryDelay: const Duration(milliseconds: 10),
        )
      : FileByteSource(File(location).openSync());
  final decoder = PcmDecoder.openSource(source);
  final buffer = calloc<Float>(4096 * 2);
  final pcm = <double>[];
  try {
    if (seekTo != null) decoder.seek(seekTo);
    while (pcm.length < frames * decoder.channels) {
      final n = decoder.readFrames(buffer, 4096);
      if (n == 0) break;
      pcm.addAll(buffer.asTypedList(n * decoder.channels));
    }
    final stats = source is HttpRangeSource
        ? {
            'peak': source.peakHeldBytes,
            'requests': source.requests,
            'received': source.receivedBytes,
            'reconnects': source.reconnects,
            'length': source.length,
          }
        : <String, int>{};
    return (pcm: pcm, total: decoder.totalFrames, stats: stats);
  } finally {
    calloc.free(buffer);
    decoder.dispose();
  }
});

/// Constant-bitrate 44.1 kHz mono MP3 frames of digital silence, padded to
/// the exact average like LAME, or never padded like some old encoders.
Uint8List silentMp3({required int seconds, int kbps = 64, bool padded = true}) {
  const rates = [32, 40, 48, 56, 64, 80, 96, 112, 128];
  final out = BytesBuilder();
  final frames = seconds * 44100 ~/ 1152;
  for (var i = 0; i < frames; i++) {
    int at(int n) => n * 144000 * kbps ~/ 44100;
    final size = padded ? at(i + 1) - at(i) : 144000 * kbps ~/ 44100;
    final pad = size - 144000 * kbps ~/ 44100;
    out.add([
      0xff, 0xfb, (rates.indexOf(kbps) + 1) << 4 | pad << 1, 0xc0, //
      ...Uint8List(size - 4),
    ]);
  }
  return out.takeBytes();
}

/// [opus] made [repeats] times as long: its audio pages again and again,
/// granules and page numbers continued, CRCs renewed.
Uint8List longOpus(Uint8List opus, int repeats) {
  final pages = <Uint8List>[];
  var at = 0;
  while (at + 27 <= opus.length) {
    final count = opus[at + 26];
    var end = at + 27 + count;
    for (var i = 0; i < count; i++) {
      end += opus[at + 27 + i];
    }
    pages.add(Uint8List.fromList(opus.sublist(at, end)));
    at = end;
  }
  final headers = pages.sublist(0, 2), audio = pages.sublist(2);
  final length = ByteData.sublistView(audio.last).getInt64(6, Endian.little);
  final out = BytesBuilder()
    ..add(headers[0])
    ..add(headers[1]);
  var sequence = 2;
  for (var r = 0; r < repeats; r++) {
    for (var i = 0; i < audio.length; i++) {
      final page = Uint8List.fromList(audio[i]);
      final b = ByteData.sublistView(page);
      b.setInt64(6, b.getInt64(6, Endian.little) + r * length, Endian.little);
      b.setUint32(18, sequence++, Endian.little);
      final last = r == repeats - 1 && i == audio.length - 1;
      page[5] = last ? page[5] | 4 : page[5] & ~4;
      b.setUint32(22, 0, Endian.little);
      var crc = 0;
      for (final byte in page) {
        crc ^= byte << 24;
        for (var k = 0; k < 8; k++) {
          crc = (crc & 0x80000000) != 0 ? (crc << 1) ^ 0x04c11db7 : crc << 1;
          crc &= 0xffffffff;
        }
      }
      b.setUint32(22, crc, Endian.little);
      out.add(page);
    }
  }
  return out.takeBytes();
}

void main() {
  late FakeServer server;
  tearDown(() => server.stop());
  // AAC and FLAC need the native library; WAV decodes in Dart.
  final skipNative = Platform.environment['CRISPER_AUDIO_LIBRARY_PATH'] == null
      ? 'Set CRISPER_AUDIO_LIBRARY_PATH to the native library'
      : null;

  for (final name in [
    'stereo_lc.m4b',
    'stereo_pcm16.flac',
    'stereo_pcm24.flac',
    'stereo_cbr.mp3',
    'mono_mpeg2.mp3',
    'mono_mpeg25.mp3',
    'stereo_vorbis.ogg',
    'stereo.opus',
    'stereo_pcm16.oga',
  ]) {
    test(
      '$name over HTTP equals the local file, from the start and after seeks',
      () async {
        final path = fixture(name);
        server = FakeServer(File(path).readAsBytesSync());
        final url = await server.start();
        final local = await decode(path);
        final remote = await decode(url);
        expect(remote.total, local.total);
        expect(remote.pcm, local.pcm);
        for (final at in [0, 1, local.total ~/ 3, local.total - 5000]) {
          final a = await decode(path, seekTo: at, frames: 4096);
          final b = await decode(url, seekTo: at, frames: 4096);
          expect(b.pcm, a.pcm, reason: 'seek to $at');
        }
      },
      skip: skipNative,
    );
  }

  // Ten minutes of 8 kHz mono, generated: a long recording without a codec.
  final long = waveBytes([
    for (var i = 0; i < 8000 * 600; i++) ((i * 7919) % 20000) - 10000,
  ]);

  test('a long recording starts and seeks without downloading it, within the '
      'buffer limit', () async {
    server = FakeServer(long);
    final url = await server.start();
    const limit = 1024 * 1024;
    final start = await decode(
      url,
      frames: 8000,
      bufferLimit: limit,
      blockSize: 32 * 1024,
      readAhead: 4,
    );
    expect(start.pcm.length, greaterThanOrEqualTo(8000));
    expect(start.stats['received']!, lessThan(long.length ~/ 20));
    final late = await decode(
      url,
      seekTo: 8000 * 540,
      frames: 8000,
      bufferLimit: limit,
      blockSize: 32 * 1024,
      readAhead: 4,
    );
    expect(late.stats['received']!, lessThan(long.length ~/ 20));
    // The whole recording through a 1 MiB buffer never holds more.
    final all = await decode(
      url,
      bufferLimit: limit,
      blockSize: 32 * 1024,
      readAhead: 4,
    );
    expect(all.total, 8000 * 600);
    expect(all.stats['peak']!, lessThanOrEqualTo(limit));
    expect(all.stats['received']!, lessThan(long.length * 1.05));
    final local = Directory.systemTemp.createTempSync('net_');
    addTearDown(() => local.deleteSync(recursive: true));
    final file = File('${local.path}/long.wav')..writeAsBytesSync(long);
    final expected = await decode(file.path, seekTo: 8000 * 540, frames: 8000);
    expect(late.pcm.take(8000), expected.pcm.take(8000));
  });

  test('a long Ogg Opus file starts and seeks from a few requests', () async {
    // Ten minutes: the length comes from the last page, a seek from
    // bisecting the file by granule.
    final opus = longOpus(File(fixture('stereo.opus')).readAsBytesSync(), 150);
    server = FakeServer(opus);
    final url = await server.start();
    final start = await decode(
      url,
      frames: 48000,
      blockSize: 32 * 1024,
      readAhead: 4,
    );
    // Each repeat brings its 312-frame pre-skip; only the first is skipped.
    expect(start.total, 150 * 192312 - 312);
    // Measured: 249 KB in 5 requests of 8.4 MB.
    expect(start.stats['received']!, lessThan(opus.length ~/ 10));
    final late = await decode(
      url,
      seekTo: 48000 * 540,
      frames: 48000,
      blockSize: 32 * 1024,
      readAhead: 4,
    );
    expect(late.pcm.length, greaterThanOrEqualTo(48000 * 2));
    // Measured: 872 KB in 18 requests; each bisection step reads ahead.
    expect(late.stats['received']!, lessThan(opus.length ~/ 5));
  }, skip: skipNative);

  test('a dropped connection is resumed; the audio is unchanged', () async {
    final path = fixture('stereo_pcm16.flac');
    server = FakeServer(File(path).readAsBytesSync())..cutAfter = {2, 3, 5};
    final url = await server.start();
    final remote = await decode(url, blockSize: 16 * 1024, readAhead: 2);
    final local = await decode(path);
    expect(remote.pcm, local.pcm);
    expect(remote.stats['reconnects'], greaterThanOrEqualTo(3));
  }, skip: skipNative);

  test(
    'a connection that keeps failing ends with an error, not silence',
    () async {
      server = FakeServer(long)..cutFrom = 2;
      final url = await server.start();
      await expectLater(
        decode(url, seekTo: 8000 * 300, frames: 100),
        throwsA(
          isA<Object>().having(
            (e) => e.toString(),
            'error',
            contains('interrupted'),
          ),
        ),
      );
    },
  );

  test(
    'chunked responses decode; a server without ranges cannot seek',
    () async {
      final path = fixture('stereo_lc.m4b');
      final bytes = File(path).readAsBytesSync();
      server = FakeServer(bytes)..chunked = true;
      var url = await server.start();
      expect((await decode(url)).pcm, (await decode(path)).pcm);
      await server.stop();

      server = FakeServer(long)..ranges = false;
      url = await server.start();
      await expectLater(
        decode(url, seekTo: 8000 * 300, frames: 100),
        throwsA(
          isA<Object>().having(
            (e) => e.toString(),
            'error',
            contains('cannot seek'),
          ),
        ),
      );
    },
    skip: skipNative,
  );

  for (final padded in [true, false]) {
    test('ten minutes of constant-bitrate MP3 start and seek from a few '
        'probes (${padded ? 'padded' : 'unpadded'} frames)', () async {
      final mp3 = silentMp3(seconds: 600, padded: padded);
      server = FakeServer(mp3);
      final url = await server.start();
      final dir = Directory.systemTemp.createTempSync('cbr_');
      addTearDown(() => dir.deleteSync(recursive: true));
      final file = File('${dir.path}/a.mp3')..writeAsBytesSync(mp3);
      final local = await decode(file.path, frames: 1);
      final read = await decode(url, seekTo: 44100 * 540, frames: 44100);
      expect(read.total, local.total);
      expect(read.pcm.length, greaterThanOrEqualTo(44100));
      // A fixed cost, however long the recording is.
      expect(read.stats['received']!, lessThan(1024 * 1024));
    }, skip: skipNative);
  }

  test('an MP3 that is not evenly spaced is refused, never guessed', () async {
    final part = silentMp3(seconds: 60);
    for (final broken in [
      // Joined files with a tag between them.
      [...part, ...List.filled(150, 0), ...part],
      // Another bitrate in the middle.
      [...part, ...silentMp3(seconds: 20, kbps: 128), ...part],
      // Cut off inside the last frame.
      part.sublist(0, part.length - 50),
    ]) {
      server = FakeServer(Uint8List.fromList(broken));
      final url = await server.start();
      await expectLater(
        decode(url),
        throwsA(
          isA<FormatException>().having(
            (e) => e.message,
            'message',
            contains('download the book'),
          ),
        ),
      );
      await server.stop();
    }
  });

  test(
    'variable-bitrate MP3 is refused over the network with a reason',
    () async {
      server = FakeServer(File(fixture('stereo_vbr.mp3')).readAsBytesSync());
      final url = await server.start();
      await expectLater(
        decode(url),
        throwsA(
          isA<Object>().having(
            (e) => e.toString(),
            'error',
            contains('download'),
          ),
        ),
      );
    },
  );

  test('https is refused: secure streams go through the local relay', () {
    expect(
      () => ByteSource.open('https://example.org/a.m4b'),
      throwsFormatException,
    );
  });
}
