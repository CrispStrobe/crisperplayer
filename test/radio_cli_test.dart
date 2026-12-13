import 'dart:convert';
import 'dart:io';

import 'package:crisperplayer/cli/control_client.dart';
import 'package:crisperplayer/services/desktop_control_service.dart';
import 'package:crisperplayer/services/podcast/podcast_service.dart';
import 'package:crisperplayer/services/radio/radio_catalogue.dart';
import 'package:crisperplayer/services/radio/radio_directory.dart';
import 'package:crisperplayer/services/radio/radio_service.dart';
import 'package:crisperplayer/services/server/credential_store.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;

import 'support/playback_harness.dart';

class _Http extends http.BaseClient {
  final requests = <Uri>[];
  @override
  Future<http.StreamedResponse> send(http.BaseRequest request) async {
    requests.add(request.url);
    final directory = request.url.host.endsWith('radio-browser.info');
    if (request.url.path.endsWith('.xml')) {
      return http.StreamedResponse(
        Stream.value(
          utf8.encode(
            '<rss version="2.0"><channel><title>Feed ${request.url.host}</title>'
            '<item><title>Ep 1</title><guid>1</guid>'
            '<enclosure url="https://cdn.example/1.mp3" type="audio/mpeg"/>'
            '</item></channel></rss>',
          ),
        ),
        200,
        headers: {'content-type': 'application/rss+xml'},
      );
    }
    final body = directory
        ? jsonEncode([
            {
              'stationuuid': '9617a958-0601-11e8-ae97-52543be04c81',
              'name': 'Directory Jazz',
              'url_resolved': 'https://jazz.example/live',
              'tags': 'jazz',
              'countrycode': 'us',
              'codec': 'AAC',
              'bitrate': 96,
            },
          ])
        : '[playlist]\nFile1=https://pls.example/stream\nTitle1=PLS Station\n';
    return http.StreamedResponse(
      Stream.value(utf8.encode(body)),
      200,
      headers: {
        'content-type': directory ? 'application/json' : 'audio/x-scpls',
      },
    );
  }
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  // Exercise real loopback HTTP rather than Flutter's network stub.
  HttpOverrides.global = null;
  late PlaybackHarness h;
  late DesktopControlService server;
  late ControlClient client;
  late _Http web;

  setUp(() async {
    h = PlaybackHarness();
    await h.init();
    web = _Http();
    final descriptor = File('${h.root.path}/cli.json');
    server = DesktopControlService(
      library: h.library,
      playback: h.playback,
      descriptor: descriptor,
      radio: RadioService(h.db, client: web),
      directory: RadioDirectory(
        client: web,
        discoverServers: () async => ['x.api.radio-browser.info'],
      ),
      catalogue: RadioCatalogue(
        load: () => File(RadioCatalogue.asset).readAsBytes(),
      ),
      podcasts: PodcastService(
        h.db,
        h.library,
        privateFeeds: KeychainCredentialStore(
          backend: MemoryCredentialStorage(),
        ),
        clientFactory: () => web,
      ),
    );
    await server.start();
    client = ControlClient(descriptor);
  });
  tearDown(() async {
    await server.dispose();
    await h.dispose();
  });

