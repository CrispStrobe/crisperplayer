import 'dart:convert';

import 'package:crisperplayer/providers/providers.dart';
import 'package:crisperplayer/screens/podcast_search_screen.dart';
import 'package:crisperplayer/screens/podcasts_screen.dart';
import 'package:crisperplayer/services/podcast/podcast_directory.dart';
import 'package:crisperplayer/services/podcast/podcast_feed.dart';
import 'package:crisperplayer/services/server/credential_store.dart';
import 'package:crypto/crypto.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';

http.Response _json(Object body, {int status = 200}) =>
    http.Response.bytes(utf8.encode(jsonEncode(body)), status);

const _apple = {
  'resultCount': 3,
  'results': [
    {
      'collectionId': 1537934452,
      'collectionName': 'Alles Geschichte',
      'artistName': 'ARD',
      'feedUrl': 'https://feeds.example/geschichte.xml',
      'artworkUrl600': 'https://img.example/600.jpg',
      'genres': ['Geschichte', 'Podcasts'],
      'trackCount': 547,
      'collectionExplicitness': 'notExplicit',
      'collectionViewUrl': 'https://podcasts.apple.com/de/podcast/x/id1',
    },
    {
      // No feed: Apple-exclusive shows cannot be subscribed to.
      'collectionId': 2,
      'collectionName': 'Exclusive',
    },
    {
      'collectionId': 3,
      'collectionName': 'Duplicate feed',
      'feedUrl': 'https://feeds.example/geschichte.xml',
      'artworkUrl600': 'http://img.example/insecure.jpg',
    },
  ],
};

