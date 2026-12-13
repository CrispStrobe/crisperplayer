import 'dart:async';
import 'dart:convert';

import 'package:crisperplayer/providers/providers.dart';
import 'package:crisperplayer/screens/radio_screen.dart';
import 'package:crisperplayer/screens/radio_search_screen.dart';
import 'package:crisperplayer/services/db/app_database.dart';
import 'package:crisperplayer/services/radio/radio_directory.dart';
import 'package:crisperplayer/services/radio/radio_service.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;

import 'support/playback_harness.dart';

/// Shaped like a real `/json/stations/search` answer (fields trimmed).
final _fixture = jsonEncode([
  {
    'stationuuid': '9617a958-0601-11e8-ae97-52543be04c81',
    'name': '  Jazz   Classics ',
    'url': 'http://jazz.example/listen.pls',
    'url_resolved': 'https://jazz.example/stream',
    'homepage': 'https://jazz.example/',
    'tags': 'jazz,classic jazz, bebop ,,swing',
    'countrycode': 'us',
    'language': 'english',
    'codec': 'MP3',
    'bitrate': 128,
    'hls': 0,
  },
  {
    // Duplicate row: kept once.
    'stationuuid': '9617a958-0601-11e8-ae97-52543be04c81',
    'name': 'Jazz Classics',
    'url_resolved': 'https://jazz.example/stream',
  },
  {
    'stationuuid': 'b2a1c3d4-0000-4000-8000-000000000002',
    'name': 'Plain HTTP Talk',
    'url_resolved': '',
    'url': 'http://talk.example:8000/;',
    'homepage': 'javascript:alert(1)',
    'codec': 'UNKNOWN',
    'bitrate': 0,
    'hls': 1,
  },
  {
    'stationuuid': 'c0000000-0000-4000-8000-000000000003',
    'name': 'No stream',
    'url': 'rtsp://bad.example/x',
  },
  {
    'stationuuid': 'd0000000-0000-4000-8000-000000000004',
    'name': 'Credentials',
    'url_resolved': 'https://user:pw@secret.example/live',
  },
  'not a station',
]);

class _Server extends http.BaseClient {
  final http.StreamedResponse Function(http.BaseRequest) handler;
  _Server(this.handler);
  final requests = <http.BaseRequest>[];
  @override
  Future<http.StreamedResponse> send(http.BaseRequest request) async {
    requests.add(request);
    return handler(request);
  }
}

http.StreamedResponse _json(String body, {int status = 200}) =>
    http.StreamedResponse(Stream.value(utf8.encode(body)), status);

