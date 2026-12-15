import 'dart:convert';
import 'dart:ffi';
import 'dart:io';
import 'dart:isolate';
import 'dart:math' as math;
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

/// Where the stereo [window] occurs in [pcm], or -1: within 1% of its energy,
/// because system AAC decoders synthesize noise bands anew every time.
int find(List<double> pcm, List<double> window) {
  final limit = 0.01 * window.fold(0.0, (sum, v) => sum + v * v);
  outer:
  for (var i = 0; i + window.length <= pcm.length; i += 2) {
    var error = 0.0;
    for (var j = 0; j < window.length; j++) {
      final d = pcm[i + j] - window[j];
      error += d * d;
      if (error > limit) continue outer;
    }
    return i;
  }
  return -1;
}

/// The power of [frequency] in one channel of 44.1 kHz stereo [pcm].
double tone(List<double> pcm, int channel, double frequency) {
  var re = 0.0, im = 0.0;
  for (var i = 0; i * 2 + 1 < pcm.length; i++) {
    final phase = 2 * math.pi * frequency * i / 44100;
    re += pcm[i * 2 + channel] * math.cos(phase);
    im += pcm[i * 2 + channel] * math.sin(phase);
  }
  return re * re + im * im;
}

/// The Ogg CRC (RFC 3533): polynomial 0x04c11db7, not reflected.
int oggCrc(List<int> page) {
  var crc = 0;
  for (final byte in page) {
    crc ^= byte << 24;
    for (var k = 0; k < 8; k++) {
      crc = (crc & 0x80000000) != 0 ? (crc << 1) ^ 0x04c11db7 : crc << 1;
      crc &= 0xffffffff;
    }
  }
  return crc;
}

