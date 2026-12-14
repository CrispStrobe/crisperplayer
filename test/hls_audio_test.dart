import 'dart:convert';
import 'dart:io';
import 'dart:typed_data';

import 'package:crisperplayer/services/radio/hls_audio.dart';
import 'package:crisperplayer/services/radio/hls_demux.dart';
import 'package:crisperplayer/services/radio/hls_playlist.dart';
import 'package:crisperplayer/services/server/stream_proxy.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:pointycastle/export.dart';

final _fixtures = Directory('test/fixtures/hls');
final _aac = File(
  'packages/crisper_audio/test/fixtures/stereo_lc.aac',
).readAsBytesSync();

/// The access units of an ADTS stream, without their headers.
List<List<int>> units(Uint8List adts) {
  final out = <List<int>>[];
  for (var at = 0; at < adts.length;) {
    expect(adts[at], 0xff, reason: 'a frame must start at $at');
    expect(adts[at + 1] & 0xf6, 0xf0);
    final size =
        (adts[at + 3] & 3) << 11 | adts[at + 4] << 3 | adts[at + 5] >> 5;
    out.add(adts.sublist(at + (adts[at + 1] & 1 == 1 ? 7 : 9), at + size));
    at += size;
  }
  return out;
}

/// [_aac] cut into [count] runs of whole frames.
List<Uint8List> pieces(int count) {
  final starts = <int>[];
  for (var at = 0; at < _aac.length;) {
    starts.add(at);
    at += (_aac[at + 3] & 3) << 11 | _aac[at + 4] << 3 | _aac[at + 5] >> 5;
  }
  starts.add(_aac.length);
  final step = (starts.length - 1) / count;
  return [
    for (var i = 0; i < count; i++)
      _aac.sublist(
        starts[(i * step).round()],
        starts[((i + 1) * step).round()],
      ),
  ];
}

Uint8List id3(String title, String artist) {
  List<int> frame(String id, String text) => [
    ...latin1.encode(id),
    0,
    0,
    0,
    utf8.encode(text).length + 1,
    0,
    0,
    3,
    ...utf8.encode(text),
  ];
  final body = [...frame('TIT2', title), ...frame('TPE1', artist)];
  return Uint8List.fromList([
    ...latin1.encode('ID3'),
    4,
    0,
    0,
    0,
    0,
    body.length >> 7,
    body.length & 0x7f,
    ...body,
  ]);
}

/// Serves what [answers] returns for a path; 404 for null.
class Station {
  Station(this.answer);
  final Object? Function(HttpRequest request) answer;
  late HttpServer server;
  final requests = <String>[];

  Future<Uri> start([String path = '/live.m3u8']) async {
    server = await HttpServer.bind(InternetAddress.loopbackIPv4, 0);
    server.listen((r) async {
      requests.add(r.uri.path);
      final body = answer(r);
      if (body == null) {
        r.response.statusCode = 404;
      } else if (body is Uri) {
        r.response.statusCode = 302;
        r.response.headers.set('location', body.toString());
      } else if (body is String) {
        r.response.write(body);
      } else {
        r.response.add(body as List<int>);
      }
      await r.response.close();
    });
    addTearDown(() => server.close(force: true));
    return Uri.parse('http://127.0.0.1:${server.port}$path');
  }
}

Future<({Uint8List audio, HttpHeaders headers, int status})> listen(
  Uri url, {
  bool hls = false,
  bool titles = false,
}) async {
  final local = await StreamProxy.instance.register(
    url,
    const {},
    live: true,
    hls: hls,
  );
  final client = HttpClient();
  addTearDown(() => client.close(force: true));
  final request = await client.getUrl(local);
  if (titles) request.headers.set('icy-metadata', '1');
  final response = await request.close();
  final out = BytesBuilder();
  await response.forEach(out.add);
  return (
    audio: out.takeBytes(),
    headers: response.headers,
    status: response.statusCode,
  );
}

