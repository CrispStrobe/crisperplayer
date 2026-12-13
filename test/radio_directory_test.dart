import 'dart:async';
import 'dart:convert';
import 'dart:io';

import 'package:crisperplayer/providers/providers.dart';
import 'package:crisperplayer/screens/radio_screen.dart';
import 'package:crisperplayer/screens/radio_search_screen.dart';
import 'package:crisperplayer/services/db/app_database.dart';
import 'package:crisperplayer/services/radio/radio_catalogue.dart';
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
          stationLogosProvider.overrideWithValue(false),
          radioServiceProvider.overrideWithValue(radio),
          radioDirectoryProvider.overrideWithValue(directory),
          radioCatalogueProvider.overrideWithValue(_catalogue()),
          radioStationsProvider.overrideWith((ref) => stationList.stream),
        ],
        child: const MaterialApp(home: RadioSearchScreen()),
      ),
    );
    // The screen opens by browsing the catalogue, decoded in real time.
    await tester.runAsync(
      () => Future<void>.delayed(const Duration(milliseconds: 100)),
    );
    await tester.pumpAndSettle();
    await tester.tap(find.text('Online directory'));
    await tester.runAsync(
      () => Future<void>.delayed(const Duration(milliseconds: 50)),
    );
    await tester.pumpAndSettle();
    expect(find.textContaining('IP address are sent'), findsOneWidget);
    await tester.tap(find.text('Offline catalogue'));
    await tester.runAsync(
      () => Future<void>.delayed(const Duration(milliseconds: 50)),
    );
    await tester.pumpAndSettle();
    expect(find.text('Offline Jazz'), findsOneWidget, reason: 'browse view');
    await tester.tap(find.text('Online directory'));
    await tester.runAsync(
      () => Future<void>.delayed(const Duration(milliseconds: 50)),
    );
    await tester.pumpAndSettle();
    expect(find.textContaining('IP address are sent'), findsOneWidget);

    // Typing filters after a short pause; no search button.
    await tester.enterText(
      find.byKey(const ValueKey('directory-query')),
      'jazz',
    );
    await tester.pump(const Duration(milliseconds: 700));
    await tester.runAsync(
      () => Future<void>.delayed(const Duration(milliseconds: 20)),
    );
    await tester.pumpAndSettle();
    expect(find.text('Jazz Classics'), findsOneWidget);
    expect(find.byTooltip('Not encrypted (HTTP)'), findsOneWidget);
    expect(
      server.requests.last.url.queryParameters['name'],
      'jazz',
      reason: 'the typed text reaches the directory',
    );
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
      await tester.tap(find.byTooltip('Play Plain HTTP Talk'));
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

  test('the offline catalogue parses, searches and pages locally', () async {
    final catalogue = _catalogue();
    final data = await catalogue.data;
    expect(data.snapshot, '2026-12-13');
    expect(data.stations, hasLength(3), reason: 'the ftp row is dropped');
    expect(
      (await catalogue.search(
        'jazz',
        field: DirectoryField.tag,
      )).map((s) => s.name),
      ['Offline Jazz', 'Plain Jazz'],
    );
    expect(
      await catalogue.search(
        'jazz',
        field: DirectoryField.tag,
        httpsOnly: true,
      ),
      hasLength(1),
    );
    expect(
      (await catalogue.search(
        'de',
        field: DirectoryField.countryCode,
      )).single.name,
      'Deutsche Welle',
    );
    expect(
      (await catalogue.search('JAZZ offline')).single.format,
      'AAC 96 kbps',
    );
    expect(await catalogue.search('jazz', offset: 50), isEmpty);
    expect(
      () => RadioCatalogue.parse(gzip.encode(utf8.encode('#columns\tx\n'))),
      throwsA(isA<RadioDirectoryException>()),
    );
  });

  testWidgets('browsing shows popular stations without typing; chips filter', (
    tester,
  ) async {
    final h = PlaybackHarness();
    await tester.runAsync(h.init);
    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          playbackProvider.overrideWithValue(h.playback),
          stationLogosProvider.overrideWithValue(false),
          radioServiceProvider.overrideWithValue(RadioService(h.db)),
          radioCatalogueProvider.overrideWithValue(_catalogue()),
          radioStationsProvider.overrideWith((ref) => Stream.value(const [])),
        ],
        child: const MaterialApp(home: RadioSearchScreen()),
      ),
    );
    await tester.runAsync(
      () => Future<void>.delayed(const Duration(milliseconds: 100)),
    );
    await tester.pumpAndSettle();
    // Most played first, no query typed.
    expect(find.text('Offline Jazz'), findsOneWidget);
    expect(find.text('Deutsche Welle'), findsOneWidget);
    expect(find.text('Plain Jazz'), findsOneWidget);

    await tester.tap(find.widgetWithText(ChoiceChip, 'news'));
    await tester.runAsync(
      () => Future<void>.delayed(const Duration(milliseconds: 50)),
    );
    await tester.pumpAndSettle();
    expect(find.text('Deutsche Welle'), findsOneWidget);
    expect(find.text('Offline Jazz'), findsNothing);

    await tester.pumpWidget(const SizedBox.shrink());
    await tester.runAsync(h.dispose);
  });

  test(
    'browse filters by exact tag and country; top tags are counted',
    () async {
      final catalogue = _catalogue();
      expect((await catalogue.data).topTags.first, 'jazz');
      expect((await catalogue.browse(tag: 'JAZZ')).map((s) => s.name), [
        'Offline Jazz',
        'Plain Jazz',
      ]);
      expect(
        (await catalogue.browse(tag: 'smooth')).map((s) => s.name),
        isEmpty,
        reason: 'browse matches whole tags',
      );
      expect(
        (await catalogue.browse(countryCode: 'fr')).single.name,
        'Plain Jazz',
      );
      expect((await catalogue.data).countries, containsAll(['US', 'DE', 'FR']));
    },
  );

  test('filters combine text, region, language, quality and sort', () async {
    final c = _catalogue();
    Future<List<String>> names(StationFilter f) async =>
        (await c.query(f)).map((s) => s.name).toList();
    expect(await names(const StationFilter()), [
      'Offline Jazz',
      'Deutsche Welle',
      'Plain Jazz',
    ]);
    // Partial words narrow by name or genre as you type.
    expect(await names(const StationFilter(text: 'jaz')), [
      'Offline Jazz',
      'Plain Jazz',
    ]);
    expect(await names(const StationFilter(text: 'smoo')), ['Offline Jazz']);
    expect(await names(const StationFilter(text: 'welle jazz')), isEmpty);
    expect(await names(const StationFilter(countryCode: 'de')), [
      'Deutsche Welle',
    ]);
    expect(await names(const StationFilter(language: 'French')), [
      'Plain Jazz',
    ]);
    expect(await names(const StationFilter(minBitrate: 96)), [
      'Offline Jazz',
      'Deutsche Welle',
    ]);
    expect(await names(const StationFilter(sort: StationSort.bitrate)), [
      'Deutsche Welle',
      'Offline Jazz',
      'Plain Jazz',
    ]);
    expect(await names(const StationFilter(sort: StationSort.name)), [
      'Deutsche Welle',
      'Offline Jazz',
      'Plain Jazz',
    ]);
    expect(await names(const StationFilter(text: 'jazz', httpsOnly: true)), [
      'Offline Jazz',
    ]);
    final data = await c.data;
    expect(data.languages, isEmpty, reason: 'fewer than 5 stations each');
  });

  test('online filters map to directory parameters', () async {
    final server = _Server((_) => _json('[]'));
    final directory = RadioDirectory(
      client: server,
      discoverServers: () async => ['x.api.radio-browser.info'],
    );
    await directory.query(
      const StationFilter(
        text: 'rock',
        countryCode: 'us',
        language: 'english',
        minBitrate: 192,
        httpsOnly: true,
        sort: StationSort.bitrate,
      ),
    );
    final q = server.requests.single.url.queryParameters;
    expect(q['name'], 'rock');
    expect(q['countrycode'], 'US');
    expect(q['language'], 'english');
    expect(q['bitrateMin'], '192');
    expect(q['is_https'], 'true');
    expect(q['order'], 'bitrate');
    expect(q['reverse'], 'true');
  });

  test('logo addresses are read and kept only over HTTPS', () async {
    const rows = [
      '#snapshot\t2026-12-13',
      '#columns\tuuid\tname\turl\thomepage\ttags\tcountrycode\tlanguage\tcodec\tbitrate\thls\tfavicon',
      'a\tLogo FM\thttps://a.example/live\t\t\tDE\tgerman\tMP3\t128\t\thttps://a.example/logo.png',
      'b\tPlain FM\thttps://b.example/live\t\t\tDE\tgerman\tMP3\t128\t\thttp://b.example/logo.png',
    ];
    final data = RadioCatalogue.parse(
      gzip.encode(utf8.encode(rows.join('\n'))),
    );
    expect(data.stations.map((s) => s.logoUrl), [
      'https://a.example/logo.png',
      '',
    ]);
  });

  test('saving keeps format, quality, region and logo', () async {
    final h = PlaybackHarness();
    await h.init();
    final radio = RadioService(h.db);
    final station = (await _catalogue().query(
      const StationFilter(countryCode: 'DE'),
    )).single;
    final saved = await radio.save(
      name: station.name,
      streamUrl: station.streamUrl,
      details: DirectoryStation(
        uuid: station.uuid,
        name: station.name,
        streamUrl: station.streamUrl,
        countryCode: station.countryCode,
        language: station.language,
        codec: station.codec,
        bitrate: station.bitrate,
        tags: station.tags,
        logoUrl: 'https://dw.example/logo.png',
      ),
    );
    expect(saved.codec, 'MP3');
    expect(saved.bitrate, 128);
    expect(saved.countryCode, 'DE');
    expect(saved.language, 'german');
    expect(saved.tags, 'news');
    expect(saved.logoUrl, 'https://dw.example/logo.png');
    expect(saved.directoryUuid, 'u2');
    // Saving the same stream again does not erase what is known.
    final again = await radio.save(name: 'DW', streamUrl: station.streamUrl);
    expect(again.codec, 'MP3');
    expect((await radio.stations()).single.bitrate, 128);
    await h.dispose();
  });

  test('the bundled catalogue asset is valid', () async {
    final data = RadioCatalogue.parse(
      await File(RadioCatalogue.asset).readAsBytes(),
    );
    expect(data.stations.length, greaterThan(10000));
    expect(data.source, contains('Radio Browser'));
    expect(
      data.stations.map((s) => s.uuid).toSet(),
      hasLength(data.stations.length),
    );
    expect(
      data.stations.where((s) => s.logoUrl.isNotEmpty).length,
      greaterThan(1000),
    );
    expect(data.countries, containsAll(['DE', 'GB', 'US', 'FR', 'TR']));
    expect(data.languages, containsAll(['german', 'english', 'french']));
  });

  testWidgets('offline results play without contacting the directory', (
    tester,
  ) async {
    final h = PlaybackHarness();
    await tester.runAsync(h.init);
    final server = _Server((request) => _json('[]'));
    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          playbackProvider.overrideWithValue(h.playback),
          stationLogosProvider.overrideWithValue(false),
          radioServiceProvider.overrideWithValue(RadioService(h.db)),
          radioDirectoryProvider.overrideWithValue(
            RadioDirectory(
              client: server,
              discoverServers: () async => ['x.api.radio-browser.info'],
            ),
          ),
          radioCatalogueProvider.overrideWithValue(_catalogue()),
          radioStationsProvider.overrideWith((ref) => Stream.value(const [])),
        ],
        child: const MaterialApp(home: RadioSearchScreen()),
      ),
    );
    await tester.runAsync(
      () => Future<void>.delayed(const Duration(milliseconds: 50)),
    );
    await tester.pumpAndSettle();
    expect(find.textContaining('snapshot 2026-12-13'), findsOneWidget);
    await tester.enterText(
      find.byKey(const ValueKey('directory-query')),
      'welle',
    );
    await tester.pump(const Duration(milliseconds: 200));
    await tester.runAsync(
      () => Future<void>.delayed(const Duration(milliseconds: 50)),
    );
    await tester.pumpAndSettle();
    expect(find.text('Offline Jazz'), findsNothing, reason: 'typing filters');
    await tester.runAsync(() async {
      await tester.tap(find.byTooltip('Play Deutsche Welle'));
      await h.flush();
      await Future<void>.delayed(const Duration(milliseconds: 20));
    });
    expect(h.playback.currentStation?.name, 'Deutsche Welle');
    expect(server.requests, isEmpty);

    await tester.pumpWidget(const SizedBox.shrink());
    await tester.runAsync(h.dispose);
  });
}

RadioCatalogue _catalogue() {
  const rows = [
    '#source\tRadio Browser (radio-browser.info)',
    '#snapshot\t2026-12-13',
    '#columns\tuuid\tname\turl\thomepage\ttags\tcountrycode\tlanguage\tcodec\tbitrate\thls',
    'u1\tOffline Jazz\thttps://jazz.example/live\thttps://jazz.example/\tjazz,smooth jazz\tUS\tenglish\tAAC\t96\t',
    'u2\tDeutsche Welle\thttps://dw.example/live\t\tnews\tDE\tgerman\tMP3\t128\t',
    'u3\tPlain Jazz\thttp://plain.example:8000/;\tjavascript:x\tjazz\tFR\tfrench\tMP3\t64\t',
    'u4\tBroken\tftp://x.example/\t\t\t\t\t\t0\t',
  ];
  final bytes = gzip.encode(utf8.encode(rows.join('\n')));
  return RadioCatalogue(load: () async => bytes);
}
