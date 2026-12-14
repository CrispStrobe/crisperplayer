import '../services/transcription/passage_search_service.dart';
import '../services/transcription/speech_models.dart';
import '../services/transcription/transcription_service.dart';
import '../services/sync/folder_progress_service.dart';
import '../services/sync/plex_progress_service.dart';
import '../services/sync/server_progress_service.dart';
import '../services/sync/play_reporting.dart';
import '../services/read_aloud/read_aloud_service.dart';
import '../services/server/remote_library_service.dart';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_riverpod/legacy.dart';

import '../services/db/app_database.dart';
import '../services/library_service.dart';
import '../services/bookmark_service.dart';
import '../services/history_service.dart';
import '../services/settings_service.dart';
import '../services/audio/playback_service.dart';
import '../services/share_intake_service.dart';
import '../services/radio/radio_catalogue.dart';
import '../services/radio/radio_directory.dart';
import '../services/catalog/librivox.dart';
import '../services/podcast/podcast_directory.dart';
import '../services/podcast/podcast_service.dart';
import '../services/server/credential_store.dart';
import '../services/radio/radio_service.dart';
import 'package:package_info_plus/package_info_plus.dart';

final appDatabaseProvider = Provider<AppDatabase>((ref) {
  final db = AppDatabase();
  ref.onDispose(() => db.close());
  return db;
});

final libraryServiceProvider = Provider<LibraryService>((ref) {
  final db = ref.watch(appDatabaseProvider);
  return LibraryService(db);
});

final bookmarkServiceProvider = Provider<BookmarkService>((ref) {
  final db = ref.watch(appDatabaseProvider);
  return BookmarkService(db);
});

final historyServiceProvider = Provider<HistoryService>((ref) {
  final db = ref.watch(appDatabaseProvider);
  return HistoryService(db);
});

// settings is overridden in main with real prefs
final settingsProvider = ChangeNotifierProvider<SettingsService>(
  (ref) => throw UnimplementedError('settingsProvider not overridden'),
);

final playbackProvider = Provider<PlaybackService>((ref) {
  final db = ref.watch(appDatabaseProvider);
  final lib = ref.watch(libraryServiceProvider);
  final bm = ref.watch(bookmarkServiceProvider);
  final hist = ref.watch(historyServiceProvider);
  final svc = PlaybackService(
    db: db,
    library: lib,
    bookmarks: bm,
    history: hist,
    settings: ref.read(settingsProvider),
  );
  ref.onDispose(() => svc.dispose());
  return svc;
});

final radioServiceProvider = Provider<RadioService>(
  (ref) => RadioService(ref.watch(appDatabaseProvider)),
);

/// Podcast subscriptions. main() overrides it with the app's credential
/// backend so private feed links share the configured secure store.
final podcastServiceProvider = Provider<PodcastService>(
  (ref) => PodcastService(
    ref.watch(appDatabaseProvider),
    ref.watch(libraryServiceProvider),
    privateFeeds: KeychainCredentialStore(key: PodcastService.privateFeedsKey),
  ),
);

/// Where the listener's own Podcast Index key is kept (secure storage).
final podcastIndexCredentialStoreProvider = Provider<ServerCredentialStore>(
  (ref) => KeychainCredentialStore(key: PodcastIndexCredentials.storageKey),
);

/// Podcast search: Apple (no key) and Podcast Index (listener's key).
final podcastDirectoryProvider = Provider<PodcastDirectory>((ref) {
  final store = ref.watch(podcastIndexCredentialStoreProvider);
  return PodcastDirectory(
    credentials: () => PodcastIndexCredentials.load(store),
  );
});

/// Whether station logos may be loaded from the stations' own servers.
final stationLogosProvider = Provider<bool>(
  (ref) => ref.watch(settingsProvider.select((s) => s.showStationLogos)),
);

/// The LibriVox catalog client (paced, cached) and its one-time importer.
final libriVoxClientProvider = Provider<LibriVoxClient>(
  (ref) => LibriVoxClient(
    userAgentResolver: () async =>
        'CrisperPlayer/${(await PackageInfo.fromPlatform()).version}',
  ),
);

final libriVoxImporterProvider = Provider<LibriVoxImporter>(
  (ref) => LibriVoxImporter(
    ref.watch(appDatabaseProvider),
    ref.watch(libraryServiceProvider),
    ref.watch(libriVoxClientProvider),
  ),
);

/// The bundled offline station snapshot; searching it sends nothing.
final radioCatalogueProvider = Provider<RadioCatalogue>(
  (ref) => RadioCatalogue(),
);

/// The community station directory. The User-Agent names the app and its
/// version, as the directory asks; it carries nothing about the listener.
final radioDirectoryProvider = Provider<RadioDirectory>(
  (ref) => RadioDirectory(
    userAgent: () async =>
        'CrisperPlayer/${(await PackageInfo.fromPlatform()).version}',
  ),
);

