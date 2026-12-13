import 'dart:convert';
import 'dart:io';

import 'package:file_picker/file_picker.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:path_provider/path_provider.dart';
import 'package:share_plus/share_plus.dart';

import '../providers/providers.dart';
import '../services/db/app_database.dart';
import '../services/podcast/podcast_feed.dart';
import '../services/podcast/podcast_service.dart';
import 'podcast_search_screen.dart';

/// "3 new episodes · 2 downloaded · storage limit reached".
String describeRefresh(List<PodcastRefresh> results) {
  final added = results.fold(0, (n, r) => n + r.added);
  final downloaded = results.fold(0, (n, r) => n + r.downloaded);
  final failed = results.fold(0, (n, r) => n + r.downloadFailures);
  return [
    added == 1 ? '1 new episode' : '$added new episodes',
    if (downloaded > 0) '$downloaded downloaded',
    if (failed > 0) '$failed could not be downloaded',
    if (results.any((r) => r.limitReached)) 'storage limit reached',
  ].join(' · ');
}

final podcastsProvider = StreamProvider<List<Podcast>>(
  (ref) => ref.watch(podcastServiceProvider).watchPodcasts(),
);

final podcastEpisodesProvider =
    StreamProvider.family<List<PodcastEpisode>, String>(
      (ref, id) => ref.watch(podcastServiceProvider).watchEpisodes(id),
    );

/// Subscribed RSS feeds. Feeds are fetched only when the listener subscribes
/// or refreshes; nothing polls in the background.
class PodcastsScreen extends ConsumerStatefulWidget {
  const PodcastsScreen({super.key});

  @override
  ConsumerState<PodcastsScreen> createState() => _PodcastsScreenState();
}

class _PodcastsScreenState extends ConsumerState<PodcastsScreen> {
  bool _refreshing = false;

  Future<void> _refreshAll() async {
    final messenger = ScaffoldMessenger.of(context);
    final service = ref.read(podcastServiceProvider);
    setState(() => _refreshing = true);
    final results = <PodcastRefresh>[];
    final failed = <String>[];
    try {
      for (final podcast in await service.podcasts()) {
        try {
          results.add(await service.refresh(podcast.id));
        } catch (_) {
          failed.add(podcast.title);
        }
      }
    } finally {
      if (mounted) setState(() => _refreshing = false);
    }
    messenger.showSnackBar(
      SnackBar(
        content: Text(
          [
            describeRefresh(results),
            if (failed.isNotEmpty) 'not reachable: ${failed.join(', ')}',
          ].join(' · '),
        ),
      ),
    );
  }

  Future<void> _importOpml() async {
    final messenger = ScaffoldMessenger.of(context);
    final service = ref.read(podcastServiceProvider);
    try {
      final files = await FilePicker.pickFiles(
        type: FileType.custom,
        allowedExtensions: ['opml', 'xml'],
      );
      if (files.isEmpty) return;
      final bytes = await files.first.readAsBytes();
      if (bytes.length > PodcastService.maxFeedBytes) {
        throw const PodcastFeedException('The OPML file is too large');
      }
      setState(() => _refreshing = true);
      final result = await service.importOpml(
        utf8.decode(bytes, allowMalformed: true),
      );
      messenger.showSnackBar(
        SnackBar(
          content: Text(
            [
              '${result.subscribed} subscribed',
              if (result.alreadySubscribed > 0)
                '${result.alreadySubscribed} already present',
              if (result.failed.isNotEmpty)
                '${result.failed.length} not reachable',
            ].join(' · '),
          ),
        ),
      );
    } catch (error) {
      messenger.showSnackBar(SnackBar(content: Text('Import failed: $error')));
    } finally {
      if (mounted) setState(() => _refreshing = false);
    }
  }

  Future<void> _exportOpml() async {
    final messenger = ScaffoldMessenger.of(context);
    try {
      final all = await ref.read(podcastServiceProvider).podcasts();
      final public = all.where((p) => !p.isPrivate).toList();
      if (public.isEmpty) {
        messenger.showSnackBar(
          const SnackBar(content: Text('No public subscriptions to export')),
        );
        return;
      }
      final dir = await getTemporaryDirectory();
      final file = File('${dir.path}/crisperplayer-podcasts.opml');
      await file.writeAsString(PodcastService.exportOpml(public));
      await SharePlus.instance.share(
        ShareParams(
          files: [XFile(file.path, mimeType: 'text/x-opml')],
          text: all.length > public.length
              ? 'CrisperPlayer podcasts (private feeds are not included)'
              : 'CrisperPlayer podcasts',
        ),
      );
    } catch (error) {
      messenger.showSnackBar(SnackBar(content: Text('Export failed: $error')));
    }
  }

