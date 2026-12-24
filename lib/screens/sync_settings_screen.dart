import '../widgets/folder_sync_panel.dart';
import '../widgets/play_reporting_panel.dart';
import '../widgets/plex_sync_panel.dart';
import '../widgets/server_connection_dialog.dart';

import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../providers/providers.dart';
import '../services/server/remote_client.dart';
import '../services/server/remote_library_service.dart';

class SyncSettingsScreen extends ConsumerStatefulWidget {
  const SyncSettingsScreen({super.key});
  @override
  ConsumerState<SyncSettingsScreen> createState() => _RemoteLibraryState();
}

class _RemoteLibraryState extends ConsumerState<SyncSettingsScreen> {
  String? _connectionId, _error;
  final List<({String path, String name})> _trail = [];
  List<RemoteEntry> _entries = [];
  bool _loading = false;
  RemoteLibraryService get service => ref.read(remoteLibraryProvider);
  @override
  void initState() {
    super.initState();
    Future.microtask(
      () => _run(() async {
        await service.init();
      }),
    );
  }

  Future<void> _run(Future<void> Function() action) async {
    setState(() {
      _loading = true;
      _error = null;
    });
    try {
      await action();
    } catch (e) {
      if (mounted) setState(() => _error = '$e');
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  Future<void> _browse(String path, String name, {bool back = false}) =>
      _run(() async {
        final entries = await service.browse(_connectionId!, path);
        if (!mounted) return;
        setState(() {
          _entries = entries;
          if (back) {
            _trail.removeLast();
          } else {
            _trail.add((path: path, name: name));
          }
        });
      });
  Future<void> _download(RemoteEntry entry, {bool file = false}) => _run(
    () async {
      await service.startDownload(
        _connectionId!,
        entry.path,
        entry.name,
        author: entry.author,
        file: file,
      );
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('Download queued. Follow its progress in Downloads.'),
          ),
        );
      }
    },
  );

  /// Adds the open book/album, or [entry] (a Plex album in a list), as a
  /// streamed library item and opens it.
  Future<void> _stream([RemoteEntry? entry]) => _run(() async {
    final id = await service.stream(
      _connectionId!,
      entry?.path ?? _trail.last.path,
      entry?.name ?? _trail.last.name,
      author: entry?.author ?? '',
    );
    if (mounted) context.push('/player/$id');
  });

  Future<void> _connect() => showDialog<void>(
    context: context,
    barrierDismissible: false,
    builder: (_) => ServerConnectionDialog(service: service),
  );

  @override
  Widget build(BuildContext context) {
    final remote = ref.watch(remoteLibraryProvider);
    final selected = remote.connections
        .where((c) => c.id == _connectionId)
        .firstOrNull;
    return Scaffold(
      appBar: AppBar(
        title: const Text('Cloud, servers & NAS'),
        actions: [
          IconButton(
            onPressed: _loading ? null : _connect,
            icon: const Icon(Icons.add),
            tooltip: 'Add server',
          ),
        ],
      ),
      body: Column(
        children: [
          if (_loading || remote.busy) const LinearProgressIndicator(),
          if (remote.busy)
            Padding(
              padding: const EdgeInsets.all(12),
              child: Text(
                'Downloading ${remote.downloadName} · ${(remote.downloadedBytes / 1048576).toStringAsFixed(1)} MB',
              ),
            ),
          if (remote.busy)
            TextButton.icon(
              onPressed: remote.canPause ? remote.pauseDownload : null,
              icon: const Icon(Icons.pause),
              label: Text(
                remote.canPause ? 'Pause download' : 'Finishing import…',
              ),
            ),
          if (remote.downloads.isNotEmpty)
            ExpansionTile(
              title: Text('Downloads (${remote.downloads.length})'),
              children: [
                SizedBox(
                  height: 180,
                  child: ListView(
                    children: [
                      for (final job in remote.downloads)
                        ListTile(
                          title: Text(job.title),
                          subtitle: Text(
                            '${job.phase} · ${(job.bytes / 1048576).toStringAsFixed(1)} MB${job.error == null ? '' : '\n${job.error}'}',
                          ),
                          trailing: Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              IconButton(
                                tooltip: 'Resume download',
                                onPressed:
                                    _loading ||
                                        ![
                                          'paused',
                                          'failed',
                                        ].contains(job.phase)
                                    ? null
                                    : () => _run(() async {
                                        await remote.queueResume(job.id);
                                      }),
                                icon: const Icon(Icons.play_arrow),
                              ),
                              IconButton(
                                tooltip: 'Discard download',
                                onPressed:
                                    _loading ||
                                        [
                                          'downloading',
                                          'importing',
                                          'retrying',
                                        ].contains(job.phase)
                                    ? null
                                    : () => _run(() => remote.discard(job.id)),
                                icon: const Icon(Icons.delete_outline),
                              ),
                            ],
                          ),
                        ),
                    ],
                  ),
                ),
              ],
            ),
          if (_error != null)
            Padding(
              padding: const EdgeInsets.all(16),
              child: SelectableText(
                _error!,
                style: TextStyle(color: Theme.of(context).colorScheme.error),
              ),
            ),
          if (selected == null)
            Expanded(
              child: ListView(
                children: [
                  if (remote.connections.any((c) => c.kind == 'plex'))
                    const PlexSyncPanel(),
                  if (remote.connections.any((c) => c.kind == 'audiobookshelf'))
                    const PlexSyncPanel(kind: 'audiobookshelf'),
                  if (remote.connections.any((c) => c.kind == 'jellyfin'))
                    const PlexSyncPanel(kind: 'jellyfin'),
                  if (remote.connections.any((c) => c.kind == 'subsonic'))
                    const PlayReportingPanel(),
                  if (remote.connections.any(
                    (c) => {
                      'webdav',
                      'nextcloud',
                      'filen',
                      'internxt',
                    }.contains(c.kind),
                  ))
                    const FolderSyncPanel(),
                  const Padding(
                    padding: EdgeInsets.all(16),
                    child: Text(
                      'Browse Plex, Filen, Internxt, Nextcloud, WebDAV, SFTP or SMB and download books for offline listening. Credentials stay in secure storage. Filen and Internxt decrypt downloads on this device. An interrupted encrypted file restarts; completed tracks are retained.',
                    ),
                  ),
                  for (final c in remote.connections)
                    ListTile(
                      leading: Icon(
                        c.kind == 'plex'
                            ? Icons.video_library_outlined
                            : Icons.dns_outlined,
                      ),
                      title: Text(c.name),
                      subtitle: Text(
                        '${c.url}${c.kind == 'smb' ? '\nSMB transport: ${c.smbBackend?.name ?? 'build default'}' : ''}',
                      ),
                      onTap: _loading
                          ? null
                          : () {
                              _connectionId = c.id;
                              _trail.clear();
                              _browse('', c.name);
                            },
                      trailing: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          if (c.kind == 'smb' && libsmb2Bundled)
                            PopupMenuButton<SmbBackend>(
                              tooltip: 'SMB transport',
                              enabled: !_loading && !remote.busy,
                              initialValue: c.smbBackend,
                              onSelected: (backend) => _run(
                                () => remote.setSmbBackend(c.id, backend),
                              ),
                              itemBuilder: (_) => [
                                for (final backend in SmbBackend.values)
                                  PopupMenuItem(
                                    value: backend,
                                    child: Text(backend.name),
                                  ),
                              ],
                              icon: const Icon(Icons.settings_ethernet),
                            ),
                          IconButton(
                            tooltip: 'Disconnect',
                            icon: const Icon(Icons.link_off),
                            onPressed: _loading || remote.busy
                                ? null
                                : () => _run(() => remote.disconnect(c.id)),
                          ),
                        ],
                      ),
                    ),
                ],
              ),
            )
          else ...[
            ListTile(
              leading: IconButton(
                tooltip: 'Back',
                icon: const Icon(Icons.arrow_back),
                onPressed: _loading
                    ? null
                    : () {
                        if (_trail.length <= 1) {
                          setState(() {
                            _connectionId = null;
                            _trail.clear();
                          });
                        } else {
                          final parent = _trail[_trail.length - 2];
                          _browse(parent.path, parent.name, back: true);
                        }
                      },
              ),
              title: Text(_trail.lastOrNull?.name ?? selected.name),
              trailing: selected.kind != 'plex' && _trail.isNotEmpty
                  ? Wrap(
                      spacing: 4,
                      children: [
                        if (RemoteConnection.streamKinds.contains(
                              selected.kind,
                            ) &&
                            _entries.any((e) => e.type == 'file'))
                          TextButton.icon(
                            key: const Key('stream-folder'),
                            onPressed: _loading ? null : _stream,
                            icon: const Icon(Icons.play_circle_outline),
                            label: const Text('Stream'),
                          ),
                        TextButton.icon(
                          onPressed: _loading
                              ? null
                              : () => _download(
                                  RemoteEntry(
                                    _trail.last.path,
                                    _trail.last.name,
                                    'folder',
                                  ),
                                ),
                          icon: const Icon(Icons.download),
                          label: Text(
                            RemoteConnection.appKinds.contains(selected.kind)
                                ? 'Download'
                                : 'Download folder as book',
                          ),
                        ),
                      ],
                    )
                  : null,
            ),
            Expanded(
              child: ListView(
                children: [
                  for (final e in _entries)
                    if (e.type != 'file' || RemoteClient.isAudio(e.name))
                      ListTile(
                        leading: Icon(
                          e.type == 'folder'
                              ? Icons.folder_outlined
                              : e.type == 'book'
                              ? Icons.menu_book
                              : Icons.audio_file_outlined,
                        ),
                        title: Text(e.name),
                        subtitle: e.author.isEmpty ? null : Text(e.author),
                        trailing: e.type == 'folder'
                            ? const Icon(Icons.chevron_right)
                            : e.type == 'book' &&
                                  RemoteConnection.streamKinds.contains(
                                    selected.kind,
                                  )
                            ? Row(
                                mainAxisSize: MainAxisSize.min,
                                children: [
                                  IconButton(
                                    key: Key('stream-book-${e.path}'),
                                    tooltip: 'Stream ${e.name}',
                                    icon: const Icon(Icons.play_circle_outline),
                                    onPressed: _loading
                                        ? null
                                        : () => _stream(e),
                                  ),
                                  const Icon(Icons.download),
                                ],
                              )
                            : const Icon(Icons.download),
                        onTap: _loading
                            ? null
                            : () => e.type == 'folder'
                                  ? _browse(e.path, e.name)
                                  : _download(e, file: e.type == 'file'),
                      ),
                  if (_entries.isEmpty && !_loading)
                    const Padding(
                      padding: EdgeInsets.all(24),
                      child: Text('No items in this folder.'),
                    ),
                ],
              ),
            ),
          ],
        ],
      ),
    );
  }
}
