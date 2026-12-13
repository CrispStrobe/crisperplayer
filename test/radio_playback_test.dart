import 'package:crisperplayer/models/playback_state.dart';
import 'package:crisperplayer/services/db/app_database.dart';
import 'package:crisperplayer/services/radio/radio_service.dart';
import 'package:drift/native.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';

import 'support/playback_harness.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  late PlaybackHarness h;
  late RadioService radio;
  late RadioStation station;
  final url = Uri.parse('https://radio.example/live');

  /// Lets zero-delay reconnect timers fire and their commands finish.
  Future<void> settle() async {
    await Future<void>.delayed(const Duration(milliseconds: 5));
    await h.flush();
  }

  setUp(() async {
    h = PlaybackHarness();
    await h.init();
    await h.book('book', [60, 60]);
    radio = RadioService(h.db, now: () => h.clock);
    station = await radio.save(name: 'Test FM', streamUrl: url);
    h.playback.liveRetryDelays = const [Duration.zero, Duration.zero];
  });
  tearDown(() => h.dispose());

  test('a station replaces a book and records nothing for it', () async {
    h.settings.playbackSpeed = 1.5;
    await h.playback.loadBook('book');
    await h.playback.play();
    h.backend.move(const Duration(seconds: 30));
    await h.flush();
    final sessions = (await h.db.historyFor('book')).length;
    final bookmarks = (await h.db.bookmarksFor('book')).length;

    await h.playback.playStation(station);
    expect(h.playback.isLive, isTrue);
    expect(h.playback.currentStation?.id, station.id);
    expect(h.playback.currentBookId, isNull);
    expect(h.backend.liveUrl, url);
    expect(h.backend.playing, isTrue);
    expect(h.backend.speed, 1.0, reason: 'live radio plays at broadcast tempo');
    expect(h.playback.state.status, PlaybackStatus.playing);
    expect((await h.db.getBook('book'))!.lastPositionMs, 30000);

    // Live audio advances without touching the book or its history.
    h.backend.move(const Duration(minutes: 5));
    await h.flush();
    expect((await h.db.getBook('book'))!.lastPositionMs, 30000);
    expect(await h.db.historyFor('book'), hasLength(sessions));
    expect(await h.db.bookmarksFor('book'), hasLength(bookmarks));
    expect((await radio.station(station.id))!.lastPlayedAtMs, isNotNull);

    // Speed changes do not apply to a live stream.
    await h.playback.setSpeed(2.0);
    expect(h.backend.speed, 1.0);

    await h.playback.loadBook('book');
    expect(h.playback.isLive, isFalse);
    expect(h.playback.currentStation, isNull);
    expect(h.backend.position, const Duration(seconds: 30));
    expect(h.backend.speed, 1.5);
  });

  test('pausing releases the stream and play rejoins the broadcast', () async {
    await h.playback.playStation(station);
    expect(h.backend.liveLoads, 1);
    await h.playback.pause();
    expect(h.backend.playing, isFalse);
    expect(h.playback.state.status, PlaybackStatus.paused);
    expect(h.playback.isLive, isTrue);

    await h.playback.play();
    expect(h.backend.liveLoads, 2, reason: 'resume reconnects to live');
    expect(h.backend.playing, isTrue);
  });

  test(
    'a stream stuck in buffering shows playing once audio advances',
    () async {
      await h.playback.playStation(station);
      h.backend.buffer();
      await h.flush();
      expect(h.playback.state.status, PlaybackStatus.loading);

      // The native player still says "buffering", but audio is being heard.
      h.backend.move(const Duration(seconds: 1));
      h.clock = h.clock.add(const Duration(seconds: 1));
      h.backend.move(const Duration(seconds: 2));
      await h.flush();
      expect(h.playback.state.status, PlaybackStatus.playing);
      h.backend.buffer();
      await h.flush();
      expect(h.playback.state.status, PlaybackStatus.playing);

      // A real stall: no progress for longer than the window.
      h.clock = h.clock.add(const Duration(seconds: 5));
      h.backend.buffer();
      await h.flush();
      expect(h.playback.state.status, PlaybackStatus.loading);
    },
  );

  test('a dropped stream reconnects, then gives up honestly', () async {
    await h.playback.playStation(station);
    h.backend.drop();
    expect(h.playback.isReconnecting, isTrue);
    expect(h.playback.state.status, PlaybackStatus.loading);
    await settle();
    expect(h.backend.liveLoads, 2);
    expect(h.backend.playing, isTrue);
    expect(h.playback.isReconnecting, isFalse);
    expect(h.playback.state.status, PlaybackStatus.playing);

    h.backend.failLive = true;
    h.backend.drop();
    await settle();
    expect(h.backend.liveLoads, 3);
    expect(h.playback.state.status, PlaybackStatus.error);
    expect(h.playback.state.error, contains('could not be reached'));
    expect(h.playback.isReconnecting, isFalse);

    // The listener can try again by hand.
    h.backend.failLive = false;
    await h.playback.play();
    expect(h.backend.playing, isTrue);
    expect(h.playback.state.status, PlaybackStatus.playing);
  });

  test('a stream that played for a while earns fresh reconnects', () async {
    await h.playback.playStation(station);
    for (var i = 0; i < 4; i++) {
      h.clock = h.clock.add(const Duration(minutes: 1));
      h.backend.drop();
      await settle();
      expect(h.backend.playing, isTrue, reason: 'drop $i');
      h.backend.ready();
    }
    expect(h.backend.liveLoads, 5);
  });

  test('a drop after the listener paused does not reconnect', () async {
    await h.playback.playStation(station);
    await h.playback.pause();
    h.backend.drop();
    await settle();
    expect(h.backend.liveLoads, 1);
    expect(h.playback.isReconnecting, isFalse);
  });

  test('station titles are published as now playing', () async {
    await h.playback.playStation(station);
    expect(h.playback.liveTitle, isNull);
    h.backend.title('Artist – Song');
    expect(h.playback.liveTitle, 'Artist – Song');
    h.backend.title(null);
    expect(h.playback.liveTitle, isNull);
  });

  test('the sleep timer stops a station; boundary modes are refused', () async {
    await h.playback.playStation(station);
    expect(
      () => h.playback.setSleepTimer(Duration.zero, endOfChapter: true),
      throwsStateError,
    );
    h.playback.setSleepTimer(const Duration(minutes: 1));
    h.clock = h.clock.add(const Duration(minutes: 2));
    await h.playback.handleAppLifecycleState(AppLifecycleState.resumed);
    await h.flush();
    expect(h.backend.playing, isFalse);
    expect(h.playback.state.status, PlaybackStatus.paused);
    h.playback.cancelSleepTimer();
  });

  test('closing the radio clears the station', () async {
    await h.playback.playStation(station);
    await h.playback.stopStation();
    expect(h.playback.isLive, isFalse);
    expect(h.backend.playing, isFalse);
    expect(h.playback.state.status, PlaybackStatus.idle);
  });

  test('a backend without live streams refuses honestly', () async {
    h.backend.supportsLiveStreams = false;
    expect(h.playback.supportsLiveStreams, isFalse);
    await expectLater(
      h.playback.playStation(station),
      throwsA(isA<UnsupportedError>()),
    );
    expect(h.playback.isLive, isFalse);
  });

  group('stations', () {
    test('duplicates merge and playlists import in order', () async {
      final again = await radio.save(name: 'Other', streamUrl: url);
      expect(again.id, station.id);
      final imported = await radio.importPlaylist('''
#EXTM3U
#EXTINF:-1,Two
https://two.example/live
#EXTINF:-1,Test FM again
https://radio.example/live
''');
      expect(imported.map((s) => s.name), ['Two', 'Test FM']);
      expect(await radio.stations(), hasLength(2));
      expect(
        RadioService.exportM3u(await radio.stations()),
        contains('#EXTINF:-1,Two\nhttps://two.example/live\n'),
      );
    });

    test('favorites sort first and survive a metadata backup', () async {
      final other = await radio.save(
        name: 'Other',
        streamUrl: Uri.parse('http://other.example:8000/;'),
        favorite: false,
      );
      await radio.setFavorite(station.id, false);
      await radio.setFavorite(other.id, true);
      expect((await radio.stations()).first.id, other.id);

      final backup = await h.db.exportAllJson();
      final restored = AppDatabase.forTesting(NativeDatabase.memory());
      try {
        await restored.importAllJson(backup);
        final stations = await RadioService(restored).stations();
        expect(stations.map((s) => s.name), ['Other', 'Test FM']);
        expect(stations.first.streamUrl, 'http://other.example:8000/;');
        expect(stations.first.favorite, isTrue);

        final hostile = Map<String, dynamic>.of(backup)
          ..['radioStations'] = [
            {
              ...(backup['radioStations'] as List).first as Map,
              'streamUrl': 'https://user:pw@radio.example/live',
            },
          ];
        await expectLater(
          restored.importAllJson(hostile),
          throwsA(isA<FormatException>()),
        );
      } finally {
        await restored.close();
      }
    });
  });
}