void main() {
  group('RadioDirectory', () {
    test('parses, filters and deduplicates directory rows', () async {
      final server = _Server((_) => _json(_fixture));
      final directory = RadioDirectory(
        client: server,
        discoverServers: () async => ['de1.api.radio-browser.info'],
        userAgent: () => 'CrisperPlayer/9.9',
      );
      final stations = await directory.search('jazz');
      expect(stations.map((s) => s.name), ['Jazz Classics', 'Plain HTTP Talk']);
      final jazz = stations.first;
      expect(jazz.streamUrl.toString(), 'https://jazz.example/stream');
      expect(jazz.tags, ['jazz', 'classic jazz', 'bebop', 'swing']);
      expect(jazz.countryCode, 'US');
      expect(jazz.format, 'MP3 128 kbps');
      final talk = stations.last;
      expect(talk.streamUrl.toString(), 'http://talk.example:8000/;');
      expect(talk.homepage, isEmpty, reason: 'only http(s) homepages');
      expect(talk.format, isEmpty);
      expect(talk.hls, isTrue);

      final request = server.requests.single;
      expect(request.url.host, 'de1.api.radio-browser.info');
      expect(request.url.scheme, 'https');
      expect(request.url.path, '/json/stations/search');
      expect(request.url.queryParameters, {
        'name': 'jazz',
        'hidebroken': 'true',
        'order': 'clickcount',
        'reverse': 'true',
        'limit': '50',
        'offset': '0',
      });
      expect(request.headers['User-Agent'], 'CrisperPlayer/9.9');
    });

    test('field, paging and https filters map to query parameters', () async {
      final server = _Server((_) => _json('[]'));
      final directory = RadioDirectory(
        client: server,
        discoverServers: () async => ['a.api.radio-browser.info'],
      );
      await directory.search(
        ' de ',
        field: DirectoryField.countryCode,
        offset: 50,
        httpsOnly: true,
      );
      await directory.search('jazz', field: DirectoryField.tag);
      await directory.search('german', field: DirectoryField.language);
      expect(
        server.requests[0].url.queryParameters,
        containsPair('countrycode', 'DE'),
      );
      expect(
        server.requests[0].url.queryParameters,
        containsPair('offset', '50'),
      );
      expect(
        server.requests[0].url.queryParameters,
        containsPair('is_https', 'true'),
      );
      expect(
        server.requests[1].url.queryParameters,
        containsPair('tag', 'jazz'),
      );
      expect(
        server.requests[2].url.queryParameters,
        containsPair('language', 'german'),
      );
      expect(await directory.search('   '), isEmpty);
      expect(
        server.requests,
        hasLength(3),
        reason: 'blank search sends nothing',
      );
    });

    test('fails over between servers and caches answers', () async {
      var now = DateTime(2026);
      final server = _Server(
        (request) => request.url.host == 'down.api.radio-browser.info'
            ? _json('busy', status: 503)
            : _json(_fixture),
      );
      final directory = RadioDirectory(
        client: server,
        discoverServers: () async => [
          'down.api.radio-browser.info',
          'up.api.radio-browser.info',
        ],
        now: () => now,
      );
      expect(await directory.search('jazz'), hasLength(2));
      expect(server.requests.map((r) => r.url.host), [
        'down.api.radio-browser.info',
        'up.api.radio-browser.info',
      ]);
      await directory.search('jazz');
      expect(server.requests, hasLength(2), reason: 'served from cache');
      now = now.add(const Duration(minutes: 11));
      await directory.search('jazz');
      expect(server.requests, hasLength(4), reason: 'cache expired');
    });

    test('reports unreachable, unreadable and oversized answers', () async {
      Future<void> expectFailure(http.StreamedResponse Function() answer) =>
          expectLater(
            RadioDirectory(
              client: _Server((_) => answer()),
              discoverServers: () async => ['x.api.radio-browser.info'],
            ).search('jazz'),
            throwsA(isA<RadioDirectoryException>()),
          );
      await expectFailure(() => _json('nope', status: 500));
      await expectFailure(() => _json('{"not": "a list"}'));
      await expectFailure(() => _json('<html>'));
      await expectFailure(
        () => _json('[${' ' * (RadioDirectory.maxResponseBytes + 1)}]'),
      );
      await expectLater(
        RadioDirectory(
          client: _Server((_) => _json('[]')),
          discoverServers: () async => ['x.api.radio-browser.info'],
        ).search('x' * 101),
        throwsA(isA<RadioDirectoryException>()),
      );
    });

    test('click counting is best effort and validates the id', () async {
      final server = _Server((_) => _json('busy', status: 503));
      final directory = RadioDirectory(
        client: server,
        discoverServers: () async => ['x.api.radio-browser.info'],
      );
      await directory.countClick('9617a958-0601-11e8-ae97-52543be04c81');
      expect(
        server.requests.single.url.path,
        '/json/url/9617a958-0601-11e8-ae97-52543be04c81',
      );
      await directory.countClick('../../json/stats');
      expect(server.requests, hasLength(1));
    });
  });

  testWidgets('search results can be added and tried', (tester) async {
    final h = PlaybackHarness();
    await tester.runAsync(h.init);
    final radio = RadioService(h.db);
    final server = _Server(
      (request) => request.url.path.startsWith('/json/url/')
          ? _json('{"ok": true}')
          : _json(_fixture),
    );
    final directory = RadioDirectory(
      client: server,
      discoverServers: () async => ['x.api.radio-browser.info'],
    );
    // Drift's watch streams need real time; the test publishes the list.
    final stationList = StreamController<List<RadioStation>>.broadcast();
    addTearDown(stationList.close);
    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          playbackProvider.overrideWithValue(h.playback),
          radioServiceProvider.overrideWithValue(radio),
          radioDirectoryProvider.overrideWithValue(directory),
          radioStationsProvider.overrideWith((ref) => stationList.stream),
        ],
        child: const MaterialApp(home: RadioSearchScreen()),
      ),
    );
    await tester.pumpAndSettle();
    expect(find.textContaining('IP address are sent'), findsOneWidget);

    await tester.enterText(
      find.byKey(const ValueKey('directory-query')),
      'jazz',
    );
    await tester.runAsync(() async {
      await tester.tap(find.text('Search'));
      await Future<void>.delayed(const Duration(milliseconds: 20));
    });
    await tester.pumpAndSettle();
    expect(find.text('Jazz Classics'), findsOneWidget);
    expect(find.textContaining('not encrypted'), findsOneWidget);
    expect(find.textContaining('radio-browser.info'), findsOneWidget);

    await tester.runAsync(() async {
      await tester.tap(find.byTooltip('Add to your stations').first);
      await Future<void>.delayed(const Duration(milliseconds: 20));
    });
    await tester.pumpAndSettle();
    final saved = (await tester.runAsync(radio.stations))!;
    stationList.add(saved);
    await tester.pumpAndSettle();
    expect(saved.single.name, 'Jazz Classics');
    expect(saved.single.streamUrl, 'https://jazz.example/stream');
    expect(saved.single.homepage, 'https://jazz.example/');
    expect(find.byTooltip('In your stations'), findsOneWidget);

    await tester.runAsync(() async {
      await tester.tap(find.text('Plain HTTP Talk'));
      await h.flush();
      await Future<void>.delayed(const Duration(milliseconds: 20));
    });
    expect(h.playback.currentStation?.name, 'Plain HTTP Talk');
    expect(h.backend.liveUrl.toString(), 'http://talk.example:8000/;');
    expect(
      server.requests.map((r) => r.url.path),
      contains('/json/url/b2a1c3d4-0000-4000-8000-000000000002'),
    );
    // Trying a station does not save it.
    expect(await tester.runAsync(radio.stations), hasLength(1));

    await tester.pumpWidget(const SizedBox.shrink());
    await tester.runAsync(h.dispose);
  });
}
