import 'dart:convert';

import 'package:crisperplayer/services/db/app_database.dart';
import 'package:crisperplayer/services/library_service.dart';
import 'package:crisperplayer/services/podcast/podcast_extras.dart';
import 'package:crisperplayer/services/podcast/podcast_feed.dart';
import 'package:crisperplayer/services/podcast/podcast_service.dart';
import 'package:crisperplayer/services/server/credential_store.dart';
import 'package:crisperplayer/services/transfer/direct_audio_import.dart';
import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';

const _ns =
    'xmlns:itunes="http://www.itunes.com/dtds/podcast-1.0.dtd" '
    'xmlns:podcast="https://podcastindex.org/namespace/1.0"';

String _feed(List<String> items) =>
    '''<?xml version="1.0"?><rss version="2.0" $_ns><channel>
<title>Show</title>${items.join()}</channel></rss>''';

String _item(
  String guid, {
  String extras = '',
  String date = 'Tue, 10 Jun 2025 04:00:00 GMT',
  int length = 1000,
}) =>
    '''<item><title>Episode $guid</title><guid>$guid</guid>
<pubDate>$date</pubDate>
<enclosure url="https://cdn.example/$guid.mp3" length="$length" type="audio/mpeg"/>
$extras</item>''';

const _chapters = '''{"version":"1.2.0","chapters":[
  {"startTime":95.5,"title":"Interview"},
  {"startTime":0,"title":"Intro"},
  {"startTime":30,"title":"Ad","toc":false},
  {"startTime":200,"title":"  Outro  "}
]}''';

const _vtt = '''WEBVTT

1
00:00:00.000 --> 00:00:04.000
<v Alice>Welcome to the show.

2
00:00:04.500 --> 00:00:08.000
<v Bob>Thanks &amp; hello.
''';

class _FakeImport implements DirectAudioImport {
  final LibraryService _library;
  final List<String> urls;
  _FakeImport(this._library, this.urls);