  @override
  Widget build(BuildContext context) {
    final podcasts = ref.watch(podcastsProvider);
    return Scaffold(
      appBar: AppBar(
        title: const Text('Podcasts'),
        actions: [
          IconButton(
            icon: _refreshing
                ? const SizedBox.square(
                    dimension: 20,
                    child: CircularProgressIndicator(strokeWidth: 2),
                  )
                : const Icon(Icons.refresh),
            tooltip: 'Check all feeds for new episodes',
            onPressed: _refreshing ? null : _refreshAll,
          ),
          IconButton(
            icon: const Icon(Icons.add_link),
            tooltip: 'Subscribe by feed link',
            onPressed: () => _subscribeByLink(context),
          ),
          IconButton(
            icon: const Icon(Icons.local_library),
            tooltip: 'Free audiobooks from LibriVox',
            onPressed: () => context.push('/librivox'),
          ),
          IconButton(
            icon: const Icon(Icons.file_open_outlined),
            tooltip: 'Import OPML',
            onPressed: _refreshing ? null : _importOpml,
          ),
          IconButton(
            icon: const Icon(Icons.ios_share),
            tooltip: 'Export OPML (public feeds)',
            onPressed: _exportOpml,
          ),
        ],
      ),
      floatingActionButton: FloatingActionButton.extended(
        icon: const Icon(Icons.travel_explore),
        label: const Text('Find podcasts'),
        onPressed: () => context.push('/podcasts/find'),
      ),
      body: _body(context, podcasts),
    );
  }

  Future<void> _subscribeByLink(BuildContext context) async {
    final podcast = await showDialog<Podcast>(
      context: context,
      builder: (_) =>
          _SubscribeDialog(service: ref.read(podcastServiceProvider)),
    );
    if (podcast != null && context.mounted) {
      context.push('/podcasts/${podcast.id}');
    }
  }

  Widget _body(BuildContext context, AsyncValue<List<Podcast>> podcasts) =>
      podcasts.when(
        data: (list) => list.isEmpty
            ? const _EmptyPodcasts()
            : ListView.builder(
                padding: const EdgeInsets.only(bottom: 88),
                itemCount: list.length,
                itemBuilder: (context, i) {
                  final podcast = list[i];
                  return ListTile(
                    leading: PodcastArtwork(
                      url: podcast.imageUrl.startsWith('https://')
                          ? podcast.imageUrl
                          : '',
                      title: podcast.title,
                    ),
                    title: Text(podcast.title),
                    subtitle: Text(
                      [
                        if (podcast.author.isNotEmpty) podcast.author,
                        if (podcast.isPrivate) 'private feed',
                        if (podcast.license.isNotEmpty) podcast.license,
                      ].join(' · '),
                    ),
                    onTap: () => context.push('/podcasts/${podcast.id}'),
                  );
                },
              ),
        loading: () => const Center(child: CircularProgressIndicator()),
        error: (error, _) =>
            Center(child: Text('Podcasts unavailable: $error')),
      );
}

class _EmptyPodcasts extends StatelessWidget {
  const _EmptyPodcasts();

  @override
  Widget build(BuildContext context) => Center(
    child: Padding(
      padding: const EdgeInsets.all(32),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(
            Icons.podcasts,
            size: 64,
            color: Theme.of(context).colorScheme.outline,
          ),
          const SizedBox(height: 16),
          const Text(
            'Find podcasts in Apple Podcasts or Podcast Index, or subscribe '
            'with the RSS feed link a podcast publishes. Episodes you '
            'download play offline like any book.',
            textAlign: TextAlign.center,
          ),
        ],
      ),
    ),
  );
}

class _SubscribeDialog extends StatefulWidget {
  final PodcastService service;
  const _SubscribeDialog({required this.service});

  @override
  State<_SubscribeDialog> createState() => _SubscribeDialogState();
}

