import 'dart:async';
import 'dart:convert';
import 'dart:io';
import 'dart:typed_data';

import 'package:crisperplayer/services/radio/hls_audio.dart';
import 'package:crisperplayer/services/radio/live_recording.dart';
import 'package:crisperplayer/services/server/stream_proxy.dart';
import 'package:flutter_test/flutter_test.dart';

import 'support/fake_station.dart';

const _root = 'packages/crisper_audio/test/fixtures';
final _aac = File('$_root/stereo_lc.aac').readAsBytesSync();

void main() {
  final window = LiveRecording.window,
      bytes = LiveRecording.byteLimit,
      burst = LiveRecording.burst;
  tearDown(() async {
    LiveRecording.window = window;
    LiveRecording.byteLimit = bytes;
    LiveRecording.burst = burst;
    await StreamProxy.instance.close();
  });

  for (final (file, seconds) in [
    ('stereo_lc.aac', 4.04),
    ('stereo_vbr.mp3', 4.05),
    ('mono_mpeg2.mp3', 4.08),
    ('mono_mpeg25.mp3', 4.18),
  ]) {
    test('$file is cut into whole frames with their playing time', () {
      final data = File('$_root/$file').readAsBytesSync();
      final frames = LiveFrames();
      final out = BytesBuilder();
      var time = Duration.zero;
      for (var at = 0; at < data.length; at += 701) {
        for (final (piece, duration) in frames.add(
          Uint8List.sublistView(data, at, (at + 701).clamp(0, data.length)),
        )) {
          out.add(piece);
          time += duration;
        }
      }
      expect(out.takeBytes(), data);
      expect(time.inMicroseconds / 1e6, closeTo(seconds, 0.06));
    });
  }

  for (final (file, seconds) in [
    ('stereo.opus', 4.0),
    // The first audio page of a Vorbis stream has no granule before it, and
    // its packets cannot be timed without the setup header: 0.27 s here.
    ('stereo_vorbis.ogg', 3.73),
    // FLAC frames state their block size; Ogg FLAC times like the others.
    ('stereo_pcm16.oga', 4.0),
  ]) {
    test('$file is cut into whole pages timed by their granules', () {
      final data = File('$_root/$file').readAsBytesSync();
      expect(LiveFrames.typeOf(data), 'audio/ogg');
      expect(LiveFrames.typeOf(data.sublist(9000)), isNull);
      final frames = LiveFrames();
      final out = BytesBuilder();
      var time = Duration.zero, headers = 0;
      for (var at = 0; at < data.length; at += 701) {
        for (final piece in frames.pieces(
          Uint8List.sublistView(data, at, (at + 701).clamp(0, data.length)),
        )) {
          out.add(piece.data);
          time += piece.duration;
          // The headers have no playing time; audio names them.
          if (piece.headers == null) {
            expect(piece.duration, Duration.zero);
            headers++;
          }
        }
      }
      expect(out.takeBytes(), data);
      expect(headers, 1);
      expect(time.inMicroseconds / 1e6, closeTo(seconds, 0.06));
    });
  }

  test('a FLAC stream is cut into whole frames, its metadata kept apart', () {
    final data = File('$_root/stereo_pcm16.flac').readAsBytesSync();
    expect(LiveFrames.typeOf(data), 'audio/flac');
    final frames = LiveFrames();
    final out = BytesBuilder();
    var time = Duration.zero, headers = 0;
    void take(List<LivePiece> pieces) {
      for (final piece in pieces) {
        out.add(piece.data);
        time += piece.duration;
        if (piece.headers == null) {
          headers++;
          expect(piece.duration, Duration.zero);
        }
      }
    }

    for (var at = 0; at < data.length; at += 701) {
      take(
        frames.pieces(
          Uint8List.sublistView(data, at, (at + 701).clamp(0, data.length)),
        ),
      );
    }
    // The last frame ends with the stream.
    take(frames.finish());
    expect(out.takeBytes(), data);
    expect(headers, 1);
    expect(time.inMicroseconds / 1e6, closeTo(4.0, 0.01));
  });

  test('a FLAC listener who starts mid-stream gets frames numbered from 0, '
      'with valid CRCs', () async {
    final flac = File('$_root/stereo_pcm16.flac').readAsBytesSync();
    final recording = LiveRecording.of(
      Stream.fromIterable([
        for (var at = 0; at < flac.length; at += 4000)
          (
            audio: flac.sublist(at, (at + 4000).clamp(0, flac.length)),
            title: null,
          ),
      ]),
    );
    addTearDown(recording.close);
    while (!recording.done) {
      await Future<void>.delayed(const Duration(milliseconds: 5));
    }
    final heard = BytesBuilder();
    await recording
        .listen(const Duration(seconds: 2))
        .forEach((part) => heard.add(part.audio));
    final bytes = heard.takeBytes();
    expect(String.fromCharCodes(bytes.sublist(0, 4)), 'fLaC');
    final frames = _flacFrames(bytes);
    expect(frames.length, greaterThan(10));
    for (var i = 0; i < frames.length; i++) {
      expect(frames[i].number, i, reason: 'frame $i');
      expect(frames[i].crcOk, isTrue, reason: 'frame $i');
    }
    // The audio itself is untouched: the last frame's body matches the file
    // (all but its CRC-16, which covers the new number too).
    final body = frames.last.body;
    expect(
      flac.sublist(flac.length - body.length, flac.length - 2),
      body.sublist(0, body.length - 2),
    );
  });

  test('a chained Ogg station is timed throughout, and listening from the '
      'middle of a link starts with that link\'s headers', () async {
    final opus = File('$_root/stereo.opus').readAsBytesSync();
    final chained = Uint8List.fromList([...opus, ...opus]);
    final recording = LiveRecording.of(
      Stream.fromIterable([
        for (var at = 0; at < chained.length; at += 4000)
          (
            audio: chained.sublist(at, (at + 4000).clamp(0, chained.length)),
            title: null,
          ),
      ]),
    );
    addTearDown(recording.close);
    while (!recording.done) {
      await Future<void>.delayed(const Duration(milliseconds: 5));
    }
    expect(recording.end.inMilliseconds / 1000, closeTo(8.0, 0.1));
    for (final at in [const Duration(seconds: 2), const Duration(seconds: 6)]) {
      final heard = BytesBuilder();
      await recording.listen(at).forEach((part) => heard.add(part.audio));
      final bytes = heard.takeBytes();
      // Headers first: the stream's first page, beginning the stream.
      expect(String.fromCharCodes(bytes.sublist(0, 4)), 'OggS');
      expect(bytes[5] & 2, 2);
      expect(String.fromCharCodes(bytes.sublist(28, 36)), 'OpusHead');
      // Granules restart near 0 where listening starts, with valid CRCs,
      // since Android's player times Ogg by them.
      final pages = _oggPages(bytes);
      final audio = pages.where((p) => p.granule > 0).toList();
      // One page (a second here) past the new start; unshifted it is ~3 s.
      expect(audio.first.granule, lessThanOrEqualTo(48000));
      expect(pages.every((p) => p.crcOk), isTrue);
      final left = at.inSeconds < 4 ? 6 : 2;
      expect(bytes.length, lessThan(opus.length * (left + 1.2) / 4));
      expect(bytes.length, greaterThan(opus.length * (left - 0.8) / 4));
    }
  });

  test('ICY titles come out where they were put in', () async {
    final source = Stream<LiveAudio>.fromIterable([
      (audio: Uint8List(5000), title: 'One'),
      (audio: Uint8List.fromList(List.filled(9000, 1)), title: 'Zwei · ü'),
      (audio: Uint8List(4000), title: null),
    ]);
    final wire = BytesBuilder();
    await withIcyTitles(source, 1000).forEach(wire.add);
    final data = wire.takeBytes();
    for (final size in [1, 37, 4096]) {
      final titles = <String?, int>{};
      await for (final part in withoutIcyTitles(
        Stream.fromIterable([
          for (var at = 0; at < data.length; at += size)
            data.sublist(at, (at + size).clamp(0, data.length)),
        ]),
        1000,
      )) {
        titles.update(
          part.title,
          (n) => n + part.audio.length,
          ifAbsent: () => part.audio.length,
        );
      }
      expect(titles, {null: 4000, 'One': 5000, 'Zwei · ü': 9000});
    }
  });

  Future<List<int>> take(Stream<LiveAudio> stream, int count) async {
    final out = <int>[];
    await for (final part in stream) {
      out.addAll(part.audio);
      if (out.length >= count) break;
    }
    return out.sublist(0, count);
  }

  test('listeners start anywhere and then follow the broadcast', () async {
    LiveRecording.burst = Duration.zero;
    final station = StreamController<LiveAudio>();
    addTearDown(station.close);
    final recording = LiveRecording.of(station.stream);
    station.add((audio: _aac, title: 'A'));
    await pumpEventQueue();
    expect(recording.start, Duration.zero);
    expect(recording.end.inMilliseconds, closeTo(4040, 20));
    // Two seconds before the end.
    expect(recording.live, recording.end - const Duration(seconds: 2));

    final at = recording.positionFor(const Duration(milliseconds: 1700));
    expect(at.inMilliseconds, inInclusiveRange(1100, 1700));
    final later = <LiveAudio>[];
    var ended = false;
    recording.listen(at).listen(later.add, onDone: () => ended = true);
    await pumpEventQueue();
    final before = later.fold(0, (n, p) => n + p.audio.length);
    expect(
      later.expand((p) => p.audio),
      _aac.sublist(_aac.length - before),
      reason: 'whole frames from there to the end',
    );
    station.add((audio: _aac, title: 'B'));
    await pumpEventQueue();
    expect(later.last.title, 'B');
    expect(later.fold(0, (n, p) => n + p.audio.length), before + _aac.length);
    expect(ended, isFalse);
    await station.close();
    await pumpEventQueue();
    expect(ended, isTrue);
    expect(recording.done, isTrue);
    expect(await take(recording.listen(Duration.zero), _aac.length), _aac);
  });

  test('time and memory are bounded; a slow listener skips ahead', () async {
    LiveRecording.window = const Duration(seconds: 10);
    final station = StreamController<LiveAudio>();
    addTearDown(station.close);
    final recording = LiveRecording.of(station.stream);
    final slow = StreamIterator(recording.listen(Duration.zero));
    station.add((audio: _aac, title: 'first'));
    expect(await slow.moveNext(), isTrue);
    for (var i = 0; i < 5; i++) {
      station.add((audio: _aac, title: 'later'));
    }
    await pumpEventQueue();
    expect(
      (recording.end - recording.start).inMilliseconds,
      inInclusiveRange(9000, 10000),
    );
    expect(await slow.moveNext(), isTrue);
    expect(slow.current.title, 'later');
    await slow.cancel();
    LiveRecording.byteLimit = _aac.length;
    station.add((audio: _aac, title: null));
    await pumpEventQueue();
    expect((recording.end - recording.start).inSeconds, lessThan(5));
    recording.close();
  });

  test('a pause ends the download once nothing is left to return to', () async {
    LiveRecording.window = const Duration(milliseconds: 60);
    var cancelled = false;
    final station = StreamController<LiveAudio>(
      onCancel: () => cancelled = true,
    );
    addTearDown(station.close);
    final recording = LiveRecording.of(station.stream);
    final listener = recording.listen(Duration.zero).listen((_) {});
    await Future<void>.delayed(const Duration(milliseconds: 150));
    expect(cancelled, isFalse);
    station.add((audio: _aac, title: null));
    await pumpEventQueue();
    unawaited(listener.cancel());
    station.add((audio: _aac, title: null));
    await Future<void>.delayed(const Duration(milliseconds: 150));
    expect(cancelled, isTrue);
    expect(recording.done, isTrue);
  });

  test('a station is recorded once and relayed from any position', () async {
    var connections = 0;
    final server = await HttpServer.bind(InternetAddress.loopbackIPv4, 0);
    addTearDown(() => server.close(force: true));
    server.listen((r) async {
      if (r.uri.path == '/moved') {
        r.response.statusCode = 302;
        r.response.headers.set('location', '/on-air');
        return r.response.close();
      }
      if (r.uri.path != '/on-air') {
        r.response.statusCode = 403;
        return r.response.close();
      }
      connections++;
      expect(r.headers.value('icy-metadata'), '1');
      r.response.headers.set('icy-metaint', '4096');
      await r.response.addStream(
        withIcyTitles(Stream.value((audio: _aac, title: 'Song')), 4096),
      );
      await r.response.flush();
    });
    final base = Uri.parse('http://127.0.0.1:${server.port}');
    final client = HttpClient();
    addTearDown(() => client.close(force: true));
    final recording = await LiveRecording.open(client, base.resolve('/moved'));
    addTearDown(recording.close);
    while (recording.end < const Duration(seconds: 3)) {
      await Future<void>.delayed(const Duration(milliseconds: 5));
    }
    for (final at in [Duration.zero, const Duration(seconds: 2)]) {
      final from = recording.positionFor(at);
      final url = await StreamProxy.instance.registerRecording(recording, from);
      final response = await (await client.getUrl(url)).close();
      expect(response.headers.value('x-live-patience'), '20');
      final heard = <int>[];
      await for (final part in response) {
        heard.addAll(part);
        if (heard.length >= 4096) break;
      }
      final offset = latin1
          .decode(_aac)
          .indexOf(latin1.decode(heard.sublist(0, 400)));
      expect(
        offset / _aac.length * 4.04,
        closeTo(from.inMilliseconds / 1000, 0.4),
      );
    }
    expect(connections, 1);
    await expectLater(
      LiveRecording.open(client, base.resolve('/closed')),
      throwsA(
        isA<HttpException>().having((e) => e.message, 'why', contains('403')),
      ),
    );
  });

  test('the format is known from the first frames, and only then', () {
    final noise = Uint8List.fromList([
      for (var i = 0, x = 7; i < 60000; i++)
        (x = (x * 1103515245 + 12345) & 0x7fffffff) >> 16 & 0xff,
    ]);
    Uint8List times(Uint8List frame, int n) =>
        Uint8List.fromList([for (var i = 0; i < n; i++) ...frame]);
    expect(LiveFrames.typeOf(noise), isNull);
    expect(LiveFrames.typeOf(times(FakeStation.mp3Frame, 2)), isNull);
    // Stations are joined in the middle of a frame.
    expect(
      LiveFrames.typeOf(times(FakeStation.mp3Frame, 5).sublist(100)),
      'audio/mpeg',
    );
    expect(
      LiveFrames.typeOf(times(FakeStation.aacFrame, 5).sublist(5)),
      'audio/aac',
    );
    expect(LiveFrames.typeOf(_aac), 'audio/aac');
  });

  test('a station that ended is not worth its last seconds', () async {
    final source = StreamController<LiveAudio>();
    final recording = LiveRecording.of(source.stream);
    addTearDown(recording.close);
    for (var i = 0; i < 10; i++) {
      source.add((audio: _aac, title: null));
    }
    await pumpEventQueue();
    final late = recording.end - const Duration(seconds: 5);
    expect(recording.keeps(late), isTrue);
    await source.close();
    await pumpEventQueue();
    expect(recording.done, isTrue);
    expect(recording.keeps(late), isFalse);
    expect(recording.keeps(const Duration(seconds: 5)), isTrue);
    expect(recording.keeps(recording.end), isFalse);
  });

  test('a pause ends the download after its own limit', () async {
    final source = StreamController<LiveAudio>();
    addTearDown(source.close);
    final recording = LiveRecording.of(
      source.stream,
      pauseLimit: const Duration(milliseconds: 50),
    );
    expect(source.hasListener, isTrue);
    await Future<void>.delayed(const Duration(milliseconds: 200));
    expect(recording.done, isTrue);
    expect(source.hasListener, isFalse);
  });

  test('the relay opens a new door when its own was taken', () async {
    final first = await StreamProxy.instance.register(
      Uri.parse('http://radio.example/a'),
      const {},
    );
    await StreamProxy.instance.loseSocketForTesting();
    final second = await StreamProxy.instance.register(
      Uri.parse('http://radio.example/b'),
      const {},
    );
    expect(second.port, isNot(first.port));
    (await Socket.connect('127.0.0.1', second.port)).destroy();
  });
}

