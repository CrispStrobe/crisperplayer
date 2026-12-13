import 'dart:async';
import 'dart:convert';

import 'package:drift/drift.dart';
import 'package:http/http.dart' as http;
import 'package:uuid/uuid.dart';
import 'package:xml/xml.dart';

import '../db/app_database.dart';
import '../library_service.dart';
import '../server/credential_store.dart';
import '../transfer/direct_audio_import.dart';
import 'podcast_feed.dart';

/// The outcome of one feed refresh.
class PodcastRefresh {
  final String podcastId;
  final bool changed;
  final int added;
  final int updated;
  final int skipped;
  const PodcastRefresh({
    required this.podcastId,
    required this.changed,
    this.added = 0,
    this.updated = 0,
    this.skipped = 0,
  });
  Map<String, Object?> toJson() => {
    'podcastId': podcastId,
    'changed': changed,
    'added': added,
    'updated': updated,
    'skipped': skipped,
  };
}

/// The outcome of an OPML import: feeds subscribed (new or already present)
/// and feeds that failed, with a reason that never contains the link's query.
class OpmlImport {
  final int subscribed;
  final int alreadySubscribed;
  final Map<String, String> failed;
  const OpmlImport({
    required this.subscribed,
    required this.alreadySubscribed,
    required this.failed,
  });
  Map<String, Object?> toJson() => {
    'subscribed': subscribed,
    'alreadySubscribed': alreadySubscribed,
    'failed': failed,
  };
}

/// Publisher-provided RSS subscriptions with on-demand offline episodes.
///
/// A private feed's locator (which usually embeds an access token) is kept
/// only in secure storage, never in the database, backups, logs or error
/// messages; its episode enclosures are re-read from the feed when needed.
class PodcastService {
  static const maxFeedBytes = 10 * 1024 * 1024;
  static const privateFeedsKey = 'crisperplayer.podcasts.private';

  final AppDatabase db;
  final LibraryService library;
  final ServerCredentialStore privateFeeds;
  final http.Client Function() _newClient;
  final DateTime Function() now;
  final Duration timeout;
  final String userAgent;

  /// Builds the downloader for an episode; tests substitute their own.
  final DirectAudioImport Function()? _importer;
  final _downloads = <String, Future<String>>{};
  final _refreshing = <String, Future<PodcastRefresh>>{};

  PodcastService(
    this.db,
    this.library, {
    required this.privateFeeds,
    http.Client Function()? clientFactory,
    this._importer,
    DateTime Function()? now,
    this.timeout = const Duration(seconds: 30),
    this.userAgent = 'CrisperPlayer',
  }) : _newClient = clientFactory ?? http.Client.new,
       now = now ?? DateTime.now;

  Stream<List<Podcast>> watchPodcasts() =>
      (db.select(db.podcasts)..orderBy([
            (p) => OrderingTerm.asc(p.title.collate(Collate.noCase)),
          ]))
          .watch();

  Future<List<Podcast>> podcasts() => watchPodcasts().first;

  Future<Podcast?> podcast(String id) =>
      (db.select(db.podcasts)..where((p) => p.id.equals(id))).getSingleOrNull();

  /// Newest first by publication date, then feed order.
  Stream<List<PodcastEpisode>> watchEpisodes(String podcastId) =>
      (db.select(db.podcastEpisodes)
            ..where((e) => e.podcastId.equals(podcastId))
            ..orderBy([
              (e) => OrderingTerm(
                expression: e.publishedAtMs,
                mode: OrderingMode.desc,
                nulls: NullsOrder.last,
              ),
              (e) => OrderingTerm.asc(e.feedOrder),
            ]))
          .watch();

  Future<List<PodcastEpisode>> episodes(String podcastId) =>
      watchEpisodes(podcastId).first;

  Future<PodcastEpisode?> episode(String id) => (db.select(
    db.podcastEpisodes,
  )..where((e) => e.id.equals(id))).getSingleOrNull();

