import 'package:crisperplayer/services/audio/waveform_service.dart';
import 'dart:io';
import 'package:crisperplayer/main.dart';
import 'package:crisperplayer/providers/providers.dart';
import 'package:crisperplayer/services/audio/playback_service.dart';
import 'package:crisperplayer/services/bookmark_service.dart';
import 'package:crisperplayer/services/db/app_database.dart';
import 'package:crisperplayer/services/history_service.dart';
import 'package:crisperplayer/services/library_service.dart';
import 'package:crisperplayer/services/settings_service.dart';
import 'package:drift/native.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:integration_test/integration_test.dart';
import 'package:just_audio/just_audio.dart';
import 'package:path_provider/path_provider.dart';
import 'package:shared_preferences/shared_preferences.dart';
import '../test/support/audio_fixture.dart';

/// Captures actual production screens with imported, generated test audio.
/// No remote credentials, personal library or copyrighted audiobook is used.
void main() {
  final binding = IntegrationTestWidgetsFlutterBinding.ensureInitialized();
  testWidgets('capture real store screens with isolated sample library', (
    tester,
  ) async {
    final root = await Directory.systemTemp.createTemp('crisper-store-');
    final db = AppDatabase.forTesting(
      NativeDatabase(File('${root.path}/library.sqlite')),
    );
    SharedPreferences.setMockInitialValues({'onboarding_done': true});
    final prefs = await SharedPreferences.getInstance();
    final settings = SettingsService(prefs)..onboardingDone = true;
    final library = LibraryService(db, storageDirectory: () async => root);
    final bookmarks = BookmarkService(db);
    final playback = PlaybackService(
      db: db,
      library: library,
      bookmarks: bookmarks,
      history: HistoryService(db),
      settings: settings,
      audioPlayer: AudioPlayer(handleInterruptions: false),
    );
    final out = Directory(
      '${(await getApplicationDocumentsDirectory()).path}/StoreScreenshots',
    );
    await out.create(recursive: true);
    var captured = 0;
    Future<void> capture(String name) async {
      await tester.pumpAndSettle();
      await tester.pump(const Duration(milliseconds: 250));
      const endpoint = String.fromEnvironment('STORE_SCREENSHOT_URL');
      if (endpoint.isEmpty) {
        await File(
          '${out.path}/$name.png',
        ).writeAsBytes(await binding.takeScreenshot(name));
      } else {
        final base = Uri.parse(endpoint);
        if (base.scheme != 'http' || base.host != '127.0.0.1') {
          throw StateError('Screenshot receiver must be loopback');
        }
        final http = HttpClient();
        try {
          final request = await http.postUrl(base.resolve('/screenshot/$name'));
          final response = await request.close().timeout(
            const Duration(seconds: 45),
          );
          if (response.statusCode != 204) {
            throw StateError('Screenshot capture failed');
          }
          await response.drain<void>();
        } finally {
          http.close(force: true);
        }
      }
      captured++;
    }

    try {
      await playback.init();
      await playback.setVolume(0);
      final sources = <String>[];
      for (final name in [
        '01 Arrival',
        '02 The signal',
        '03 Under the stars',
      ]) {
        final file = await writeTestWav(
          File('${root.path}/$name.wav'),
          seconds: 90,
        );
        sources.add(file.path);
      }
      final first = (await library.importFiles(
        sources,
        title: 'The Quiet Observatory',
        author: 'CrispStrobe',
      ))!;
      await library.editBook(first, {
        'series': 'Night Stories',
        'seriesOrder': 1,
        'collection': 'Evening listening',
      });
      await library.importFiles(
        [sources.first],
        title: 'Letters from the Coast',
        author: 'CrispStrobe',
      );
      await library.importFiles(
        [sources.last],
        title: 'A Walk Beyond the Pines',
        author: 'CrispStrobe',
      );
      final tracks = await db.tracksFor(first);
      await library.updateProgress(
        first,
        tracks.first.filePath,
        const Duration(seconds: 32),
        const Duration(seconds: 32),
        const Duration(seconds: 270),
      );
      await bookmarks.addManual(
        bookId: first,
        filePath: tracks.first.filePath,
        position: const Duration(seconds: 18),
        bookPosition: const Duration(seconds: 18),
        title: 'The first signal',
        note: 'Return to this passage.',
      );
      await _seedStationsAndPodcasts(db);
      await tester.pumpWidget(
        ProviderScope(
          overrides: [
            appDatabaseProvider.overrideWithValue(db),
            settingsProvider.overrideWith((ref) => settings),
            libraryServiceProvider.overrideWithValue(library),
            playbackProvider.overrideWithValue(playback),
          ],
          child: CrisperPlayerApp(settings: settings, prefs: prefs),
        ),
      );
      await capture('01-library');
      await tester.tap(find.byTooltip('Radio'));
      await tester.pumpAndSettle();
      await capture('03-radio');
      await tester.pageBack();
      await tester.pumpAndSettle();
      await tester.tap(find.byTooltip('Podcasts'));
      await tester.pumpAndSettle();
      await capture('04-podcasts');
      await tester.tap(find.text('Night Science Hour').first);
      await tester.pumpAndSettle();
      await capture('05-podcast-episodes');
      await tester.pageBack();
      await tester.pumpAndSettle();
      await tester.pageBack();
      await tester.pumpAndSettle();
      await tester.ensureVisible(find.text('The Quiet Observatory').first);
      await tester.pumpAndSettle();
      await tester.tap(find.text('The Quiet Observatory').first);
      await tester.pumpAndSettle();
      await WaveformService.shared.generate(
        tracks.first.filePath,
        const Duration(seconds: 90),
      );
      await capture('02-player');
      await tester.ensureVisible(find.text('Show all chapters'));
      await tester.tap(find.text('Show all chapters'));
      await tester.pumpAndSettle();
      await capture('06-chapters');
      Navigator.of(tester.element(find.text('Show all chapters'))).pop();
      await tester.pumpAndSettle();
      await tester.tap(find.byTooltip('Bookmarks'));
      await tester.pumpAndSettle();
      await capture('07-bookmarks');
      await tester.pageBack();
      await tester.pumpAndSettle();
      await tester.tap(find.byTooltip('Sleep timer'));
      await tester.pumpAndSettle();
      await capture('08-sleep-timer');
      await tester.pumpWidget(const SizedBox.shrink());
      expect(captured, 8);
    } finally {
      await tester.pumpWidget(const SizedBox.shrink());
      await playback.dispose();
      await db.close();
      await root.delete(recursive: true);
    }
  });
}