class _SubscribeDialogState extends State<_SubscribeDialog> {
  final _link = TextEditingController();
  bool _private = false;
  bool _busy = false;
  String? _error;

  @override
  void dispose() {
    _link.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    setState(() {
      _busy = true;
      _error = null;
    });
    try {
      final podcast = await widget.service.subscribe(
        _link.text,
        private: _private,
      );
      if (mounted) Navigator.pop(context, podcast);
    } catch (error) {
      if (mounted) setState(() => _error = '$error');
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  @override
  Widget build(BuildContext context) => AlertDialog(
    title: const Text('Subscribe to a podcast'),
    content: SingleChildScrollView(
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          TextField(
            controller: _link,
            autofocus: true,
            enabled: !_busy,
            keyboardType: TextInputType.url,
            autocorrect: false,
            obscureText: _private,
            decoration: const InputDecoration(
              labelText: 'RSS feed link',
              hintText: 'https://example.org/feed.xml',
            ),
            onSubmitted: (_) => _busy ? null : _submit(),
          ),
          SwitchListTile(
            contentPadding: EdgeInsets.zero,
            value: _private,
            onChanged: _busy ? null : (v) => setState(() => _private = v),
            title: const Text('Private feed'),
            subtitle: const Text(
              'For paid or member feeds. The link is kept in secure storage '
              'and left out of backups.',
            ),
          ),
          if (_error != null)
            Text(
              _error!,
              style: TextStyle(color: Theme.of(context).colorScheme.error),
            ),
        ],
      ),
    ),
    actions: [
      TextButton(
        onPressed: _busy ? null : () => Navigator.pop(context),
        child: const Text('Cancel'),
      ),
      FilledButton(
        onPressed: _busy ? null : _submit,
        child: _busy
            ? const SizedBox.square(
                dimension: 18,
                child: CircularProgressIndicator(strokeWidth: 2),
              )
            : const Text('Subscribe'),
      ),
    ],
  );
}

/// One podcast's episodes, newest first, with offline downloads.
class PodcastScreen extends ConsumerStatefulWidget {
  final String podcastId;
  const PodcastScreen({super.key, required this.podcastId});

  @override
  ConsumerState<PodcastScreen> createState() => _PodcastScreenState();
}

class _PodcastScreenState extends ConsumerState<PodcastScreen> {
  final _progress = <String, double?>{};
  bool _refreshing = false;

  Future<void> _refresh() async {
    final messenger = ScaffoldMessenger.of(context);
    setState(() => _refreshing = true);
    try {
      final result = await ref
          .read(podcastServiceProvider)
          .refresh(widget.podcastId);
      messenger.showSnackBar(
        SnackBar(
          content: Text(
            !result.changed ? 'No changes' : describeRefresh([result]),
          ),
        ),
      );
    } catch (error) {
      messenger.showSnackBar(SnackBar(content: Text('$error')));
    } finally {
      if (mounted) setState(() => _refreshing = false);
    }
  }

  Future<void> _toggleAuto(Podcast podcast) async {
    final messenger = ScaffoldMessenger.of(context);
    final on = !podcast.autoDownload;
    await ref.read(podcastServiceProvider).setAutoDownload(podcast.id, on);
    messenger.showSnackBar(
      SnackBar(
        content: Text(
          on
              ? 'New episodes download when you check for them, up to the '
                    'storage limit in Settings'
              : 'Automatic downloads off',
        ),
      ),
    );
  }

  Future<void> _download(PodcastEpisode episode) async {
    final messenger = ScaffoldMessenger.of(context);
    setState(() => _progress[episode.id] = null);
    try {
      await ref
          .read(podcastServiceProvider)
          .download(
            episode.id,
            onProgress: (received, total) {
              if (!mounted) return;
              setState(
                () => _progress[episode.id] = total == null || total <= 0
                    ? null
                    : received / total,
              );
            },
          );
    } catch (error) {
      messenger.showSnackBar(SnackBar(content: Text('$error')));
    } finally {
      if (mounted) setState(() => _progress.remove(episode.id));
    }
  }

  Future<void> _play(String bookId) async {
    final svc = ref.read(playbackProvider);
    try {
      if (svc.currentBookId != bookId) await svc.loadBook(bookId);
      if (mounted) context.push('/player/$bookId');
    } catch (error) {
      if (mounted) {
        ScaffoldMessenger.of(
          context,
        ).showSnackBar(SnackBar(content: Text('$error')));
      }
    }
  }