  @override
  Future<String> importUrl(
    String url, {
    String? title,
    void Function(int received, int? total)? onProgress,
    void Function()? onImporting,
  }) async {
    urls.add(url);
    final id = 'book-${urls.length}';
    await _library.db
        .into(_library.db.books)
        .insert(
          BooksCompanion.insert(
            id: id,
            title: title ?? 'x',
            filePathsJson: '["/nonexistent/$id.mp3"]',
            addedAtMs: 1,
          ),
        );
    return id;
  }

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

void main() {
  group('parsers', () {
    test('chapters: sorted, toc:false skipped, titles cleaned', () {
      final c = PodcastExtras.parseChapters(_chapters);
      expect(c.map((x) => x.title), ['Intro', 'Interview', 'Outro']);
      expect(c[1].start, const Duration(milliseconds: 95500));
      expect(PodcastExtras.parseChapters('not json'), isEmpty);
      expect(PodcastExtras.parseChapters('{"chapters": 3}'), isEmpty);
    });

    test('WebVTT voices, entities and lookup by position', () {
      final cues = PodcastExtras.parseTranscript(_vtt, 'text/vtt');
      expect(cues.map((c) => c.speaker), ['Alice', 'Bob']);
      expect(cues[1].text, 'Thanks & hello.');
      expect(PodcastExtras.cueAt(cues, const Duration(seconds: 5)), 1);
      expect(PodcastExtras.cueAt(cues, const Duration(seconds: 2)), 0);
      expect(PodcastExtras.cueAt(const [], Duration.zero), -1);
    });

    test('SRT with comma times, CRLF and "Speaker:" prefixes', () {
      const srt =
          '1\r\n00:01:02,500 --> 00:01:04,000\r\nHost: Hello there.\r\n\r\n'
          '2\r\n01:00:00,000 --> 01:00:02,000\r\nLate line\r\n';
      final cues = PodcastExtras.parseTranscript(srt, 'application/x-subrip');
      expect(cues.first.start, const Duration(minutes: 1, milliseconds: 2500));
      expect(cues.first.speaker, 'Host');
      expect(cues.first.text, 'Hello there.');
      expect(cues.last.start, const Duration(hours: 1));
    });

    test('JSON word segments merge into sentences', () {
      final json = jsonEncode({
        'version': '1.0.0',
        'segments': [
          {'speaker': 'A', 'startTime': 0.0, 'endTime': 0.4, 'body': 'Hello'},
          {'speaker': 'A', 'startTime': 0.4, 'endTime': 0.9, 'body': 'world.'},
          {'speaker': 'A', 'startTime': 1.0, 'endTime': 1.3, 'body': 'Next'},
          {'speaker': 'B', 'startTime': 1.4, 'endTime': 1.8, 'body': 'Hi'},
        ],
      });
      final cues = PodcastExtras.parseTranscript(json, 'application/json');
      expect(cues.map((c) => c.text), ['Hello world.', 'Next', 'Hi']);
      expect(cues.first.end, const Duration(milliseconds: 900));
    });

    test('the feed links chapters and prefers a timed transcript', () {
      final channel = PodcastFeed.parse(
        _feed([
          _item(
            'a',
            extras:
                '<podcast:chapters url="https://show.example/a.json" type="application/json+chapters"/>'
                '<podcast:transcript url="https://show.example/a.html" type="text/html"/>'
                '<podcast:transcript url="https://show.example/a.json" type="application/json"/>'
                '<podcast:transcript url="https://show.example/a.vtt" type="text/vtt" language="de"/>',
          ),
          _item(
            'b',
            extras:
                '<podcast:transcript url="https://show.example/b.html" type="text/html"/>',
          ),
        ]),
      );
      final a = channel.episodes.first;
      expect(a.chapters.toString(), 'https://show.example/a.json');
      expect(a.transcript.toString(), 'https://show.example/a.vtt');
      expect(a.transcriptType, 'text/vtt');
      expect(a.transcriptLanguage, 'de');
      expect(channel.episodes.last.transcript, isNull, reason: 'untimed');
    });
  });

  group('service', () {
    late AppDatabase db;
    late LibraryService library;
    late List<String> downloads;
    late Map<String, http.Response Function()> routes;
    late int limit;
    late PodcastService service;

    setUp(() {
      db = AppDatabase.forTesting(NativeDatabase.memory());
      library = LibraryService(db, storageDirectory: () async => throw 0);
      downloads = [];
      limit = 1 << 30;
      routes = {};
      service = PodcastService(
        db,
        library,
        privateFeeds: KeychainCredentialStore(
          backend: MemoryCredentialStorage(),
        ),
        clientFactory: () => MockClient(
          (r) async =>
              routes[r.url.toString()]?.call() ?? http.Response('', 404),
        ),
        importer: () => _FakeImport(library, downloads),
        autoDownloadLimitBytes: () => limit,
      );
    });
    tearDown(() => db.close());

    http.Response text(String body) =>
        http.Response.bytes(utf8.encode(body), 200);

    test('a download attaches chapters and the transcript', () async {
      routes['https://show.example/feed'] = () => text(
        _feed([
          _item(
            'a',
            extras:
                '<podcast:chapters url="http://show.example/a.json" type="application/json+chapters"/>'
                '<podcast:transcript url="https://show.example/a.vtt" type="text/vtt"/>',
          ),
        ]),
      );
      // http:// chapter links are fetched over https.
      routes['https://show.example/a.json'] = () => text(_chapters);
      routes['https://show.example/a.vtt'] = () => text(_vtt);
      final podcast = await service.subscribe('https://show.example/feed');
      final episode = (await service.episodes(podcast.id)).single;
      final bookId = await service.download(episode.id);
      final chapters = await db.chaptersFor(bookId);
      expect(chapters.map((c) => c.title), ['Intro', 'Interview', 'Outro']);
      expect(chapters[0].endMs, 95500);
      final cues = await service.transcriptFor(bookId);
      expect(cues.map((c) => c.speaker), ['Alice', 'Bob']);
    });

    test('missing auxiliary files leave the episode playable', () async {
      routes['https://show.example/feed'] = () => text(
        _feed([
          _item(
            'a',
            extras:
                '<podcast:chapters url="https://show.example/gone.json" type="application/json+chapters"/>'
                '<podcast:transcript url="https://show.example/bad.vtt" type="text/vtt"/>',
          ),
        ]),
      );
      routes['https://show.example/bad.vtt'] = () => text('garbage');
      final podcast = await service.subscribe('https://show.example/feed');
      final episode = (await service.episodes(podcast.id)).single;
      final bookId = await service.download(episode.id);
      expect(await db.getBook(bookId), isNotNull);
      expect(await service.transcriptFor(bookId), isEmpty);
    });

    test(
      'automatic downloads: only when on, newest first, within limits',
      () async {
        routes['https://show.example/feed'] = () => text(_feed([_item('old')]));
        final podcast = await service.subscribe('https://show.example/feed');
        expect(downloads, isEmpty, reason: 'subscribing never downloads');

        routes['https://show.example/feed'] = () => text(
          _feed([
            for (var i = 1; i <= 5; i++)
              _item('n$i', date: 'Tue, 0$i Jul 2025 04:00:00 GMT'),
            _item('old'),
          ]),
        );
        var result = await service.refresh(podcast.id);
        expect(result.added, 5);
        expect(downloads, isEmpty, reason: 'off by default');

        await service.setAutoDownload(podcast.id, true);
        routes['https://show.example/feed'] = () => text(
          _feed([
            for (var i = 6; i <= 9; i++)
              _item('n$i', date: 'Tue, 0$i Aug 2025 04:00:00 GMT'),
          ]),
        );
        result = await service.refresh(podcast.id);
        expect(result.added, 4);
        expect(result.downloaded, PodcastService.autoDownloadsPerRefresh);
        expect(downloads, [
          'https://cdn.example/n9.mp3',
          'https://cdn.example/n8.mp3',
          'https://cdn.example/n7.mp3',
        ]);

        // A limit below the next episode's size stops downloading.
        limit = 500;
        routes['https://show.example/feed'] = () =>
            text(_feed([_item('n10', date: 'Tue, 01 Sep 2025 04:00:00 GMT')]));
        result = await service.refresh(podcast.id);
        expect(result.limitReached, isTrue);
        expect(result.downloaded, 0);
        expect(downloads, hasLength(3));
      },
    );
  });
}