List<({int granule, bool crcOk})> _oggPages(Uint8List data) {
  final table = List<int>.generate(256, (i) {
    var r = i << 24;
    for (var k = 0; k < 8; k++) {
      r = (r & 0x80000000) != 0 ? (r << 1) ^ 0x04c11db7 : r << 1;
      r &= 0xffffffff;
    }
    return r;
  });
  final pages = <({int granule, bool crcOk})>[];
  var at = 0;
  while (at + 27 <= data.length) {
    final count = data[at + 26];
    var end = at + 27 + count;
    for (var i = 0; i < count; i++) {
      end += data[at + 27 + i];
    }
    final page = Uint8List.fromList(data.sublist(at, end));
    final b = ByteData.sublistView(page);
    final stored = b.getUint32(22, Endian.little);
    b.setUint32(22, 0, Endian.little);
    var crc = 0;
    for (final byte in page) {
      crc = ((crc << 8) & 0xffffffff) ^ table[((crc >> 24) ^ byte) & 0xff];
    }
    pages.add((granule: b.getInt64(6, Endian.little), crcOk: crc == stored));
    at = end;
  }
  return pages;
}

/// The frames after a FLAC stream's metadata: coded number, both CRCs
/// checked, and the bytes after the header.
List<({int number, bool crcOk, Uint8List body})> _flacFrames(Uint8List d) {
  var at = 4;
  while (true) {
    final last = d[at] & 0x80 != 0;
    at += 4 + (d[at + 1] << 16 | d[at + 2] << 8 | d[at + 3]);
    if (last) break;
  }
  int crc8(int from, int to) {
    var c = 0;
    for (var k = from; k < to; k++) {
      c ^= d[k];
      for (var b = 0; b < 8; b++) {
        c = (c & 0x80) != 0 ? ((c << 1) ^ 7) & 0xff : (c << 1) & 0xff;
      }
    }
    return c;
  }

  int crc16(int from, int to) {
    var c = 0;
    for (var k = from; k < to; k++) {
      c ^= d[k] << 8;
      for (var b = 0; b < 8; b++) {
        c = (c & 0x8000) != 0
            ? ((c << 1) ^ 0x8005) & 0xffff
            : (c << 1) & 0xffff;
      }
    }
    return c;
  }

  ({int headerEnd, int number})? header(int i) {
    if (i + 16 > d.length || d[i] != 0xff || d[i + 1] & 0xfe != 0xf8) {
      return null;
    }
    var k = i + 4;
    final lead = d[k];
    var extra = 0;
    while (extra < 7 && lead & (0x80 >> extra) != 0) {
      extra++;
    }
    extra = extra == 0 ? 0 : extra - 1;
    var number = extra == 0 ? lead : lead & (0x3f >> extra);
    for (var j = 1; j <= extra; j++) {
      number = number << 6 | d[k + j] & 0x3f;
    }
    k += 1 + extra;
    final blockCode = d[i + 2] >> 4, rateCode = d[i + 2] & 15;
    if (blockCode == 6) k += 1;
    if (blockCode == 7) k += 2;
    if (rateCode == 12) k += 1;
    if (rateCode == 13 || rateCode == 14) k += 2;
    return crc8(i, k) == d[k] ? (headerEnd: k + 1, number: number) : null;
  }

  final out = <({int number, bool crcOk, Uint8List body})>[];
  while (at < d.length) {
    final h = header(at)!;
    var end = d.length;
    for (var i = at + 6; i + 16 <= d.length; i++) {
      if (header(i) != null) {
        end = i;
        break;
      }
    }
    final stored = d[end - 2] << 8 | d[end - 1];
    out.add((
      number: h.number,
      crcOk: crc16(at, end - 2) == stored,
      body: Uint8List.sublistView(d, h.headerEnd, end),
    ));
    at = end;
  }
  return out;
}
