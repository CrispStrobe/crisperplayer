import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:url_launcher/url_launcher.dart';

import '../providers/providers.dart';
import '../services/podcast/podcast_directory.dart';
import '../services/server/credential_store.dart';
import 'podcasts_screen.dart';

/// Find shows in Apple Podcasts (no account needed) or, with the listener's
/// own key, Podcast Index; subscribe to the publisher's RSS feed.
class PodcastSearchScreen extends ConsumerStatefulWidget {
  const PodcastSearchScreen({super.key});
  @override
  ConsumerState<PodcastSearchScreen> createState() =>
      _PodcastSearchScreenState();
}

class _PodcastSearchScreenState extends ConsumerState<PodcastSearchScreen> {
  final _query = TextEditingController();
  Timer? _debounce;
  PodcastSource _source = PodcastSource.apple;
  bool _hasIndexKey = false;
  String _country =
      WidgetsBinding.instance.platformDispatcher.locale.countryCode ?? 'US';
  List<DirectoryPodcast>? _results;
  bool _busy = false;
  String? _error;
  int _generation = 0;

  static const _countries = [
    'US', 'GB', 'DE', 'AT', 'CH', 'FR', 'ES', 'IT', 'NL', 'SE', 'TR', //
    'CA', 'AU', 'IE', 'PL', 'PT', 'BR', 'MX', 'JP', 'IN',
  ];

  @override
  void initState() {
    super.initState();
    if (!_countries.contains(_country)) _country = 'US';
    _checkKey();
  }

  Future<void> _checkKey() async {
    final creds = await PodcastIndexCredentials.load(
      ref.read(podcastIndexCredentialStoreProvider),
    );
    if (mounted) setState(() => _hasIndexKey = creds != null);
  }

  @override
  void dispose() {
    _debounce?.cancel();
    _query.dispose();
    super.dispose();
  }

  void _typed(String _) {
    _debounce?.cancel();
    _debounce = Timer(const Duration(milliseconds: 600), _search);
  }

  Future<void> _search() async {
    final text = _query.text.trim();
    final trending = _source == PodcastSource.podcastIndex && text.isEmpty;
    if (text.isEmpty && !trending) {
      setState(() {
        _results = null;
        _error = null;
      });
      return;
    }
    final generation = ++_generation;
    setState(() {
      _busy = true;
      _error = null;
    });
    try {
      final directory = ref.read(podcastDirectoryProvider);
      final results = _source == PodcastSource.apple
          ? await directory.searchApple(text, country: _country)
          : await directory.searchPodcastIndex(
              text,
              language: WidgetsBinding
                  .instance
                  .platformDispatcher
                  .locale
                  .languageCode,
            );
      if (!mounted || generation != _generation) return;
      setState(() {
        _results = results;
        _busy = false;
      });
    } catch (error) {
      if (!mounted || generation != _generation) return;
      setState(() {
        _busy = false;
        _error = '$error';
      });
    }
  }

  Future<void> _editKey() async {
    final saved = await showDialog<bool>(
      context: context,
      builder: (_) =>
          _IndexKeyDialog(store: ref.read(podcastIndexCredentialStoreProvider)),
    );
    if (saved == null) return;
    await _checkKey();
    if (!mounted) return;
    setState(() {
      _source = _hasIndexKey ? PodcastSource.podcastIndex : PodcastSource.apple;
    });
    _search();
  }

