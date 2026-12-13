import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../providers/providers.dart';
import '../services/sync/progress_sync.dart';

/// Opt-in progress sync for one server kind: `plex` or `audiobookshelf`.
class PlexSyncPanel extends ConsumerStatefulWidget {
  final String kind;
  const PlexSyncPanel({super.key, this.kind = 'plex'});
  @override
  ConsumerState<PlexSyncPanel> createState() => _PlexSyncPanelState();
}

class _PlexSyncPanelState extends ConsumerState<PlexSyncPanel> {
  bool _busy = false;
  String? _error;
  Future<void> _run(Future<void> Function() operation) async {
    setState(() {
      _busy = true;
      _error = null;
    });
    try {
      await operation();
    } catch (_) {
      if (mounted) {
        setState(
          () => _error = 'Could not update sync. Your local progress is safe.',
        );
      }
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  ProgressSync _service({bool watch = false}) {
    final provider = switch (widget.kind) {
      'audiobookshelf' => absProgressProvider,
      'jellyfin' => jellyfinProgressProvider,
      _ => null,
    };
    if (provider == null) {
      return watch
          ? ref.watch(plexProgressProvider)
          : ref.read(plexProgressProvider);
    }
    return watch ? ref.watch(provider) : ref.read(provider);
  }

  @override
  void initState() {
    super.initState();
    Future.microtask(() => _run(() => _service().init()));
  }

  @override
  Widget build(BuildContext context) {
    final sync = _service(watch: true);
    final remote = ref.watch(remoteLibraryProvider);
    final plex = remote.connections
        .where((c) => c.kind == widget.kind)
        .toList();
    if (plex.isEmpty) return const SizedBox.shrink();
    final (server, about) = switch (widget.kind) {
      'audiobookshelf' => (
        'Audiobookshelf',
        'Optional: share listening positions and listening time with Audiobookshelf, for books you stream or downloaded from it.',
      ),
      'jellyfin' => (
        'Jellyfin',
        'Optional: share listening positions with Jellyfin, for books and albums you stream or downloaded from it. Jellyfin keeps a place per track; the most recently played one is the book’s place.',
      ),
      _ => (
        'Plex',
        'Optional: share listening positions with Plex. Enable “Store track progress” in your Plex music library.',
      ),
    };
    return ExpansionTile(
      title: Text('$server progress sync'),
      children: [
        Padding(
          padding: const EdgeInsets.all(12),
          child: Text(
            '$about Concurrent changes require a choice. Incoming positions apply after closing the book.',
          ),
        ),
        for (final connection in plex)
          SwitchListTile(
            title: Text(connection.name),
            value: sync.enabled.contains(connection.id),
            onChanged: _busy
                ? null
                : (v) => _run(() => sync.setEnabled(connection.id, v)),
          ),
        TextButton.icon(
          onPressed: _busy
              ? null
              : () => _run(() async {
                  await sync.synchronize();
                }),
          icon: const Icon(Icons.sync),
          label: Text(_busy ? 'Syncing…' : 'Sync now'),
        ),
        if (_error != null) Text(_error!),
        for (final id in sync.conflicts)
          ListTile(
            title: const Text('Listening positions conflict'),
            subtitle: FutureBuilder(
              future: ref.read(libraryServiceProvider).getBook(id),
              builder: (_, snapshot) =>
                  Text(snapshot.data?.title ?? 'Audiobook'),
            ),
            trailing: PopupMenuButton<String>(
              enabled: !_busy,
              tooltip: 'Choose listening position',
              itemBuilder: (_) => const [
                PopupMenuItem(value: 'local', child: Text('Use this device')),
                PopupMenuItem(value: 'remote', child: Text('Use the server')),
              ],
              onSelected: (choice) => _run(() async {
                final playback = ref.read(playbackProvider);
                final open = playback.currentBookId == id;
                if (open && choice == 'remote') await playback.unload();
                await sync.synchronize(bookId: id, choice: choice);
                if (open && choice == 'remote') await playback.loadBook(id);
              }),
            ),
          ),
        for (final issue in sync.issues.entries)
          ListTile(
            title: Text(issue.value),
            trailing: issue.value.startsWith('Remote progress is ready')
                ? TextButton(
                    onPressed: _busy
                        ? null
                        : () => _run(() async {
                            final playback = ref.read(playbackProvider);
                            final open = playback.currentBookId == issue.key;
                            if (open) await playback.unload();
                            try {
                              await sync.synchronize(
                                bookId: issue.key,
                                choice: 'remote',
                              );
                            } finally {
                              if (open) await playback.loadBook(issue.key);
                            }
                          }),
                    child: Text('Apply $server position'),
                  )
                : null,
          ),
      ],
    );
  }
}