void main() {
  test('Apple search keeps shows with a feed, once, HTTPS art only', () async {
    final requests = <http.Request>[];
    final directory = PodcastDirectory(
      clientFactory: () => MockClient((r) async {
        requests.add(r);
        return _json(_apple);
      }),
      sleep: (_) async {},
    );
    final shows = await directory.searchApple('geschichte', country: 'de');
    expect(shows, hasLength(1));
    final show = shows.single;
    expect(show.title, 'Alles Geschichte');
    expect(show.author, 'ARD');
    expect(show.feedUrl.toString(), 'https://feeds.example/geschichte.xml');
    expect(show.genres, ['Geschichte']);
    expect(show.episodeCount, 547);
    expect(show.source, PodcastSource.apple);
    final q = requests.single.url.queryParameters;
    expect(requests.single.url.host, 'itunes.apple.com');
    expect(q['term'], 'geschichte');
    expect(q['media'], 'podcast');
    expect(q['country'], 'DE');
    // Cached: the same search is not sent again.
    await directory.searchApple('geschichte', country: 'de');
    expect(requests, hasLength(1));
    expect(await directory.searchApple('  '), isEmpty);
  });

  test('Podcast Index needs the listener\'s key and signs requests', () async {
    final requests = <http.Request>[];
    final store = KeychainCredentialStore(backend: MemoryCredentialStorage());
    final now = DateTime.utc(2026, 12, 13, 12);
    final directory = PodcastDirectory(
      clientFactory: () => MockClient((r) async {
        requests.add(r);
        return _json({
          'status': 'true',
          'feeds': [
            {
              'id': 920666,
              'title': 'Podcasting 2.0',
              'url': 'https://feeds.example/pc20.xml',
              'author': 'Podcast Index LLC',
              'artwork': 'https://img.example/pc20.jpg',
              'language': 'en',
              'categories': {'102': 'Technology'},
              'episodeCount': 200,
              'description': 'The show about the namespace.',
            },
            {'id': 2, 'title': 'Dead', 'url': 'https://d.example/', 'dead': 1},
          ],
        });
      }),
      now: () => now,
      sleep: (_) async {},
      credentials: () => PodcastIndexCredentials.load(store),
    );
    await expectLater(
      directory.searchPodcastIndex('pc20'),
      throwsA(isA<PodcastDirectoryException>()),
    );
    expect(requests, isEmpty, reason: 'nothing is sent without a key');

    await const PodcastIndexCredentials('KEY', 'SECRET').save(store);
    final shows = await directory.searchPodcastIndex('pc20');
    expect(shows.single.title, 'Podcasting 2.0');
    expect(shows.single.genres, ['Technology']);
    expect(shows.single.source, PodcastSource.podcastIndex);
    final r = requests.single;
    expect(r.url.path, '/api/1.0/search/byterm');
    expect(r.url.queryParameters['q'], 'pc20');
    final date = '${now.millisecondsSinceEpoch ~/ 1000}';
    expect(r.headers['X-Auth-Key'], 'KEY');
    expect(r.headers['X-Auth-Date'], date);
    expect(
      r.headers['Authorization'],
      sha1.convert(utf8.encode('KEYSECRET$date')).toString(),
    );
    expect(r.headers['User-Agent'], startsWith('CrisperPlayer'));

    // No text: trending, in the listener's language.
    await directory.searchPodcastIndex('', language: 'de');
    expect(requests.last.url.path, '/api/1.0/podcasts/trending');
    expect(requests.last.url.queryParameters['lang'], 'de');
  });

  test('a rejected key is reported plainly', () async {
    final store = KeychainCredentialStore(backend: MemoryCredentialStorage());
    await const PodcastIndexCredentials('k', 's').save(store);
    final directory = PodcastDirectory(
      clientFactory: () => MockClient((_) async => _json({}, status: 401)),
      sleep: (_) async {},
      credentials: () => PodcastIndexCredentials.load(store),
    );
    await expectLater(
      directory.searchPodcastIndex('x'),
      throwsA(
        isA<PodcastDirectoryException>().having(
          (e) => e.message,
          'message',
          contains('API key'),
        ),
      ),
    );
  });

  test('podcast:license is read from the channel', () {
    final channel = PodcastFeed.parse('''<?xml version="1.0"?>
<rss version="2.0" xmlns:podcast="https://podcastindex.org/namespace/1.0">
  <channel>
    <title>Open Show</title>
    <podcast:license url="https://creativecommons.org/licenses/by/4.0/">cc-by-4.0</podcast:license>
  </channel>
</rss>''');
    expect(channel.license, 'cc-by-4.0');
    expect(
      channel.licenseUrl.toString(),
      'https://creativecommons.org/licenses/by/4.0/',
    );
    expect(
      PodcastFeed.parse(
        '<rss version="2.0"><channel><title>T</title></channel></rss>',
      ).license,
      '',
    );
  });

  testWidgets('typing searches Apple; details show the feed', (tester) async {
    final directory = PodcastDirectory(
      clientFactory: () => MockClient((_) async => _json(_apple)),
      sleep: (_) async {},
    );
    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          podcastDirectoryProvider.overrideWithValue(directory),
          podcastIndexCredentialStoreProvider.overrideWithValue(
            KeychainCredentialStore(backend: MemoryCredentialStorage()),
          ),
          podcastsProvider.overrideWith((ref) => Stream.value(const [])),
          stationLogosProvider.overrideWithValue(false),
        ],
        child: const MaterialApp(home: PodcastSearchScreen()),
      ),
    );
    await tester.pumpAndSettle();
    expect(find.textContaining('your free API key'), findsOneWidget);
    await tester.enterText(
      find.byKey(const ValueKey('podcast-query')),
      'geschichte',
    );
    await tester.pump(const Duration(milliseconds: 700));
    await tester.runAsync(
      () => Future<void>.delayed(const Duration(milliseconds: 20)),
    );
    await tester.pumpAndSettle();
    expect(find.text('Alles Geschichte'), findsOneWidget);
    expect(find.text('Exclusive'), findsNothing);
    expect(find.byTooltip('Subscribe to Alles Geschichte'), findsOneWidget);

    await tester.tap(find.text('Alles Geschichte'));
    await tester.pumpAndSettle();
    expect(
      find.textContaining('https://feeds.example/geschichte.xml'),
      findsOneWidget,
    );
    expect(find.text('Apple Podcasts page'), findsOneWidget);
  });
}