  Future<void> _subscribe(DirectoryPodcast show) async {
    final messenger = ScaffoldMessenger.of(context);
    final router = GoRouter.of(context);
    try {
      final podcast = await ref
          .read(podcastServiceProvider)
          .subscribe(show.feedUrl.toString());
      if (!mounted) return;
      router.push('/podcasts/${podcast.id}');
    } catch (error) {
      messenger.showSnackBar(
        SnackBar(content: Text('Could not subscribe: $error')),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final subscribed = {
      for (final p in ref.watch(podcastsProvider).value ?? const [])
        if (p.feedUrl.isNotEmpty) p.feedUrl,
    };
    final results = _results;
    final cs = Theme.of(context).colorScheme;
    return Scaffold(
      appBar: AppBar(
        title: const Text('Find podcasts'),
        actions: [
          IconButton(
            tooltip: 'Podcast Index API key',
            icon: const Icon(Icons.key_outlined),
            onPressed: _editKey,
          ),
        ],
      ),
      body: Column(
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 8, 16, 0),
            child: SegmentedButton<PodcastSource>(
              key: const ValueKey('podcast-source'),
              segments: [
                const ButtonSegment(
                  value: PodcastSource.apple,
                  label: Text('Apple Podcasts'),
                ),
                ButtonSegment(
                  value: PodcastSource.podcastIndex,
                  label: const Text('Podcast Index'),
                  enabled: _hasIndexKey,
                ),
              ],
              selected: {_source},
              onSelectionChanged: (v) {
                setState(() => _source = v.single);
                _search();
              },
            ),
          ),
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 8, 16, 4),
            child: Row(
              children: [
                Expanded(
                  child: TextField(
                    key: const ValueKey('podcast-query'),
                    controller: _query,
                    textInputAction: TextInputAction.search,
                    decoration: const InputDecoration(
                      labelText: 'Show, topic or host',
                      prefixIcon: Icon(Icons.search),
                    ),
                    onChanged: _typed,
                    onSubmitted: (_) {
                      _debounce?.cancel();
                      _search();
                    },
                  ),
                ),
                if (_source == PodcastSource.apple) ...[
                  const SizedBox(width: 8),
                  DropdownButton<String>(
                    key: const ValueKey('podcast-country'),
                    value: _country,
                    menuMaxHeight: 400,
                    onChanged: (c) {
                      if (c == null) return;
                      setState(() => _country = c);
                      _search();
                    },
                    items: [
                      for (final c in _countries)
                        DropdownMenuItem(value: c, child: Text(c)),
                    ],
                  ),
                ],
              ],
            ),
          ),
          if (_busy) const LinearProgressIndicator(minHeight: 2),
          Expanded(
            child: results == null
                ? _Intro(
                    error: _error,
                    hasIndexKey: _hasIndexKey,
                    onAddKey: _editKey,
                  )
                : ListView.builder(
                    itemCount: results.length + 1,
                    itemBuilder: (context, i) {
                      if (i == results.length) {
                        return Padding(
                          padding: const EdgeInsets.all(16),
                          child: Column(
                            children: [
                              if (results.isEmpty)
                                const Text('No podcasts found'),
                              if (_error != null)
                                Text(
                                  _error!,
                                  style: TextStyle(color: cs.error),
                                ),
                              const SizedBox(height: 8),
                              _Credit(source: _source),
                            ],
                          ),
                        );
                      }
                      final show = results[i];
                      final isSubscribed = subscribed.contains(
                        show.feedUrl.toString(),
                      );
                      return ListTile(
                        key: ValueKey('podcast-${show.source.name}-${show.id}'),
                        leading: PodcastArtwork(
                          url: show.artworkUrl,
                          title: show.title,
                        ),
                        title: Text(
                          show.title,
                          maxLines: 2,
                          overflow: TextOverflow.ellipsis,
                        ),
                        subtitle: Text(
                          [
                            if (show.author.isNotEmpty) show.author,
                            if (show.genres.isNotEmpty) show.genres.first,
                            if (show.episodeCount > 0)
                              '${show.episodeCount} episodes',
                          ].join(' · '),
                          maxLines: 2,
                          overflow: TextOverflow.ellipsis,
                        ),
                        onTap: () => showModalBottomSheet<void>(
                          context: context,
                          showDragHandle: true,
                          isScrollControlled: true,
                          builder: (_) => _ShowDetails(
                            show: show,
                            subscribed: isSubscribed,
                            onSubscribe: () => _subscribe(show),
                          ),
                        ),
                        trailing: IconButton(
                          tooltip: isSubscribed
                              ? 'Subscribed'
                              : 'Subscribe to ${show.title}',
                          icon: Icon(
                            isSubscribed
                                ? Icons.check_circle
                                : Icons.add_circle,
                          ),
                          onPressed: isSubscribed
                              ? null
                              : () => _subscribe(show),
                        ),
                      );
                    },
                  ),
          ),
        ],
      ),
    );
  }
}

