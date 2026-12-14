import 'dart:convert';
import 'dart:ffi';
import 'dart:io';
import 'dart:isolate';
import 'dart:typed_data';

import 'package:crisper_audio/src/decoder.dart';
import 'package:crisper_audio/src/live_stream.dart';
import 'package:ffi/ffi.dart';
import 'package:flutter_test/flutter_test.dart';

import 'decoder_test.dart' show fixture;

/// A fake internet radio station broadcasting [audio] from [join] on.
class FakeStation {
  FakeStation(this.audio, {this.join = 0});
  final Uint8List audio;
  final int join;
  late HttpServer _server;

  /// Audio bytes between ICY blocks when the player asks for titles.
  int? metaint;

  /// Titles by ICY block number; other blocks are empty.
  Map<int, String> titles = {};

  /// Raw HTTP/1.0 body with no framing instead of chunked coding.
  bool raw = false;

  /// Stop sending after this many audio bytes, then hold or close.
  int? stopAfter;
  bool holdOpen = false;

  /// Replaces the audio with a web page.
  bool html = false;

  Future<Uri> start() async {
    _server = await HttpServer.bind(InternetAddress.loopbackIPv4, 0);
    _server.listen(_handle);
    return Uri.parse('http://127.0.0.1:${_server.port}/live/stream');
  }

  /// The broadcast as the player receives it, with ICY blocks interleaved.
  Uint8List broadcast(bool icy) {
    final end = stopAfter == null ? audio.length : join + stopAfter!;
    final body = audio.sublist(join, end.clamp(join, audio.length));
    final interval = metaint;
    if (!icy || interval == null) return body;
    final out = BytesBuilder();
    var block = 0;
    for (var i = 0; i < body.length; i += interval) {
      final stop = (i + interval).clamp(0, body.length);
      out.add(body.sublist(i, stop));
      if (stop - i < interval) break;
      final title = titles[block++];
      if (title == null) {
        out.addByte(0);
      } else {
        final text = utf8.encode("StreamTitle='$title';");
        final padded = (text.length + 15) ~/ 16 * 16;
        out.addByte(padded ~/ 16);
        out.add([...text, ...List.filled(padded - text.length, 0)]);
      }
    }
    return out.takeBytes();
  }

  Future<void> _handle(HttpRequest request) async {
    final icy = request.headers.value('icy-metadata') == '1';
    final body = html
        ? Uint8List.fromList(utf8.encode('<html>${'x' * 300000}</html>'))
        : broadcast(icy);
    if (raw) {
      final socket = await request.response.detachSocket(writeHeaders: false);
      socket.add(
        latin1.encode(
          'HTTP/1.0 200 OK\r\ncontent-type: audio/mpeg\r\n'
          '${icy && metaint != null ? 'icy-metaint: $metaint\r\n' : ''}\r\n',
        ),
      );
      await _send(body, socket.add);
      await socket.flush();
      if (holdOpen) return;
      await socket.close();
      return;
    }
    final response = request.response;
    response.headers.contentType = ContentType('audio', 'mpeg');
    if (icy && metaint != null) response.headers.set('icy-metaint', metaint!);
    await _send(body, response.add);
    if (holdOpen) {
      await response.flush();
      return;
    }
    await response.close();
  }

  Future<void> _send(Uint8List body, void Function(List<int>) add) async {
    // Paced in uneven pieces, so frames and ICY blocks straddle reads.
    for (var i = 0, n = 0; i < body.length; n++) {
      final size = 1000 + (n * 3517) % 9000;
      add(body.sublist(i, (i + size).clamp(0, body.length)));
      i += size;
      if (n % 8 == 0) await Future<void>.delayed(Duration.zero);
    }
  }

  Future<void> stop() => _server.close(force: true);
}

typedef LiveRead = ({
  List<double> pcm,
  List<String?> titles,
  List<int> titleAt,
  bool ended,
  int sampleRate,
  int channels,
  String format,
});

/// Reads the station in another isolate until it ends or [frames] arrive.
Future<LiveRead> listen(Uri uri, {int frames = 1 << 30}) => Isolate.run(() {
  final decoder = PcmDecoder.openLive(
    uri,
    idleLimit: const Duration(milliseconds: 400),
  );
  final buffer = calloc<Float>(4096 * 2);
  final pcm = <double>[];
  final titleAt = <int>[];
  final titles = <String?>[];
  final idle = Stopwatch()..start();
  try {
    while (pcm.length < frames * decoder.channels && !decoder.ended) {
      final n = decoder.readFrames(buffer, 4096);
      if (titles.isEmpty || titles.last != decoder.title) {
        titles.add(decoder.title);
        titleAt.add(pcm.length);
      }
      if (n == 0) {
        if (idle.elapsed > const Duration(seconds: 10)) break;
        sleep(const Duration(milliseconds: 1));
        continue;
      }
      idle.reset();
      pcm.addAll(buffer.asTypedList(n * decoder.channels));
    }
    return (
      pcm: pcm,
      titles: titles,
      titleAt: titleAt,
      ended: decoder.ended,
      sampleRate: decoder.sampleRate,
      channels: decoder.channels,
      format: decoder.format,
    );
  } finally {
    calloc.free(buffer);
    decoder.dispose();
  }
});