  static Uri validateFeedUrl(String input, {required bool private}) {
    final text = input.trim();
    final uri = Uri.tryParse(text);
    if (uri == null ||
        !{'http', 'https'}.contains(uri.scheme) ||
        uri.host.isEmpty) {
      throw const PodcastFeedException(
        'Enter the full http:// or https:// link of the podcast feed',
      );
    }
    if (uri.userInfo.isNotEmpty) {
      throw const PodcastFeedException(
        'Feed links containing a user name or password are not supported',
      );
    }
    if (private && uri.scheme != 'https') {
      throw const PodcastFeedException(
        'A private feed must use https:// so its access token stays encrypted',
      );
    }
    return uri.removeFragment();
  }

  Future<Map<String, String>> _privateMap() async {
    final raw = await privateFeeds.read();
    if (raw == null || raw.isEmpty) return {};
    final decoded = jsonDecode(raw);
    if (decoded is! Map) return {};
    return decoded.map((k, v) => MapEntry('$k', '$v'));
  }

  Future<Uri> _feedUrl(Podcast podcast) async {
    final value = podcast.isPrivate
        ? (await _privateMap())[podcast.id]
        : podcast.feedUrl;
    if (value == null || value.isEmpty) {
      throw const PodcastFeedException(
        'The private feed link is not available on this device. '
        'Subscribe again with the link from the publisher.',
      );
    }
    return Uri.parse(value);
  }

  /// Subscribes to a feed (or returns the existing subscription) and loads
  /// its episodes.
  Future<Podcast> subscribe(String link, {bool private = false}) async {
    final url = validateFeedUrl(link, private: private);
    final existing = private
        ? (await _privateMap()).entries
              .where((e) => e.value == url.toString())
              .firstOrNull
              ?.key
        : (await (db.select(db.podcasts)
                    ..where((p) => p.feedUrl.equals(url.toString())))
                  .getSingleOrNull())
              ?.id;
    if (existing != null) {
      final podcast = await this.podcast(existing);
      if (podcast != null) return podcast;
    }
    final fetched = await _fetch(url, private: private);
    if (fetched == null) {
      throw const PodcastFeedException('The feed sent no content');
    }
    final channel = PodcastFeed.parse(fetched.body, base: fetched.finalUrl);
    final id = const Uuid().v4();
    if (private) {
      final map = await _privateMap();
      map[id] = url.toString();
      await privateFeeds.write(jsonEncode(map));
    }
    await db.transaction(() async {
      await db
          .into(db.podcasts)
          .insert(
            PodcastsCompanion.insert(
              id: id,
              title: channel.title,
              author: Value(channel.author),
              description: Value(channel.description),
              feedUrl: Value(private ? '' : url.toString()),
              isPrivate: Value(private),
              homepage: Value(channel.link?.toString() ?? ''),
              imageUrl: Value(channel.image?.toString() ?? ''),
              license: Value(channel.license),
              licenseUrl: Value(channel.licenseUrl?.toString() ?? ''),
              etag: Value(fetched.etag),
              lastModified: Value(fetched.lastModified),
              lastRefreshedAtMs: Value(now().millisecondsSinceEpoch),
              addedAtMs: now().millisecondsSinceEpoch,
            ),
          );
      await _merge(id, channel, private: private);
    });
    return (await podcast(id))!;
  }

  static const maxOpmlFeeds = 500;