/// Cover art when the listener allows images from the web (the same
/// setting as station logos); otherwise a podcast icon.
class PodcastArtwork extends ConsumerWidget {
  final String url;
  final String title;
  final double size;
  const PodcastArtwork({
    super.key,
    required this.url,
    required this.title,
    this.size = 48,
  });

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final placeholder = SizedBox.square(
      dimension: size,
      child: DecoratedBox(
        decoration: BoxDecoration(
          color: Theme.of(context).colorScheme.secondaryContainer,
          borderRadius: BorderRadius.circular(8),
        ),
        child: const Icon(Icons.podcasts),
      ),
    );
    if (url.isEmpty || !ref.watch(stationLogosProvider)) return placeholder;
    return ClipRRect(
      borderRadius: BorderRadius.circular(8),
      child: Image.network(
        url,
        width: size,
        height: size,
        fit: BoxFit.cover,
        cacheWidth: (size * 3).round(),
        semanticLabel: 'Cover of $title',
        errorBuilder: (_, _, _) => placeholder,
      ),
    );
  }
}

class _ShowDetails extends StatelessWidget {
  final DirectoryPodcast show;
  final bool subscribed;
  final VoidCallback onSubscribe;
  const _ShowDetails({
    required this.show,
    required this.subscribed,
    required this.onSubscribe,
  });

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final page = Uri.tryParse(show.pageUrl);
    return DraggableScrollableSheet(
      expand: false,
      initialChildSize: 0.6,
      maxChildSize: 0.95,
      builder: (context, controller) => ListView(
        controller: controller,
        padding: const EdgeInsets.fromLTRB(20, 0, 20, 24),
        children: [
          Row(
            children: [
              PodcastArtwork(url: show.artworkUrl, title: show.title, size: 72),
              const SizedBox(width: 16),
              Expanded(
                child: Text(show.title, style: theme.textTheme.titleLarge),
              ),
            ],
          ),
          const SizedBox(height: 12),
          if (show.author.isNotEmpty) Text('By ${show.author}'),
          if (show.genres.isNotEmpty) Text(show.genres.join(', ')),
          if (show.language.isNotEmpty) Text('Language: ${show.language}'),
          if (show.episodeCount > 0) Text('${show.episodeCount} episodes'),
          if (show.explicit) const Text('Explicit'),
          if (show.description.isNotEmpty) ...[
            const SizedBox(height: 8),
            Text(show.description),
          ],
          const SizedBox(height: 12),
          Text('Feed: ${show.feedUrl}', style: theme.textTheme.bodySmall),
          Text(
            'Episodes come straight from the publisher\'s feed. Listed by '
            '${show.source.label}; not checked or endorsed by CrisperPlayer.',
            style: theme.textTheme.bodySmall,
          ),
          const SizedBox(height: 12),
          Row(
            children: [
              if (subscribed)
                const Chip(
                  avatar: Icon(Icons.check_circle, size: 18),
                  label: Text('Subscribed'),
                )
              else
                FilledButton.icon(
                  icon: const Icon(Icons.add),
                  label: const Text('Subscribe'),
                  onPressed: () {
                    Navigator.pop(context);
                    onSubscribe();
                  },
                ),
              const SizedBox(width: 8),
              if (page != null && page.scheme == 'https')
                TextButton.icon(
                  icon: const Icon(Icons.open_in_new),
                  label: const Text('Apple Podcasts page'),
                  onPressed: () =>
                      launchUrl(page, mode: LaunchMode.externalApplication),
                ),
            ],
          ),
        ],
      ),
    );
  }
}