final shareIntakeProvider = Provider<ShareIntakeService>((ref) {
  final lib = ref.watch(libraryServiceProvider);
  final svc = ShareIntakeService(library: lib);
  ref.onDispose(() => svc.dispose());
  return svc;
});

// UI state
final selectedBookIdProvider = StateProvider<String?>((_) => null);

final libraryBooksProvider = StreamProvider<List<Book>>((ref) {
  final db = ref.watch(appDatabaseProvider);
  return db.watchAllBooks();
});

final bookProvider = StreamProvider.family<Book?, String>((ref, id) {
  final db = ref.watch(appDatabaseProvider);
  return db.watchBook(id);
});

final tracksProvider = StreamProvider.family<List<BookTrack>, String>((
  ref,
  bookId,
) {
  final db = ref.watch(appDatabaseProvider);
  return db.watchTracks(bookId);
});

final chaptersProvider = StreamProvider.family<List<Chapter>, String>((
  ref,
  bookId,
) {
  final db = ref.watch(appDatabaseProvider);
  return db.watchChapters(bookId);
});

final bookmarksProvider = StreamProvider.family<List<Bookmark>, String>((
  ref,
  bookId,
) {
  final db = ref.watch(appDatabaseProvider);
  return db.watchBookmarks(bookId);
});

final historyProvider = StreamProvider<List<ListeningHistoryData>>((ref) {
  final db = ref.watch(appDatabaseProvider);
  return db.watchHistory();
});

final remoteLibraryProvider = ChangeNotifierProvider<RemoteLibraryService>((
  ref,
) {
  return RemoteLibraryService(ref.watch(libraryServiceProvider));
});

final playReportingProvider = ChangeNotifierProvider<PlayReportingService>((
  ref,
) {
  final service = PlayReportingService(
    ref.watch(remoteLibraryProvider).library,
    ref.watch(remoteLibraryProvider),
  );
  ref.onDispose(() => service.shutdown());
  return service;
});

/// Models for the recognizer in the phone apps; null on a computer.
final speechModelsProvider = Provider<SpeechModels?>((ref) {
  final models = SpeechModels.forPhone();
  if (models != null) ref.onDispose(models.dispose);
  return models;
});

/// Text-embedding models in the phone apps; null on a computer.
final embeddingModelsProvider = Provider<SpeechModels?>((ref) {
  final models = SpeechModels.forPhone('embedding-models');
  if (models != null) ref.onDispose(models.dispose);
  return models;
});

final transcriptionProvider = ChangeNotifierProvider<TranscriptionService>((
  ref,
) {
  final settings = ref.watch(settingsProvider);
  return TranscriptionService(
    db: ref.watch(appDatabaseProvider),
    setup: () => settings.transcriberSetup,
    models: ref.watch(speechModelsProvider),
  );
});

final passageSearchProvider = ChangeNotifierProvider<PassageSearchService>((
  ref,
) {
  final settings = ref.watch(settingsProvider);
  return PassageSearchService(
    db: ref.watch(appDatabaseProvider),
    setup: () => settings.embedderSetup,
    storeDir: ref.watch(libraryServiceProvider).storageDirectory,
    models: ref.watch(embeddingModelsProvider),
  );
});

final readAloudProvider = ChangeNotifierProvider<ReadAloudService>((ref) {
  final service = ReadAloudService(
    storageDirectory: ref.watch(libraryServiceProvider).storageDirectory,
  );
  ref.onDispose(service.stop);
  return service;
});

final jellyfinProgressProvider = ChangeNotifierProvider<ServerProgressService>((
  ref,
) {
  final service = ServerProgressService(
    ref.watch(remoteLibraryProvider).library,
    ref.watch(remoteLibraryProvider),
    isBookOpen: (id) => ref.read(playbackProvider).currentBookId == id,
    kind: 'jellyfin',
  );
  ref.onDispose(() => service.shutdown());
  return service;
});

final absProgressProvider = ChangeNotifierProvider<ServerProgressService>((
  ref,
) {
  final service = ServerProgressService(
    ref.watch(remoteLibraryProvider).library,
    ref.watch(remoteLibraryProvider),
    isBookOpen: (id) => ref.read(playbackProvider).currentBookId == id,
  );
  ref.onDispose(() => service.shutdown());
  return service;
});

final plexProgressProvider = ChangeNotifierProvider<PlexProgressService>((ref) {
  final service = PlexProgressService(
    ref.watch(remoteLibraryProvider).library,
    ref.watch(remoteLibraryProvider),
    isBookOpen: (id) => ref.read(playbackProvider).currentBookId == id,
  );
  ref.onDispose(() => service.shutdown());
  return service;
});

final folderProgressProvider = ChangeNotifierProvider<FolderProgressService>((
  ref,
) {
  final remote = ref.watch(remoteLibraryProvider);
  final service = FolderProgressService(
    remote.library,
    remote,
    isBookOpen: (id) => ref.read(playbackProvider).currentBookId == id,
  );
  ref.onDispose(() => service.shutdown());
  return service;
});