  /// OPML 2.0 with one `rss` outline per public subscription. Private feeds
  /// are never exported: their links are credentials.
  static String exportOpml(Iterable<Podcast> podcasts) {
    final builder = XmlBuilder()
      ..processing('xml', 'version="1.0" encoding="UTF-8"');
    builder.element(
      'opml',
      attributes: {'version': '2.0'},
      nest: () {
        builder.element(
          'head',
          nest: () => builder.element('title', nest: 'CrisperPlayer podcasts'),
        );
        builder.element(
          'body',
          nest: () {
            for (final p in podcasts) {
              if (p.isPrivate || p.feedUrl.isEmpty) continue;
              builder.element(
                'outline',
                attributes: {
                  'type': 'rss',
                  'text': p.title,
                  'title': p.title,
                  'xmlUrl': p.feedUrl,
                  if (p.homepage.isNotEmpty) 'htmlUrl': p.homepage,
                },
              );
            }
          },
        );
      },
    );
    return '${builder.buildDocument().toXmlString(pretty: true)}\n';
  }

  /// Feed links in an OPML document, in order and without duplicates. Nested
  /// category outlines are walked; outlines without `xmlUrl` are ignored.
  static List<String> parseOpml(String text) {
    final XmlDocument document;
    try {
      document = XmlDocument.parse(
        text.startsWith('\uFEFF') ? text.substring(1) : text,
      );
    } on XmlException catch (error) {
      throw PodcastFeedException(
        'The OPML file is not valid XML: ${error.message}',
      );
    }
    if (document.rootElement.name.local != 'opml') {
      throw const PodcastFeedException('This is not an OPML file');
    }
    final links = <String>{};
    for (final outline in document.findAllElements('outline')) {
      final url = (outline.getAttribute('xmlUrl') ?? '').trim();
      if (url.isNotEmpty) links.add(url);
    }
    if (links.length > maxOpmlFeeds) {
      throw const PodcastFeedException(
        'The OPML file lists more than $maxOpmlFeeds feeds',
      );
    }
    return links.toList();
  }

  /// Subscribes to every feed in an OPML document. One failing feed does not
  /// stop the others; existing subscriptions merge without a request.
  Future<OpmlImport> importOpml(String text) async {
    var subscribed = 0;
    var existing = 0;
    final failed = <String, String>{};
    final known = {
      for (final p in await podcasts())
        if (!p.isPrivate) p.feedUrl,
    };
    for (final link in parseOpml(text)) {
      try {
        final url = validateFeedUrl(link, private: false).toString();
        if (known.contains(url)) {
          existing++;
          continue;
        }
        await subscribe(url);
        known.add(url);
        subscribed++;
      } catch (error) {
        final label = Uri.tryParse(link)?.replace(query: '').toString();
        failed[(label ?? link).replaceAll(RegExp(r'\?$'), '')] = '$error';
      }
    }
    return OpmlImport(
      subscribed: subscribed,
      alreadySubscribed: existing,
      failed: failed,
    );
  }

  /// Conditionally refreshes one feed. Concurrent refreshes of the same feed
  /// share one request.
  Future<PodcastRefresh> refresh(String podcastId) => _refreshing[podcastId] ??=
      _refresh(
            podcastId,
          ) // The callback must not return the removed future: whenComplete
          // would then wait on itself.
          .whenComplete(() {
            _refreshing.remove(podcastId);
          });

  Future<List<PodcastRefresh>> refreshAll() async => [
    for (final podcast in await podcasts()) await refresh(podcast.id),
  ];