class _Intro extends StatelessWidget {
  final String? error;
  final bool hasIndexKey;
  final VoidCallback onAddKey;
  const _Intro({this.error, required this.hasIndexKey, required this.onAddKey});

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    return ListView(
      padding: const EdgeInsets.all(24),
      children: [
        if (error != null) ...[
          Text(error!, style: TextStyle(color: cs.error)),
          const SizedBox(height: 16),
        ],
        Icon(Icons.travel_explore, size: 48, color: cs.primary),
        const SizedBox(height: 12),
        Text(
          'Search millions of public podcasts. What you type is sent to the '
          'directory you choose (Apple, or Podcast Index with your own key) '
          'with your IP address. Subscribing reads the publisher\'s RSS feed '
          'directly; no account is needed.',
          textAlign: TextAlign.center,
          style: TextStyle(color: cs.onSurfaceVariant),
        ),
        if (!hasIndexKey) ...[
          const SizedBox(height: 12),
          TextButton.icon(
            icon: const Icon(Icons.key_outlined),
            label: const Text('Use Podcast Index with your free API key'),
            onPressed: onAddKey,
          ),
        ],
      ],
    );
  }
}

class _Credit extends StatelessWidget {
  final PodcastSource source;
  const _Credit({required this.source});
  @override
  Widget build(BuildContext context) => Text(
    source == PodcastSource.apple
        ? 'Search results: Apple Podcasts (iTunes Search API).'
        : 'Search results: Podcast Index (podcastindex.org).',
    textAlign: TextAlign.center,
    style: Theme.of(context).textTheme.bodySmall,
  );
}

class _IndexKeyDialog extends StatefulWidget {
  final ServerCredentialStore store;
  const _IndexKeyDialog({required this.store});
  @override
  State<_IndexKeyDialog> createState() => _IndexKeyDialogState();
}

class _IndexKeyDialogState extends State<_IndexKeyDialog> {
  final _key = TextEditingController();
  final _secret = TextEditingController();

  @override
  void dispose() {
    _key.dispose();
    _secret.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => AlertDialog(
    title: const Text('Podcast Index API key'),
    content: Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const Text(
          'Podcast Index is an open podcast directory. Its keys must stay '
          'private, so CrisperPlayer has none built in: register for a free '
          'key at api.podcastindex.org. The key is kept in this device\'s '
          'secure storage and sent only to Podcast Index.',
        ),
        TextButton(
          onPressed: () => launchUrl(
            Uri.parse('https://api.podcastindex.org/signup'),
            mode: LaunchMode.externalApplication,
          ),
          child: const Text('Get a free key'),
        ),
        TextField(
          key: const ValueKey('index-key'),
          controller: _key,
          decoration: const InputDecoration(labelText: 'API key'),
        ),
        TextField(
          key: const ValueKey('index-secret'),
          controller: _secret,
          obscureText: true,
          decoration: const InputDecoration(labelText: 'API secret'),
        ),
      ],
    ),
    actions: [
      TextButton(
        onPressed: () async {
          await widget.store.delete();
          if (context.mounted) Navigator.pop(context, true);
        },
        child: const Text('Remove key'),
      ),
      TextButton(
        onPressed: () => Navigator.pop(context),
        child: const Text('Cancel'),
      ),
      FilledButton(
        onPressed: () async {
          final key = _key.text.trim();
          final secret = _secret.text.trim();
          if (key.isEmpty || secret.isEmpty) return;
          await PodcastIndexCredentials(key, secret).save(widget.store);
          if (context.mounted) Navigator.pop(context, true);
        },
        child: const Text('Save'),
      ),
    ],
  );
}