  Future<void> _unsubscribe(Podcast podcast) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: Text('Unsubscribe from ${podcast.title}?'),
        content: const Text('Downloaded episodes stay in your library.'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const Text('Cancel'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(context, true),
            child: const Text('Unsubscribe'),
          ),
        ],
      ),
    );
    if (confirmed != true) return;
    await ref.read(podcastServiceProvider).unsubscribe(podcast.id);
    if (mounted) context.pop();
  }

  @override
  Widget build(BuildContext context) {
    final podcast = ref
        .watch(podcastsProvider)
        .value
        ?.where((p) => p.id == widget.podcastId)
        .firstOrNull;
    final episodes = ref.watch(podcastEpisodesProvider(widget.podcastId));
    return Scaffold(
      appBar: AppBar(
        title: Text(podcast?.title ?? 'Podcast'),
        actions: [
          IconButton(
            icon: _refreshing
                ? const SizedBox.square(
                    dimension: 20,
                    child: CircularProgressIndicator(strokeWidth: 2),
                  )
                : const Icon(Icons.refresh),
            tooltip: 'Check for new episodes',
            onPressed: _refreshing ? null : _refresh,
          ),
          if (podcast != null)
            IconButton(
              icon: Icon(
                podcast.autoDownload
                    ? Icons.download_for_offline
                    : Icons.download_for_offline_outlined,
              ),
              tooltip: podcast.autoDownload
                  ? 'Automatic downloads on'
                  : 'Automatic downloads off',
              isSelected: podcast.autoDownload,
              onPressed: () => _toggleAuto(podcast),
            ),
          if (podcast != null)
            IconButton(
              icon: const Icon(Icons.delete_outline),
              tooltip: 'Unsubscribe',
              onPressed: () => _unsubscribe(podcast),
            ),
        ],
      ),
      body: episodes.when(
        data: (list) => ListView.builder(
          itemCount: list.length + 1,
          itemBuilder: (context, i) {
            if (i == 0) {
              return podcast == null || podcast.description.isEmpty
                  ? const SizedBox.shrink()
                  : Padding(
                      padding: const EdgeInsets.fromLTRB(16, 12, 16, 4),
                      child: Text(
                        podcast.description,
                        maxLines: 4,
                        overflow: TextOverflow.ellipsis,
                        style: Theme.of(context).textTheme.bodySmall,
                      ),
                    );
            }
            final episode = list[i - 1];
            final downloading = _progress.containsKey(episode.id);
            return ListTile(
              title: Text(episode.title),
              subtitle: Text(_episodeLine(episode)),
              onTap: episode.bookId == null
                  ? (downloading ? null : () => _download(episode))
                  : () => _play(episode.bookId!),
              trailing: episode.bookId != null
                  ? IconButton(
                      icon: const Icon(Icons.play_arrow),
                      tooltip: 'Play',
                      onPressed: () => _play(episode.bookId!),
                    )
                  : downloading
                  ? SizedBox.square(
                      dimension: 24,
                      child: CircularProgressIndicator(
                        value: _progress[episode.id],
                        strokeWidth: 2.5,
                      ),
                    )
                  : IconButton(
                      icon: const Icon(Icons.download),
                      tooltip: 'Download',
                      onPressed: () => _download(episode),
                    ),
            );
          },
        ),
        loading: () => const Center(child: CircularProgressIndicator()),
        error: (error, _) =>
            Center(child: Text('Episodes unavailable: $error')),
      ),
    );
  }
}

String _episodeLine(PodcastEpisode episode) {
  final parts = <String>[];
  final published = episode.publishedAtMs;
  if (published != null) {
    final d = DateTime.fromMillisecondsSinceEpoch(published).toLocal();
    parts.add(
      '${d.year}-${d.month.toString().padLeft(2, '0')}-'
      '${d.day.toString().padLeft(2, '0')}',
    );
  }
  final ms = episode.durationMs;
  if (ms != null) {
    final minutes = (ms / 60000).round();
    parts.add(
      minutes >= 60 ? '${minutes ~/ 60} h ${minutes % 60} min' : '$minutes min',
    );
  }
  if (episode.bookId != null) parts.add('downloaded');
  return parts.join(' · ');
}