  Future<PodcastRefresh> _refresh(
    String podcastId, {
    bool conditional = true,
  }) async {
    final podcast = await this.podcast(podcastId);
    if (podcast == null) throw StateError('Podcast not found');
    final url = await _feedUrl(podcast);
    final fetched = await _fetch(
      url,
      private: podcast.isPrivate,
      etag: conditional ? podcast.etag : '',
      lastModified: conditional ? podcast.lastModified : '',
    );
    final stamp = now().millisecondsSinceEpoch;
    if (fetched == null) {
      await (db.update(db.podcasts)..where((p) => p.id.equals(podcastId)))
          .write(PodcastsCompanion(lastRefreshedAtMs: Value(stamp)));
      return PodcastRefresh(podcastId: podcastId, changed: false);
    }
    final channel = PodcastFeed.parse(fetched.body, base: fetched.finalUrl);
    late final (int, int) counts;
    await db.transaction(() async {
      await (db.update(
        db.podcasts,
      )..where((p) => p.id.equals(podcastId))).write(
        PodcastsCompanion(
          title: Value(channel.title),
          author: Value(channel.author),
          description: Value(channel.description),
          homepage: Value(channel.link?.toString() ?? ''),
          imageUrl: Value(channel.image?.toString() ?? ''),
          license: Value(channel.license),
          licenseUrl: Value(channel.licenseUrl?.toString() ?? ''),
          etag: Value(fetched.etag),
          lastModified: Value(fetched.lastModified),
          lastRefreshedAtMs: Value(stamp),
        ),
      );
      counts = await _merge(podcastId, channel, private: podcast.isPrivate);
    });
    return PodcastRefresh(
      podcastId: podcastId,
      changed: true,
      added: counts.$1,
      updated: counts.$2,
      skipped: channel.skippedItems,
    );
  }

  /// Inserts new episodes and updates changed ones. Episodes a publisher
  /// removed from the feed stay, with any downloaded book.
  Future<(int, int)> _merge(
    String podcastId,
    FeedChannel channel, {
    required bool private,
  }) async {
    final existing = {
      for (final e in await (db.select(
        db.podcastEpisodes,
      )..where((e) => e.podcastId.equals(podcastId))).get())
        e.episodeKey: e,
    };
    var added = 0;
    var updated = 0;
    final stamp = now().millisecondsSinceEpoch;
    for (var i = 0; i < channel.episodes.length; i++) {
      final item = channel.episodes[i];
      final enclosure = private ? '' : item.enclosure.toString();
      final values = PodcastEpisodesCompanion(
        title: Value(item.title),
        enclosureUrl: Value(enclosure),
        mimeType: Value(item.mimeType),
        lengthBytes: Value(item.lengthBytes),
        publishedAtMs: Value(item.published?.millisecondsSinceEpoch),
        durationMs: Value(item.duration?.inMilliseconds),
        description: Value(item.description),
        feedOrder: Value(i),
      );
      final known = existing[item.key];
      if (known == null) {
        await db
            .into(db.podcastEpisodes)
            .insert(
              values.copyWith(
                id: Value(const Uuid().v4()),
                podcastId: Value(podcastId),
                episodeKey: Value(item.key),
                firstSeenAtMs: Value(stamp),
              ),
            );
        added++;
      } else if (known.title != item.title ||
          known.enclosureUrl != enclosure ||
          known.publishedAtMs != item.published?.millisecondsSinceEpoch ||
          known.durationMs != item.duration?.inMilliseconds ||
          known.description != item.description ||
          known.feedOrder != i) {
        await (db.update(
          db.podcastEpisodes,
        )..where((e) => e.id.equals(known.id))).write(values);
        updated++;
      }
    }
    return (added, updated);
  }

  /// Downloads an episode as an offline book, or returns the existing book.
  /// Repeated and concurrent requests never download twice.
  Future<String> download(
    String episodeId, {
    void Function(int received, int? total)? onProgress,
  }) => _downloads[episodeId] ??=
      _download(
            episodeId,
            onProgress,
          ) // The callback must not return the removed future: whenComplete
          // would then wait on itself.
          .whenComplete(() {
            _downloads.remove(episodeId);
          });