void main() {
  final pause = HlsAudio.pause;
  setUp(() => HlsAudio.pause = (_) => const Duration(milliseconds: 5));
  tearDown(() async {
    HlsAudio.pause = pause;
    await StreamProxy.instance.close();
  });
  late final original = units(_aac);

  for (final kind in ['ts', 'mp4']) {
    test('$kind segments become the original AAC frames, in order', () async {
      final station = Station((r) {
        final file = File('${_fixtures.path}${r.uri.path}');
        return file.existsSync() ? file.readAsBytesSync() : null;
      });
      final heard = await listen(await station.start('/$kind.m3u8'));
      expect(heard.status, 200);
      expect(units(heard.audio), original);
    });
  }

  test('a live playlist is followed, titles arrive with their song', () async {
    final parts = pieces(12);
    var reloads = 0;
    final station = Station((r) {
      final name = r.uri.pathSegments.last;
      if (name != 'live.m3u8') {
        final i = int.parse(name.split('.').first);
        return [...id3('Second', 'Band'), ...parts[i]];
      }
      // A window of six segments that moves on; first asked at segment 0-5.
      final first = (reloads++).clamp(0, 6);
      return [
        '#EXTM3U',
        '#EXT-X-TARGETDURATION:4',
        '#EXT-X-MEDIA-SEQUENCE:$first',
        for (var i = first; i < first + 6; i++) ...[
          i < 8 ? '#EXTINF:4,title="First",artist="Band"' : '#EXTINF:4,no desc',
          '$i.aac',
        ],
        if (first == 6) '#EXT-X-ENDLIST',
      ].join('\n');
    });
    final heard = await listen(await station.start(), titles: true);
    expect(heard.headers.value('icy-metaint'), '8192');
    expect(heard.headers.value('x-live-patience'), '22');
    // Take the titles out again.
    final audio = BytesBuilder();
    final titles = <(int, String)>[];
    for (var at = 0; at < heard.audio.length;) {
      final end = (at + 8192).clamp(0, heard.audio.length);
      audio.add(heard.audio.sublist(at, end));
      if (end == heard.audio.length) break;
      final size = heard.audio[end] * 16;
      if (size > 0) {
        titles.add((
          audio.length,
          utf8
              .decode(heard.audio.sublist(end + 1, end + 1 + size))
              .replaceAll('\u0000', ''),
        ));
      }
      at = end + 1 + size;
    }
    // Starts three segments before the live end, and misses none after.
    expect(units(audio.takeBytes()), [
      for (final p in parts.skip(3)) ...units(p),
    ]);
    expect(titles.map((t) => t.$2), [
      "StreamTitle='Band - First';",
      "StreamTitle='Band - Second';",
    ]);
    final change = parts.sublist(3, 8).fold(0, (n, p) => n + p.length);
    expect(titles[1].$1, inInclusiveRange(change, change + 8192));
  });

  test('a listener who fell behind rejoins near the live end', () async {
    final parts = pieces(12);
    var loads = 0;
    final station = Station((r) {
      final name = r.uri.pathSegments.last;
      if (name != 'live.m3u8') return parts[int.parse(name.split('.').first)];
      // By the second request the playlist has moved past what was played.
      final first = loads++ == 0 ? 0 : 7;
      return [
        '#EXTM3U',
        '#EXT-X-TARGETDURATION:4',
        '#EXT-X-MEDIA-SEQUENCE:$first',
        for (var i = first; i < first + 5; i++) ...['#EXTINF:4,', '$i.aac'],
      ].join('\n');
    });
    final url = await station.start();
    final local = await StreamProxy.instance.register(
      url,
      const {},
      live: true,
    );
    final client = HttpClient();
    addTearDown(() => client.close(force: true));
    final response = await (await client.getUrl(local)).close();
    final expected = [
      for (final i in [2, 3, 4, 9, 10, 11]) ...parts[i],
    ];
    final heard = <int>[];
    await for (final part in response) {
      heard.addAll(part);
      if (heard.length >= expected.length) break;
    }
    expect(heard, expected);
  });

  test('the best audio is chosen, through redirects, and video last', () async {
    final part = pieces(1).single;
    final station = Station(
      (r) => switch (r.uri.path) {
        '/live.m3u8' => r.requestedUri.resolve('/cdn/a/master.m3u8'),
        '/cdn/a/master.m3u8' =>
          '#EXTM3U\n'
              '#EXT-X-STREAM-INF:BANDWIDTH=900000,RESOLUTION=640x360,'
              'CODECS="avc1.4d,mp4a.40.2"\nvideo.m3u8\n'
              '#EXT-X-STREAM-INF:BANDWIDTH=48000,CODECS="mp4a.40.5"\nlow.m3u8\n'
              '#EXT-X-STREAM-INF:BANDWIDTH=640000,CODECS="ec-3"\ndolby.m3u8\n'
              '#EXT-X-STREAM-INF:BANDWIDTH=256000,CODECS="mp4a.40.2"\n'
              'gone.m3u8\n'
              '#EXT-X-STREAM-INF:BANDWIDTH=128000,CODECS="mp4a.40.2"\n'
              '../b/high.m3u8\n',
        '/cdn/b/high.m3u8' =>
          '#EXTM3U\n#EXT-X-TARGETDURATION:4\n#EXTINF:4,\ns.aac\n'
              '#EXT-X-ENDLIST',
        '/cdn/b/s.aac' => part,
        _ => null,
      },
    );
    final heard = await listen(await station.start());
    expect(units(heard.audio), original);
    expect(station.requests, [
      '/live.m3u8',
      '/cdn/a/master.m3u8',
      '/cdn/a/gone.m3u8',
      '/cdn/b/high.m3u8',
      '/cdn/b/s.aac',
    ]);
  });

  test('AES-128 segments are decrypted; other protection is refused', () async {
    final secret = Uint8List.fromList(List.generate(16, (i) => i * 7));
    final parts = pieces(2);
    Uint8List encrypt(Uint8List data, Uint8List iv) {
      final padding = 16 - data.length % 16;
      final input = Uint8List.fromList([
        ...data,
        ...List.filled(padding, padding),
      ]);
      final cipher = CBCBlockCipher(AESEngine())
        ..init(true, ParametersWithIV(KeyParameter(secret), iv));
      final out = Uint8List(input.length);
      for (var at = 0; at < input.length; at += 16) {
        cipher.processBlock(input, at, out, at);
      }
      return out;
    }

    var method = 'AES-128';
    final station = Station(
      (r) => switch (r.uri.path) {
        '/live.m3u8' =>
          '#EXTM3U\n#EXT-X-TARGETDURATION:4\n#EXT-X-MEDIA-SEQUENCE:258\n'
              '#EXT-X-KEY:METHOD=$method,URI="key"\n#EXTINF:4,\n0.aac\n'
              '#EXT-X-KEY:METHOD=$method,URI="key",'
              'IV=0x000102030405060708090A0B0C0D0E0F\n'
              '#EXTINF:4,\n1.aac\n#EXT-X-ENDLIST',
        '/key' => secret,
        // Without an IV, the segment's number is used.
        '/0.aac' => encrypt(
          parts[0],
          Uint8List(16)
            ..[14] = 1
            ..[15] = 2,
        ),
        '/1.aac' => encrypt(
          parts[1],
          Uint8List.fromList(List.generate(16, (i) => i)),
        ),
        _ => null,
      },
    );
    final url = await station.start();
    expect(units((await listen(url)).audio), original);
    method = 'SAMPLE-AES';
    expect((await listen(url)).audio, isEmpty);
  });

  test('a lost segment is a gap; a missing or wrong playlist fails', () async {
    final parts = pieces(3);
    final station = Station(
      (r) => switch (r.uri.path) {
        '/live.m3u8' =>
          '#EXTM3U\n#EXT-X-TARGETDURATION:4\n#EXTINF:4,\n0.aac\n'
              '#EXTINF:4,\n1.aac\n#EXTINF:4,\n2.aac\n#EXT-X-ENDLIST',
        '/plain.m3u8' => '#EXTM3U\nhttp://example.invalid/stream\n',
        '/master.m3u8' => '#EXTM3U\n#EXT-X-STREAM-INF:BANDWIDTH=1\nnone.m3u8\n',
        '/0.aac' => parts[0],
        '/2.aac' => parts[2],
        _ => null,
      },
    );
    final url = await station.start();
    expect(units((await listen(url)).audio), [
      ...units(parts[0]),
      ...units(parts[2]),
    ]);
    for (final bad in ['plain', 'master']) {
      expect((await listen(url.resolve('/$bad.m3u8'))).status, 502);
    }
  });

  test('HLS is recognized by flag alone, and only for radio', () async {
    final text =
        '#EXTM3U\n#EXT-X-TARGETDURATION:4\n#EXTINF:4,\ns.aac\n#EXT-X-ENDLIST';
    final station = Station((r) => r.uri.path.endsWith('s.aac') ? _aac : text);
    final url = await station.start('/radio/');
    expect(utf8.decode((await listen(url)).audio), text);
    expect(units((await listen(url, hls: true)).audio), original);
  });

  test('byte ranges continue from the previous one', () {
    final list = HlsPlaylist.parse(
      '#EXTM3U\n#EXT-X-TARGETDURATION:4\n'
      '#EXT-X-MAP:URI="a.mp4",BYTERANGE="700@0"\n'
      '#EXTINF:4,\n#EXT-X-BYTERANGE:100@700\na.mp4\n'
      '#EXTINF:4,\n#EXT-X-BYTERANGE:50\na.mp4\n',
      Uri.parse('https://example.org/x/list.m3u8?token=1'),
    );
    expect(list.segments.map((s) => s.range), [
      (start: 700, length: 100),
      (start: 800, length: 50),
    ]);
    expect(list.segments.last.uri, Uri.parse('https://example.org/x/a.mp4'));
    expect(list.segments.last.map?.range, (start: 0, length: 700));
    expect(list.ended, isFalse);
  });

  test('damaged segments throw instead of producing noise', () {
    final ts = File('${_fixtures.path}/ts0.ts').readAsBytesSync();
    final init = File('${_fixtures.path}/init.mp4').readAsBytesSync();
    final mp4 = File('${_fixtures.path}/mp40.m4s').readAsBytesSync();
    expect(
      () => HlsDemuxer().demux(utf8.encode('<html>Gone</html>')),
      throwsFormatException,
    );
    // Cut anywhere, parsing ends cleanly.
    for (var cut = 1; cut < 760; cut += 3) {
      for (final (data, prepare) in [(ts, false), (mp4, true), (init, false)]) {
        final demuxer = HlsDemuxer();
        if (prepare) demuxer.initialize(init);
        try {
          demuxer.demux(Uint8List.sublistView(data, 0, cut));
        } on FormatException {
          // Expected for most lengths.
        }
      }
    }
  });
}