  test('stations are managed and played through the CLI', () async {
    final imported =
        await client.command('radio-import', {
              'text':
                  '#EXTM3U\n#EXTINF:-1,Zeta\nhttps://zeta.example/live\n'
                  '#EXTINF:-1,Alpha\nhttp://alpha.example:8000/;\n',
            })
            as List;
    expect(imported.map((s) => (s as Map)['name']), ['Zeta', 'Alpha']);

    final added =
        await client.command('radio-add', {
              'link': 'https://radio.example/listen.pls',
              'favorite': false,
            })
            as Map;
    expect(added['name'], 'PLS Station');
    expect(added['streamUrl'], 'https://pls.example/stream');
    expect(added['favorite'], isFalse);

    final zeta = (imported.first as Map)['id'] as String;
    await client.command('radio-rename', {
      'stationId': zeta,
      'name': 'Zeta FM',
    });
    await client.command('radio-favorite', {
      'stationId': added['id'],
      'favorite': true,
    });
    final list = await client.command('radio-list', {}) as List;
    expect(list.map((s) => (s as Map)['name']), [
      'Alpha',
      'PLS Station',
      'Zeta FM',
    ]);

    final status =
        await client.command('radio-play', {'stationId': zeta}) as Map;
    expect(status['status'], 'playing');
    expect((status['station'] as Map)['name'], 'Zeta FM');
    expect(status['bookId'], isNull);
    expect(h.backend.liveUrl, Uri.parse('https://zeta.example/live'));

    h.backend.title('Live Song');
    final now = await client.command('status', {}) as Map;
    expect((now['station'] as Map)['nowPlaying'], 'Live Song');

    // Duration sleep timers work for stations; boundary modes do not.
    final sleeping = await client.command('sleep', {'seconds': 600}) as Map;
    expect(sleeping['sleepRemainingMs'], greaterThan(0));
    await expectLater(
      client.command('sleep', {'seconds': 0, 'endOfChapter': true}),
      throwsA(anything),
    );
    await client.command('sleep', {'cancel': true});

    final m3u = await client.command('radio-export', {}) as Map;
    expect(m3u['m3u'], startsWith('#EXTM3U\n'));
    expect(m3u['m3u'], contains('https://pls.example/stream'));

    await client.command('radio-delete', {'stationId': zeta});
    expect(h.playback.isLive, isFalse, reason: 'deleting stops the station');
    expect(await client.command('radio-list', {}), hasLength(2));
    await expectLater(
      client.command('radio-play', {'stationId': zeta}),
      throwsA(anything),
    );
  });

  test('search uses the offline catalogue unless --online', () async {
    final results =
        await client.command('radio-search', {'query': 'jazz', 'field': 'tag'})
            as List;
    expect(results, hasLength(50));
    expect(web.requests, isEmpty, reason: 'offline search sends nothing');
  });

  test('directory search goes through the injected directory', () async {
    final results =
        await client.command('radio-search', {
              'query': 'jazz',
              'field': 'tag',
              'httpsOnly': true,
              'online': true,
            })
            as List;
    expect(results.single, containsPair('name', 'Directory Jazz'));
    expect(results.single, containsPair('format', 'AAC 96 kbps'));
    final request = web.requests.single;
    expect(request.queryParameters['tag'], 'jazz');
    expect(request.queryParameters['is_https'], 'true');
    await expectLater(
      client.command('radio-search', {'query': 'x', 'field': 'genre'}),
      throwsA(anything),
    );
    await expectLater(
      client.command('radio-add', {'link': 'ftp://bad.example/x'}),
      throwsA(anything),
    );
  });

  test('podcast commands never print a private feed link', () async {
    final public =
        await client.command('podcast-subscribe', {
              'link': 'https://show.example/feed.xml',
            })
            as Map;
    expect(public['title'], 'Feed show.example');
    await client.command('podcast-subscribe', {
      'link': 'https://members.example/token-SECRET.xml',
      'private': true,
    });
    final list = await client.command('podcasts', {}) as List;
    expect(list, hasLength(2));
    expect(jsonEncode(list), isNot(contains('SECRET')));
    expect(jsonEncode(list), contains('https://show.example/feed.xml'));

    final refreshed = await client.command('podcast-refresh', {}) as List;
    expect(refreshed, hasLength(2));
    expect(jsonEncode(refreshed), isNot(contains('SECRET')));

    expect(
      await client.command('podcast-auto', {
        'podcastId': public['id'],
        'on': true,
      }),
      containsPair('autoDownload', true),
    );
    final listed = await client.command('podcasts', {}) as List;
    expect(
      listed.firstWhere((p) => p['id'] == public['id']),
      containsPair('autoDownload', true),
    );

    final episodes =
        await client.command('podcast-episodes', {'podcastId': public['id']})
            as List;
    expect(episodes.single, containsPair('title', 'Ep 1'));

    final opml = await client.command('podcast-export-opml', {}) as Map;
    expect(opml['opml'], contains('https://show.example/feed.xml'));
    expect(opml['opml'], isNot(contains('SECRET')));
    final imported =
        await client.command('podcast-import-opml', {'text': opml['opml']})
            as Map;
    expect(imported['alreadySubscribed'], 1);

    await client.command('podcast-unsubscribe', {'podcastId': public['id']});
    expect(await client.command('podcasts', {}), hasLength(1));
    await expectLater(
      client.command('podcast-episodes', {'podcastId': public['id']}),
      throwsA(anything),
    );
  });
}
