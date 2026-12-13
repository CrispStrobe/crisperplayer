import 'dart:async';
import 'dart:convert';

import 'package:crisperplayer/services/radio/station_playlist.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;

/// Serves canned responses.
class _Client extends http.BaseClient {
  final http.StreamedResponse Function(http.BaseRequest request) handler;
  _Client(this.handler);
  final requests = <Uri>[];
  @override
  Future<http.StreamedResponse> send(http.BaseRequest request) async {
    requests.add(request.url);
    return handler(request);
  }
}

http.StreamedResponse _text(String body, String type, {int status = 200}) =>
    http.StreamedResponse(
      Stream.value(utf8.encode(body)),
      status,
      headers: {'content-type': type},
    );

void main() {
  group('parseStreamUrl', () {
    test('accepts http and https and drops the fragment', () {
      expect(
        StationPlaylist.parseStreamUrl(
          ' https://radio.example/live#x ',
        ).toString(),
        'https://radio.example/live',
      );
      expect(
        StationPlaylist.parseStreamUrl('http://radio.example:8000/;').scheme,
        'http',
      );
    });

    test('rejects other schemes, missing hosts and embedded credentials', () {
      for (final input in [
        '',
        'radio.example/live',
        'ftp://radio.example/live',
        'file:///tmp/a.mp3',
        'https://user:secret@radio.example/live',
      ]) {
        expect(
          () => StationPlaylist.parseStreamUrl(input),
          throwsA(isA<StationLinkException>()),
          reason: input,
        );
      }
    });
  });

  group('parse', () {
    test('extended M3U keeps order and titles', () {
      final entries = StationPlaylist.parse('''
#EXTM3U
#EXTINF:-1,Morning Talk
https://a.example/talk.mp3

#EXTINF:-1,
http://b.example/music
ftp://ignored.example/x
https://user:pw@hidden.example/stream
''');
      expect(entries.map((e) => e.url.toString()), [
        'https://a.example/talk.mp3',
        'http://b.example/music',
      ]);
      expect(entries.map((e) => e.title), ['Morning Talk', null]);
    });

    test('plain M3U with a byte-order mark and relative entries', () {
      final entries = StationPlaylist.parse(
        '﻿stream.aac\r\nhttps://c.example/x\r\n',
        base: Uri.parse('https://radio.example/lists/station.m3u'),
      );
      expect(entries.map((e) => e.url.toString()), [
        'https://radio.example/lists/stream.aac',
        'https://c.example/x',
      ]);
    });

    test('PLS orders by entry number and pairs titles', () {
      final entries = StationPlaylist.parse('''
[playlist]
NumberOfEntries=2
File2=https://backup.example/stream
Title2=Backup
File1=https://main.example/stream
Title1=Main
Length1=-1
Version=2
''');
      expect(entries.map((e) => e.url.host), [
        'main.example',
        'backup.example',
      ]);
      expect(entries.map((e) => e.title), ['Main', 'Backup']);
    });

    test('recognizes playlists and HLS by content', () {
      expect(StationPlaylist.looksLikePlaylist('#EXTM3U\n'), isTrue);
      expect(StationPlaylist.looksLikePlaylist('[playlist]\nFile1=x'), isTrue);
      expect(StationPlaylist.looksLikePlaylist('ID3\u0004binary'), isFalse);
      expect(
        StationPlaylist.isHls('#EXTM3U\n#EXT-X-TARGETDURATION:6\nseg.ts'),
        isTrue,
      );
    });
  });

  group('resolve', () {
    test('a PLS link resolves to its first stream', () async {
      final client = _Client(
        (_) => _text(
          '[playlist]\nFile1=https://stream.example/live\nTitle1=Live One\n',
          'audio/x-scpls',
        ),
      );
      final entry = await StationPlaylist.resolve(
        Uri.parse('https://radio.example/listen.pls'),
        client: client,
      );
      expect(entry.url.toString(), 'https://stream.example/live');
      expect(entry.title, 'Live One');
    });

    test(
      'an M3U served as text/plain is recognized by its extension',
      () async {
        final entry = await StationPlaylist.resolve(
          Uri.parse('https://radio.example/listen.m3u'),
          client: _Client((_) => _text('relative/live\n', 'text/plain')),
        );
        expect(entry.url.toString(), 'https://radio.example/relative/live');
      },
    );

    test('an audio stream is accepted without reading its body', () async {
      var listened = false;
      final body = StreamController<List<int>>(onListen: () => listened = true);
      final url = Uri.parse('https://stream.example/live');
      final entry = await StationPlaylist.resolve(
        url,
        client: _Client(
          (_) => http.StreamedResponse(
            body.stream,
            200,
            headers: {'content-type': 'audio/mpeg', 'icy-br': '128,128'},
          ),
        ),
      );
      expect(entry.url, url);
      expect(entry.codec, 'MP3', reason: 'from the Content-Type');
      expect(entry.bitrate, 128, reason: 'from icy-br');
      // The body subscription is cancelled at once; no audio is buffered.
      expect(listened, isTrue);
      expect(body.hasListener, isFalse);
      await body.close();
    });

    test('an HLS link is kept for the player', () async {
      final url = Uri.parse('https://radio.example/live.m3u8');
      final entry = await StationPlaylist.resolve(
        url,
        client: _Client(
          (_) => _text(
            '#EXTM3U\n#EXT-X-VERSION:3\n#EXT-X-STREAM-INF:BANDWIDTH=1\nhi.m3u8\n',
            'application/vnd.apple.mpegurl',
          ),
        ),
      );
      expect(entry.url, url);
    });

    test(
      'errors, empty playlists and oversized playlists are reported',
      () async {
        Future<void> expectFailure(http.StreamedResponse response) =>
            expectLater(
              StationPlaylist.resolve(
                Uri.parse('https://radio.example/a.m3u'),
                client: _Client((_) => response),
              ),
              throwsA(isA<StationLinkException>()),
            );
        await expectFailure(_text('', 'audio/mpeg', status: 404));
        await expectFailure(_text('#EXTM3U\n# nothing\n', 'audio/x-mpegurl'));
        await expectFailure(
          _text(
            'x' * (StationPlaylist.maxPlaylistBytes + 1),
            'audio/x-mpegurl',
          ),
        );
      },
    );

    test('a silent server times out', () async {
      final never = Completer<http.StreamedResponse>();
      await expectLater(
        StationPlaylist.resolve(
          Uri.parse('https://radio.example/a.pls'),
          client: _DelayedClient(never.future),
          timeout: const Duration(milliseconds: 10),
        ),
        throwsA(isA<StationLinkException>()),
      );
    });
  });
}

class _DelayedClient extends http.BaseClient {
  final Future<http.StreamedResponse> response;
  _DelayedClient(this.response);
  @override
  Future<http.StreamedResponse> send(http.BaseRequest request) => response;
}