/// One link of a chained Ogg Opus station: [opus] with serial number
/// [serial] and a comment header naming [artist] and [title].
Uint8List opusLink(Uint8List opus, int serial, String artist, String title) {
  final out = BytesBuilder();
  var at = 0, index = 0;
  while (at < opus.length) {
    final count = opus[at + 26];
    var body = 0;
    for (var i = 0; i < count; i++) {
      body += opus[at + 27 + i];
    }
    var page = Uint8List.fromList(opus.sublist(at, at + 27 + count + body));
    at += page.length;
    if (index++ == 1) {
      // The second page holds only OpusTags: write new ones.
      final tags = BytesBuilder()..add('OpusTags'.codeUnits);
      void text(String value) {
        final bytes = utf8.encode(value);
        tags.add(
          (ByteData(
            4,
          )..setUint32(0, bytes.length, Endian.little)).buffer.asUint8List(),
        );
        tags.add(bytes);
      }

      text('test');
      tags.add(
        (ByteData(4)..setUint32(0, 2, Endian.little)).buffer.asUint8List(),
      );
      text('ARTIST=$artist');
      text('TITLE=$title');
      final packet = tags.takeBytes();
      final lacing = <int>[];
      for (var left = packet.length; ; left -= 255) {
        lacing.add(left >= 255 ? 255 : left);
        if (left < 255) break;
      }
      page = Uint8List.fromList([
        ...page.sublist(0, 26),
        lacing.length,
        ...lacing,
        ...packet,
      ]);
    }
    final b = ByteData.sublistView(page)..setUint32(14, serial, Endian.little);
    b.setUint32(22, 0, Endian.little);
    b.setUint32(22, oggCrc(page), Endian.little);
    out.add(page);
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

  for (final (name, format, raw) in [
    ('stereo_vorbis.ogg', 'vorbis-live', false),
    ('stereo.opus', 'opus-live', true),
    ('stereo_pcm16.flac', 'flac-live', true),
    ('stereo_pcm16.oga', 'ogg-flac-live', false),
  ]) {
    test('$format from the start plays the same audio as the file, '
        '${raw ? 'raw HTTP/1.0' : 'chunked'}', () async {
      final path = fixture(name);
      station = FakeStation(File(path).readAsBytesSync())
        ..raw = raw
        ..metaint = 3000
        ..titles = {0: 'ICY titles are removed'};
      final read = await listen(await station.start());
      expect(read.format, format);
      expect(read.ended, isTrue);
      final file = await local(path);
      // From the start, as stations send Ogg: all of it, sample for sample.
      expect(read.pcm.length, greaterThanOrEqualTo(file.length));
      for (var i = 0; i < file.length; i += 97) {
        expect(read.pcm[i], closeTo(file[i], 1e-6), reason: 'sample $i');
      }
    }, skip: skipNative);
  }

  test('an Ogg FLAC station plays on past a damaged page', () async {
    // FLAC fills Ogg pages, so finding the next one can take a long search.
    final bytes = File(fixture('stereo_pcm16.oga')).readAsBytesSync();
    // Two damaged pages in a row: about 120 KiB to search past.
    const third = 79 + 76 + 60921;
    bytes[third + 1000] ^= 0x55;
    bytes[third + 61159 + 1000] ^= 0x55;
    station = FakeStation(bytes);
    final read = await listen(await station.start());
    expect(read.format, 'ogg-flac-live');
    expect(read.ended, isTrue);
    // Those two pages, about 1.4 s, are lost of the four seconds.
    expect(read.pcm.length / 2 / 44100, greaterThan(2.3));
  }, skip: skipNative);

  test('a FLAC station that states no total length plays', () async {
    // Live FLAC streams leave STREAMINFO's total at 0: unknown.
    final bytes = File(fixture('stereo_pcm16.flac')).readAsBytesSync();
    bytes[8 + 13] &= 0xf0;
    bytes.fillRange(8 + 14, 8 + 18, 0);
    station = FakeStation(bytes);
    final read = await listen(await station.start());
    expect(read.format, 'flac-live');
    final file = await local(fixture('stereo_pcm16.flac'));
    expect(read.pcm, file);
  }, skip: skipNative);

  test('a chained Ogg station keeps playing and names each link', () async {
    final opus = File(fixture('stereo.opus')).readAsBytesSync();
    station = FakeStation(
      Uint8List.fromList([
        ...opusLink(opus, 11, 'Band', 'Erster Titel'),
        ...opusLink(opus, 12, 'Café Ünïcode', 'Zwei'),
      ]),
    );
    final read = await listen(await station.start());
    expect(read.format, 'opus-live');
    expect((read.sampleRate, read.channels), (48000, 2));
    expect(read.titles.whereType<String>(), [
      'Band - Erster Titel',
      'Café Ünïcode - Zwei',
    ]);
    // Both links, each without its pre-skip.
    expect(read.pcm.length / 2 / 48000, closeTo(8, 0.05));
  }, skip: skipNative);

  for (final name in ['stereo_he.aac', 'stereo_he_v2.aac']) {
    test('AAC+ plays in full: $name', () async {
      final bytes = File(fixture(name)).readAsBytesSync();
      station = FakeStation(bytes)..metaint = 4000;
      final read = await listen(await station.start());
      // Twice the core rate, and stereo even from a mono core (v2).
      expect(read.format, 'aac-plus-live');
      expect((read.sampleRate, read.channels), (44100, 2));
      // Nothing is lost, not even what the decoder holds at the end.
      expect(read.pcm.length / 2 / 44100, inInclusiveRange(3.9, 4.4));
      for (final (channel, hz) in [(0, 740.0), (1, 1260.0)]) {
        final power = tone(read.pcm, channel, hz);
        expect(power, greaterThan(5 * tone(read.pcm, channel, hz - 10)));
        expect(power, greaterThan(5 * tone(read.pcm, channel, hz + 10)));
      }
    }, skip: skipNative);
  }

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
          contains('neither MP3, AAC, FLAC nor Ogg'),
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
