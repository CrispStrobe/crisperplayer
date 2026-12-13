import 'package:crisperplayer/providers/providers.dart';
import 'package:crisperplayer/screens/podcasts_screen.dart';
import 'package:crisperplayer/services/db/app_database.dart';
import 'package:crisperplayer/services/library_service.dart';
import 'package:crisperplayer/services/podcast/podcast_service.dart';
import 'package:crisperplayer/services/server/credential_store.dart';
import 'package:drift/native.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  late AppDatabase db;
  late PodcastService service;

  setUp(() {
    db = AppDatabase.forTesting(NativeDatabase.memory());
    service = PodcastService(
      db,
      LibraryService(db, storageDirectory: () async => throw 0),
      privateFeeds: KeychainCredentialStore(backend: MemoryCredentialStorage()),
    );
  });
  tearDown(() => db.close());

  Podcast podcast(String id, String title, {bool private = false}) => Podcast(
    id: id,
    title: title,
    author: 'Host',
    description: 'About $title',
    feedUrl: private ? '' : 'https://$id.example/feed',
    isPrivate: private,
    license: '',
    licenseUrl: '',
    autoDownload: false,
    homepage: '',
    imageUrl: '',
    etag: '',
    lastModified: '',
    addedAtMs: 1,
  );

  PodcastEpisode episode(String id, String title, {String? bookId}) =>
      PodcastEpisode(
        id: id,
        podcastId: 'p1',
        episodeKey: 'guid:$id',
        title: title,
        enclosureUrl: 'https://cdn.example/$id.mp3',
        mimeType: 'audio/mpeg',
        publishedAtMs: DateTime(2026, 12, 1, 12).millisecondsSinceEpoch,
        durationMs: const Duration(minutes: 75).inMilliseconds,
        description: '',
        feedOrder: 0,
        bookId: bookId,
        firstSeenAtMs: 1,
        chaptersUrl: '',
        transcriptUrl: '',
        transcriptType: '',
        transcriptLanguage: '',
      );

  Widget app(Widget home, {List<Podcast> podcasts = const []}) => ProviderScope(
    overrides: [
      podcastServiceProvider.overrideWithValue(service),
      podcastsProvider.overrideWith((ref) => Stream.value(podcasts)),
      podcastEpisodesProvider.overrideWith(
        (ref, id) => Stream.value([
          episode('e1', 'Fresh episode'),
          episode('e2', 'Kept episode', bookId: 'b1'),
        ]),
      ),
    ],
    child: MaterialApp(home: home),
  );

  testWidgets('empty list explains feeds; invalid links are refused', (
    tester,
  ) async {
    await tester.pumpWidget(app(const PodcastsScreen()));
    await tester.pumpAndSettle();
    expect(find.textContaining('RSS feed link'), findsOneWidget);

    expect(find.text('Find podcasts'), findsOneWidget);
    await tester.tap(find.byTooltip('Subscribe by feed link'));
    await tester.pumpAndSettle();
    await tester.enterText(find.byType(TextField), 'ftp://feed.example/rss');
    await tester.tap(find.widgetWithText(FilledButton, 'Subscribe'));
    await tester.runAsync(() => Future<void>.delayed(Duration.zero));
    await tester.pumpAndSettle();
    expect(
      find.textContaining('full http:// or https:// link'),
      findsOneWidget,
    );

    // Private feeds hide the link while it is typed.
    await tester.tap(find.text('Private feed'));
    await tester.pumpAndSettle();
    expect(
      tester.widget<TextField>(find.byType(TextField)).obscureText,
      isTrue,
    );
  });

  testWidgets('lists podcasts and episodes with download and play actions', (
    tester,
  ) async {
    await tester.pumpWidget(
      app(
        const PodcastsScreen(),
        podcasts: [
          podcast('p1', 'Alpha Show'),
          podcast('p2', 'Members', private: true),
        ],
      ),
    );
    await tester.pumpAndSettle();
    expect(find.text('Alpha Show'), findsOneWidget);
    expect(find.text('Host · private feed'), findsOneWidget);

    await tester.pumpWidget(
      app(
        const PodcastScreen(podcastId: 'p1'),
        podcasts: [podcast('p1', 'Alpha Show')],
      ),
    );
    await tester.pumpAndSettle();
    expect(find.text('About Alpha Show'), findsOneWidget);
    expect(find.text('2026-12-01 · 1 h 15 min'), findsOneWidget);
    expect(find.text('2026-12-01 · 1 h 15 min · downloaded'), findsOneWidget);
    expect(find.byTooltip('Download'), findsOneWidget);
    expect(find.byTooltip('Play'), findsOneWidget);
  });
}