/// Fictional stations and podcasts: no real station names, logos, feeds or
/// network requests appear in store pictures.
Future<void> _seedStationsAndPodcasts(AppDatabase db) async {
  final now = DateTime(2026, 12, 20, 19).millisecondsSinceEpoch;
  var order = 0;
  for (final (name, codec, bitrate, tags, hls) in [
    ('Night Owl Jazz', 'AAC', 128, 'jazz,late night', false),
    ('Coastal Classical', 'FLAC', 1000, 'classical', false),
    ('Riverside Talk', 'MP3', 128, 'talk,news', false),
    ('Lowland Folk Radio', 'OPUS', 96, 'folk,acoustic', false),
    ('Morning Bulletin', 'AAC', 64, 'news', true),
  ]) {
    order++;
    await db
        .into(db.radioStations)
        .insert(
          RadioStation(
            id: 'station-$order',
            name: name,
            streamUrl: 'https://stream.example/station-$order',
            homepage: '',
            favorite: true,
            addedAtMs: now - order * 60000,
            lastPlayedAtMs: order == 1 ? now : null,
            codec: codec,
            bitrate: bitrate,
            hls: hls,
            countryCode: '',
            language: '',
            tags: tags,
            logoUrl: '',
            directoryUuid: '',
          ),
        );
  }
  order = 0;
  for (final (id, title, author, about) in [
    (
      'night-science',
      'Night Science Hour',
      'Observatory Hill Media',
      'Astronomy for the late hours: one question about the night sky, '
          'answered slowly.',
    ),
    (
      'kitchen-history',
      'Kitchen Table History',
      'Two Curious Cooks',
      'The stories behind everyday food, told over dinner.',
    ),
    (
      'slow-german',
      'Slow Stories in German',
      'Lernen Leicht',
      'Short stories read slowly for German learners.',
    ),
  ]) {
    order++;
    await db
        .into(db.podcasts)
        .insert(
          Podcast(
            id: id,
            title: title,
            author: author,
            description: about,
            feedUrl: 'https://feeds.example/$id',
            isPrivate: false,
            homepage: '',
            imageUrl: '',
            license: '',
            licenseUrl: '',
            autoDownload: false,
            etag: '',
            lastModified: '',
            addedAtMs: now - order * 3600000,
          ),
        );
  }
  final episodes = [
    ('Why the night sky is dark', 52),
    ('Listening to pulsars', 47),
    ('A year of comet hunting', 61),
    ('The quiet between galaxies', 39),
    ('Telescopes you can build at home', 44),
  ];
  for (var i = 0; i < episodes.length; i++) {
    final (title, minutes) = episodes[i];
    await db
        .into(db.podcastEpisodes)
        .insert(
          PodcastEpisode(
            id: 'ns-$i',
            podcastId: 'night-science',
            episodeKey: 'guid:ns-$i',
            title: title,
            enclosureUrl: 'https://cdn.example/ns-$i.mp3',
            mimeType: 'audio/mpeg',
            publishedAtMs: now - i * 7 * 86400000,
            durationMs: Duration(minutes: minutes).inMilliseconds,
            description: '',
            feedOrder: i,
            firstSeenAtMs: now,
            chaptersUrl: '',
            transcriptUrl: '',
            transcriptType: '',
            transcriptLanguage: '',
          ),
        );
  }
}