  Future<String> _download(
    String episodeId,
    void Function(int received, int? total)? onProgress,
  ) async {
    final episode = await this.episode(episodeId);
    if (episode == null) throw StateError('Episode not found');
    if (episode.bookId != null && await db.getBook(episode.bookId!) != null) {
      return episode.bookId!;
    }
    final podcast = (await this.podcast(episode.podcastId))!;
    var enclosure = episode.enclosureUrl;
    if (podcast.isPrivate) {
      // Re-read the private feed for the current, possibly signed, locator.
      final fetched = await _fetch(await _feedUrl(podcast), private: true);
      final channel = fetched == null
          ? null
          : PodcastFeed.parse(fetched.body, base: fetched.finalUrl);
      enclosure =
          channel?.episodes
              .where((e) => e.key == episode.episodeKey)
              .firstOrNull
              ?.enclosure
              .toString() ??
          '';
      if (enclosure.isEmpty) {
        throw const PodcastFeedException(
          'The publisher no longer offers this episode in the feed',
        );
      }
    }
    var url = Uri.parse(enclosure);
    // Offline import accepts encrypted transfers only. Most hosts that still
    // publish http:// enclosures also serve them over https.
    if (url.scheme == 'http') url = url.replace(scheme: 'https');
    final importer =
        _importer?.call() ??
        DirectAudioImport(library, allowCrossOriginRedirects: true);
    final bookId = await importer.importUrl(
      url.toString(),
      title: episode.title,
      onProgress: onProgress,
    );
    await library.editBook(bookId, {'author': podcast.title});
    await (db.update(db.podcastEpisodes)..where((e) => e.id.equals(episodeId)))
        .write(PodcastEpisodesCompanion(bookId: Value(bookId)));
    return bookId;
  }

  /// Removes the subscription and its episode list. Downloaded episodes stay
  /// in the library as ordinary books.
  Future<void> unsubscribe(String podcastId) async {
    final podcast = await this.podcast(podcastId);
    if (podcast == null) return;
    await (db.delete(db.podcasts)..where((p) => p.id.equals(podcastId))).go();
    if (podcast.isPrivate) {
      final map = await _privateMap()
        ..remove(podcastId);
      await privateFeeds.write(jsonEncode(map));
    }
  }

  Future<_Fetched?> _fetch(
    Uri url, {
    required bool private,
    String etag = '',
    String lastModified = '',
  }) async {
    final client = _newClient();
    try {
      final request = http.Request('GET', url)
        ..followRedirects = true
        ..maxRedirects = 5
        ..headers['User-Agent'] = userAgent
        ..headers['Accept'] =
            'application/rss+xml, application/xml;q=0.9, text/xml;q=0.8, */*;q=0.1';
      if (etag.isNotEmpty) request.headers['If-None-Match'] = etag;
      if (lastModified.isNotEmpty) {
        request.headers['If-Modified-Since'] = lastModified;
      }
      final response = await client.send(request).timeout(timeout);
      if (response.statusCode == 304) {
        unawaited(response.stream.listen(null).cancel());
        return null;
      }
      if (response.statusCode != 200) {
        unawaited(response.stream.listen(null).cancel());
        throw PodcastFeedException(
          'The feed answered with HTTP ${response.statusCode}',
        );
      }
      final bytes = <int>[];
      await for (final chunk in response.stream.timeout(timeout)) {
        bytes.addAll(chunk);
        if (bytes.length > maxFeedBytes) {
          throw const PodcastFeedException('The feed is too large');
        }
      }
      final text = utf8.decode(bytes, allowMalformed: true);
      return _Fetched(
        text.startsWith('\uFEFF') ? text.substring(1) : text,
        // The final URL of a private feed is only used to resolve relative
        // links in memory; it is never stored.
        url,
        response.headers['etag'] ?? '',
        response.headers['last-modified'] ?? '',
      );
    } on PodcastFeedException {
      rethrow;
    } on TimeoutException {
      throw const PodcastFeedException('The feed did not answer in time');
    } catch (error) {
      // Platform errors can echo the full request URL, including a private
      // feed's token; describe the failure without it.
      throw PodcastFeedException(
        private
            ? 'The private feed could not be reached'
            : 'The feed could not be reached: $error',
      );
    } finally {
      client.close();
    }
  }
}

class _Fetched {
  final String body;
  final Uri finalUrl;
  final String etag;
  final String lastModified;
  const _Fetched(this.body, this.finalUrl, this.etag, this.lastModified);
}
