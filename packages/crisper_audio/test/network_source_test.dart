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

  test('MP3 is refused over the network with a reason', () async {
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
  });

  test('https is refused: secure streams go through the local relay', () {
    expect(
      () => ByteSource.open('https://example.org/a.m4b'),
      throwsFormatException,
    );
  });
}
