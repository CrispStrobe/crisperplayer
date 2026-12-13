import 'dart:convert';

import 'package:crisperplayer/services/db/app_database.dart';
import 'package:crisperplayer/services/library_service.dart';
import 'package:crisperplayer/services/podcast/podcast_feed.dart';
import 'package:crisperplayer/services/podcast/podcast_service.dart';
import 'package:crisperplayer/services/server/credential_store.dart';
import 'package:crisperplayer/services/transfer/direct_audio_import.dart';
import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';

const _itunes = 'xmlns:itunes="http://www.itunes.com/dtds/podcast-1.0.dtd"';

String feed({List<String> items = const [], String title = 'Show'}) =>
    '''<?xml version="1.0" encoding="UTF-8"?>
<rss version="2.0" $_itunes>
<channel>
  <title>$title</title>
  <link>https://show.example/</link>
  <itunes:author>Host Name</itunes:author>
  <itunes:image href="https://show.example/cover.jpg"/>
  <description>About the show</description>
  ${items.join('\n')}
</channel>
</rss>''';

String item(
  String guid,
  String title, {
  String url = '',
  String type = 'audio/mpeg',
  String date = 'Tue, 10 Jun 2025 04:00:00 +0200',
  String duration = '1:02:03',
}) =>
    '''<item>
  <title>$title</title>
  <guid isPermaLink="false">$guid</guid>
  <pubDate>$date</pubDate>
  <itunes:duration>$duration</itunes:duration>
  <enclosure url="${url.isEmpty ? 'https://cdn.example/$guid.mp3' : url}" length="1234" type="$type"/>
</item>''';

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
            filePathsJson: '["/\$id.mp3"]',
            addedAtMs: 1,
          ),
        );
    return id;
  }

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