/// The local file's decoded PCM.
Future<List<double>> local(String path) => Isolate.run(() {
  final decoder = PcmDecoder.open(path);
  final buffer = calloc<Float>(4096 * 2);
  final pcm = <double>[];
  try {
    while (true) {
      final n = decoder.readFrames(buffer, 4096);
      if (n == 0) return pcm;
      pcm.addAll(buffer.asTypedList(n * decoder.channels));
    }
  } finally {
    calloc.free(buffer);
    decoder.dispose();
  }
});

// Top-level, so the closures sent to the other isolate capture only [uri]
// and never the server of the running test.
Future<void> openOnly(Uri uri) =>
    Isolate.run(() => PcmDecoder.openLive(uri).dispose());

/// Cancels a connection to a silent station after 100 ms; the time it took.
Future<(String, int)> cancelled(Uri uri) => Isolate.run(() {
  final clock = Stopwatch()..start();
  try {
    PcmDecoder.openLive(
      uri,
      checkCancelled: () {
        if (clock.elapsedMilliseconds > 100) throw StateError('cancelled');
      },
    ).dispose();
    return ('opened', 0);
  } on StateError catch (e) {
    return (e.message, clock.elapsedMilliseconds);
  }
});

/// Reads for 300 ms, then once more: that read's frames and duration.
Future<(int, int, int, bool)> readQuiet(Uri uri) => Isolate.run(() {
  final decoder = PcmDecoder.openLive(uri);
  final buffer = calloc<Float>(4096 * 2);
  try {
    var frames = 0;
    final clock = Stopwatch()..start();
    while (clock.elapsedMilliseconds < 300) {
      frames += decoder.readFrames(buffer, 4096);
    }
    final call = Stopwatch()..start();
    final last = decoder.readFrames(buffer, 4096);
    return (frames, last, call.elapsedMilliseconds, decoder.ended);
  } finally {
    calloc.free(buffer);
    decoder.dispose();
  }
});

Future<int> peakUnread(Uri uri, int limit) => Isolate.run(() {
  final stream = LiveHttpStream(uri, bufferLimit: limit);
  try {
    var peak = 0;
    final clock = Stopwatch()..start();
    while (clock.elapsedMilliseconds < 500 && !stream.closed) {
      stream.poll();
      if (stream.available > peak) peak = stream.available;
    }
    return peak;
  } finally {
    stream.close();
  }
});

Future<String> seekError(Uri uri) => Isolate.run(() {
  final decoder = PcmDecoder.openLive(uri);
  try {
    decoder.seek(44100);
    return 'none';
  } on UnsupportedError catch (e) {
    return '${e.message}';
  } finally {
    decoder.dispose();
  }
});

/// Where [window] occurs in [pcm], or -1. AAC noise is seeded by the packet
/// number, which a listener joining late cannot know: equal within rounding.
int find(List<double> pcm, List<double> window) {
  outer:
  for (var i = 0; i + window.length <= pcm.length; i++) {
    for (var j = 0; j < window.length; j++) {
      if ((pcm[i + j] - window[j]).abs() > 1e-6) continue outer;
    }
    return i;
  }
  return -1;
}

/// The ADTS stream [aac] with an SBR fill element in front of each frame's
/// audio, as an AAC+ station sends it (the payload itself is arbitrary).
Uint8List withSbr(Uint8List aac) {
  final out = BytesBuilder();
  for (var at = 0; at + 7 <= aac.length;) {
    final size =
        ((aac[at + 3] & 3) << 11) | (aac[at + 4] << 3) | (aac[at + 5] >> 5);
    final bits = StringBuffer('110'); // ID_FIL
    const payload = [0xd5, 0x12, 0x34, 0xff, 0x00]; // EXT_SBR_DATA = 13
    bits.write(payload.length.toRadixString(2).padLeft(4, '0'));
    for (final b in [...payload, ...aac.sublist(at + 7, at + size)]) {
      bits.write(b.toRadixString(2).padLeft(8, '0'));
    }
    final text = '$bits'.padRight((bits.length + 7) ~/ 8 * 8, '0');
    final body = [
      for (var i = 0; i < text.length; i += 8)
        int.parse(text.substring(i, i + 8), radix: 2),
    ];
    final total = 7 + body.length;
    final header = aac.sublist(at, at + 7);
    header[3] = (header[3] & 0xfc) | (total >> 11);
    header[4] = (total >> 3) & 0xff;
    header[5] = ((total & 7) << 5) | (header[5] & 0x1f);
    out
      ..add(header)
      ..add(body);
    at += size;
  }
  return out.takeBytes();
}