void main() {
  group('PodcastFeed', () {
    test('parses channel, audio episodes and iTunes fields', () {
      final channel = PodcastFeed.parse(
        feed(
          items: [
            item('a', 'First'),
            item('b', 'Video', type: 'video/mp4'),
            item('c', 'No type', type: '', url: 'https://cdn.example/c.m4a'),
            item('a', 'Duplicate guid'),
            item('d', 'Relative', url: '/d.ogg'),
            item('e', 'Credentials', url: 'https://u:p@cdn.example/e.mp3'),
            '<item><title>No enclosure</title></item>',
          ],
        ),
        base: Uri.parse('https://show.example/feed.xml'),
      );
      expect(channel.title, 'Show');
      expect(channel.author, 'Host Name');
      expect(channel.image, Uri.parse('https://show.example/cover.jpg'));
      expect(channel.episodes.map((e) => e.title), [
        'First',
        'No type',
        'Relative',
      ]);
      expect(channel.skippedItems, 4);
      final first = channel.episodes.first;
      expect(first.key, 'guid:a');
      expect(first.duration, const Duration(hours: 1, minutes: 2, seconds: 3));
      expect(first.published, DateTime.utc(2025, 6, 10, 2));
      expect(first.lengthBytes, 1234);
      expect(
        channel.episodes[2].enclosure,
        Uri.parse('https://show.example/d.ogg'),
      );
    });

    test('rejects documents that are not RSS', () {
      expect(
        () => PodcastFeed.parse('<html><body/></html>'),
        throwsA(isA<PodcastFeedException>()),
      );
      expect(
        () => PodcastFeed.parse('not xml <'),
        throwsA(isA<PodcastFeedException>()),
      );
    });

    test('durations and dates tolerate common variants', () {
      expect(PodcastFeed.parseDuration('3600'), const Duration(hours: 1));
      expect(PodcastFeed.parseDuration('05:30'), const Duration(seconds: 330));
      expect(PodcastFeed.parseDuration('abc'), isNull);
      expect(
        PodcastFeed.parseRfc822('Wed, 02 Oct 2002 13:00:00 GMT'),
        DateTime.utc(2002, 10, 2, 13),
      );
      expect(
        PodcastFeed.parseRfc822('2 Oct 02 08:00 -0500'),
        DateTime.utc(2002, 10, 2, 13),
      );
      expect(PodcastFeed.parseRfc822('garbage'), isNull);
    });
  });

  group('PodcastService', () {
    late AppDatabase db;
    late LibraryService library;
    late MemoryCredentialStorage secure;
    late List<http.Request> requests;
    late String body;
    late int status;
    late Map<String, String> headers;
    late List<String> downloads;
    late PodcastService service;

    setUp(() {
      db = AppDatabase.forTesting(NativeDatabase.memory());
      library = LibraryService(db, storageDirectory: () async => throw 0);
      secure = MemoryCredentialStorage();
      requests = [];
      downloads = [];
      status = 200;
      headers = {'etag': '"v1"'};
      body = feed(items: [item('a', 'First'), item('b', 'Second')]);
      service = PodcastService(
        db,
        library,
        privateFeeds: KeychainCredentialStore(
          key: PodcastService.privateFeedsKey,
          backend: secure,
        ),
        clientFactory: () => MockClient((request) async {
          requests.add(request);
          return http.Response(body, status, headers: headers);
        }),
        importer: () => _FakeImport(library, downloads),
        now: () => DateTime.utc(2026, 12, 13),
      );
    });
    tearDown(() => db.close());

    test(
      'subscribe stores episodes; refresh is conditional and merges',
      () async {
        final podcast = await service.subscribe(
          'https://show.example/feed.xml#x',
        );
        expect(podcast.feedUrl, 'https://show.example/feed.xml');
        expect(podcast.etag, '"v1"');
        expect(podcast.author, 'Host Name');
        expect(await service.episodes(podcast.id), hasLength(2));

        // Subscribing again returns the same podcast without a request.
        final again = await service.subscribe('https://show.example/feed.xml');
        expect(again.id, podcast.id);
        expect(requests, hasLength(1));

        status = 304;
        final unchanged = await service.refresh(podcast.id);
        expect(unchanged.changed, isFalse);
        expect(requests.last.headers['If-None-Match'], '"v1"');

        status = 200;
        headers = {'etag': '"v2"'};
        body = feed(
          items: [
            item('c', 'Third', date: 'Wed, 11 Jun 2025 04:00:00 GMT'),
            item('a', 'First (edited)'),
          ],
        );
        final changed = await service.refresh(podcast.id);
        expect(changed.added, 1);
        expect(changed.updated, 1);
        final episodes = await service.episodes(podcast.id);
        // A removed episode (b) stays; newest first.
        expect(episodes.map((e) => e.title), [
          'Third',
          'First (edited)',
          'Second',
        ]);
        expect((await service.podcast(podcast.id))!.etag, '"v2"');
      },
    );

    test(
      'downloads once, upgrades http enclosures and tags the book',
      () async {
        body = feed(
          items: [item('a', 'First', url: 'http://cdn.example/a.mp3')],
        );
        final podcast = await service.subscribe(
          'https://show.example/feed.xml',
        );
        final episode = (await service.episodes(podcast.id)).single;
        final results = await Future.wait([
          service.download(episode.id),
          service.download(episode.id),
        ]);
        expect(results.toSet(), {'book-1'});
        expect(downloads, ['https://cdn.example/a.mp3']);
        expect((await service.episode(episode.id))!.bookId, 'book-1');
        expect((await db.getBook('book-1'))!.author, 'Show');
        expect(await service.download(episode.id), 'book-1');
        expect(downloads, hasLength(1));

        // Unsubscribing keeps the downloaded book.
        await service.unsubscribe(podcast.id);
        expect(await service.podcasts(), isEmpty);
        expect(await db.getBook('book-1'), isNotNull);
      },
    );

    test('a private feed keeps its link and enclosures out of the database '
        'and backups', () async {
      const secret = 'https://members.example/feed/token-SECRET123';
      body = feed(
        items: [item('a', 'Bonus', url: 'https://cdn.example/a.mp3?sig=S1')],
      );
      final podcast = await service.subscribe(secret, private: true);
      expect(podcast.feedUrl, isEmpty);
      expect(podcast.isPrivate, isTrue);
      final episode = (await service.episodes(podcast.id)).single;
      expect(episode.enclosureUrl, isEmpty);
      expect(
        await secure.read(PodcastService.privateFeedsKey),
        contains(secret),
      );

      final backup = jsonEncode(await db.exportAllJson());
      expect(backup, isNot(contains('SECRET123')));
      expect(backup, isNot(contains('Bonus')));

      // Downloads re-read the feed for the current signed enclosure.
      body = feed(
        items: [item('a', 'Bonus', url: 'https://cdn.example/a.mp3?sig=S2')],
      );
      await service.download(episode.id);
      expect(downloads.single, 'https://cdn.example/a.mp3?sig=S2');
      expect(requests.last.url.toString(), secret);

      // Errors never echo the token.
      status = 500;
      await expectLater(
        service.refresh(podcast.id),
        throwsA(
          isA<PodcastFeedException>().having(
            (e) => '$e',
            'message',
            isNot(contains('SECRET123')),
          ),
        ),
      );

      await service.unsubscribe(podcast.id);
      expect(
        await secure.read(PodcastService.privateFeedsKey),
        isNot(contains('SECRET123')),
      );
    });

    test(
      'GUIDs are scoped per feed; missing GUIDs use the enclosure',
      () async {
        body = feed(items: [item('shared', 'One')]);
        final a = await service.subscribe('https://a.example/feed.xml');
        body = feed(
          items: [
            item('shared', 'Other show'),
            [
              '<item><title>No guid</title>',
              '<enclosure url="https://cdn.example/n.mp3" type="audio/mpeg"/>',
              '</item>',
            ].join(),
          ],
        );
        final b = await service.subscribe('https://b.example/feed.xml');
        expect((await service.episodes(a.id)).single.title, 'One');
        final episodes = await service.episodes(b.id);
        expect(episodes.map((e) => e.episodeKey).toSet(), {
          'guid:shared',
          'url:https://cdn.example/n.mp3',
        });
        // Refreshing again with the same content adds nothing.
        final again = await service.refresh(b.id);
        expect(again.added, 0);
        expect(again.updated, 0);
        expect(await service.episodes(b.id), hasLength(2));
      },
    );

    test(
      'OPML round trip: public only, duplicates merge, failures isolated',
      () async {
        await service.subscribe('https://show.example/feed.xml');
        await service.subscribe(
          'https://members.example/token-SECRET.xml',
          private: true,
        );
        final opml = PodcastService.exportOpml(await service.podcasts());
        expect(opml, contains('xmlUrl="https://show.example/feed.xml"'));
        expect(opml, isNot(contains('SECRET')));
        expect(PodcastService.parseOpml(opml), [
          'https://show.example/feed.xml',
        ]);

        final before = requests.length;
        final result = await service.importOpml('''<?xml version="1.0"?>
<opml version="2.0"><head/><body>
  <outline text="News">
    <outline type="rss" text="A" xmlUrl="https://show.example/feed.xml"/>
    <outline type="rss" text="B" xmlUrl="https://other.example/rss"/>
    <outline type="rss" text="B again" xmlUrl="https://other.example/rss"/>
  </outline>
  <outline type="rss" text="Bad" xmlUrl="ftp://bad.example/rss?key=K"/>
  <outline text="no feed"/>
</body></opml>''');
        expect(result.subscribed, 1);
        expect(result.alreadySubscribed, 1);
        expect(result.failed.keys.single, 'ftp://bad.example/rss');
        expect(requests.length - before, 1, reason: 'only the new feed');
        expect(await service.podcasts(), hasLength(3));

        expect(
          () => PodcastService.parseOpml('<rss/>'),
          throwsA(isA<PodcastFeedException>()),
        );
      },
    );

    test('private feeds require https and links are validated', () async {
      await expectLater(
        service.subscribe('http://members.example/feed', private: true),
        throwsA(isA<PodcastFeedException>()),
      );
      for (final bad in ['ftp://x.example/f', 'https://u:p@x.example/f', 'x']) {
        await expectLater(
          service.subscribe(bad),
          throwsA(isA<PodcastFeedException>()),
        );
      }
      expect(requests, isEmpty);
    });

    test('backup round trip restores public podcasts and episodes', () async {
      final podcast = await service.subscribe('https://show.example/feed.xml');
      final episode = (await service.episodes(podcast.id)).first;
      await service.download(episode.id);
      final data =
          jsonDecode(jsonEncode(await db.exportAllJson()))
              as Map<String, dynamic>;
      final restored = AppDatabase.forTesting(NativeDatabase.memory());
      addTearDown(restored.close);
      await restored.importAllJson(data);
      final rows = await restored.select(restored.podcasts).get();
      expect(rows.single.feedUrl, 'https://show.example/feed.xml');
      expect(rows.single.etag, isEmpty, reason: 'refetch fully after restore');
      final restoredEpisodes = await restored
          .select(restored.podcastEpisodes)
          .get();
      expect(restoredEpisodes, hasLength(2));
      expect(
        restoredEpisodes.where((e) => e.bookId != null),
        hasLength(1),
        reason: 'the downloaded book is in the backup too',
      );

      final bad = Map<String, dynamic>.of(data)
        ..['podcasts'] = [
          {...(data['podcasts'] as List).single as Map, 'feedUrl': 'file:///x'},
        ];
      await expectLater(
        AppDatabase.forTesting(NativeDatabase.memory()).importAllJson(bad),
        throwsFormatException,
      );
    });
  });
}