void main() {
  late FakeStation station;
  tearDown(() => station.stop());
  final skipNative = Platform.environment['CRISPER_AUDIO_LIBRARY_PATH'] == null
      ? 'Set CRISPER_AUDIO_LIBRARY_PATH to the native library'
      : null;

  for (final (name, format, raw) in [
    ('stereo_vbr.mp3', 'mp3-live', false),
    ('stereo_vbr.mp3', 'mp3-live', true),
    ('stereo_lc.aac', 'aac-adts-live', false),
    ('stereo_lc.aac', 'aac-adts-live', true),
  ]) {
    test('$name joined mid-frame plays the same audio as the file, '
        '${raw ? 'raw HTTP/1.0' : 'chunked'}, titles removed', () async {
      final path = fixture(name);
      final bytes = File(path).readAsBytesSync();
      station = FakeStation(bytes, join: bytes.length ~/ 5 + 3)
        ..raw = raw
        ..metaint = 4000
        ..titles = {0: 'Band – Erster Titel', 3: 'Café Ünïcode – Zwei'};
      final read = await listen(await station.start());
      expect(read.format, format);
      expect(read.ended, isTrue);
      expect(read.titles.whereType<String>(), [
        'Band – Erster Titel',
        'Café Ünïcode – Zwei',
      ]);
      // The second title comes with its audio, not when its bytes arrive.
      expect(read.titleAt.last, greaterThan(read.pcm.length ~/ 10));
      final file = await local(path);
      // Most of the broadcast after the join point is heard...
      expect(read.pcm.length, greaterThan(file.length * 0.7));
      // ...and it is the file's audio exactly: a window from late in the
      // file appears in the stream sample for sample, ICY bytes and all.
      final window = file.sublist(
        file.length - 20000,
        file.length - 20000 + 4096,
      );
      expect(find(read.pcm, window), isNot(-1));
    }, skip: skipNative);
  }

  test(
    'the same broadcast with and without titles decodes identically',
    () async {
      final bytes = File(fixture('stereo_vbr.mp3')).readAsBytesSync();
      station = FakeStation(bytes, join: 777);
      final plain = await listen(await station.start());
      await station.stop();
      station = FakeStation(bytes, join: 777)
        ..metaint = 1000
        ..titles = {for (var i = 0; i < 60; i += 7) i: 'Song $i'};
      final titled = await listen(await station.start());
      expect(titled.pcm, plain.pcm);
      expect(titled.titles.whereType<String>().first, 'Song 0');
      expect(titled.titles.whereType<String>().last, 'Song 56');
    },
    skip: skipNative,
  );

  test('an AAC+ station plays its AAC core exactly', () async {
    final plain = File(fixture('stereo_lc.aac')).readAsBytesSync();
    station = FakeStation(plain);
    final lc = await listen(await station.start());
    await station.stop();
    station = FakeStation(withSbr(plain));
    final plus = await listen(await station.start());
    expect(lc.format, 'aac-adts-live');
    expect(plus.format, 'aac-plus-core-live');
    expect(plus.pcm, lc.pcm);
  }, skip: skipNative);

  test('a quiet station returns nothing without blocking or ending', () async {
    final bytes = File(fixture('stereo_lc.aac')).readAsBytesSync();
    station = FakeStation(bytes)
      ..stopAfter = 20000
      ..holdOpen = true;
    final uri = await station.start();
    final result = await readQuiet(uri);
    expect(result.$1, greaterThan(0));
    expect(result.$2, 0);
    expect(result.$3, lessThan(50));
    expect(result.$4, isFalse);
  }, skip: skipNative);

  test('connecting to a silent station can be cancelled', () async {
    station = FakeStation(Uint8List(0))..holdOpen = true;
    final (message, ms) = await cancelled(await station.start());
    expect(message, 'cancelled');
    expect(ms, lessThan(1000));
  }, skip: skipNative);

  test('a page instead of audio is refused with a clear message', () async {
    station = FakeStation(Uint8List(0))..html = true;
    final uri = await station.start();
    await expectLater(
      openOnly(uri),
      throwsA(
        isA<FormatException>().having(
          (e) => e.message,
          'message',
          contains('neither MP3 nor AAC'),
        ),
      ),
    );
  }, skip: skipNative);

  test('an unread stream holds at most its buffer limit', () async {
    final bytes = File(fixture('stereo_vbr.mp3')).readAsBytesSync();
    station = FakeStation(Uint8List.fromList([...bytes, ...bytes, ...bytes]));
    final uri = await station.start();
    final held = await peakUnread(uri, 50000);
    expect(held, greaterThanOrEqualTo(50000));
    expect(held, lessThan(50000 + 64 * 1024));
  }, skip: skipNative);

  test('https and seeking are refused', () async {
    expect(
      () => PcmDecoder.openLive(Uri.parse('https://radio.example/stream')),
      throwsFormatException,
    );
    final bytes = File(fixture('stereo_lc.aac')).readAsBytesSync();
    station = FakeStation(bytes);
    final uri = await station.start();
    final error = await seekError(uri);
    expect(error, contains('cannot seek'));
  }, skip: skipNative);
}
