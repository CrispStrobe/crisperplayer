import 'dart:convert';
import 'dart:io';

import 'package:file_picker/file_picker.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:path_provider/path_provider.dart';
import 'package:share_plus/share_plus.dart';

import '../models/playback_state.dart';
import '../providers/providers.dart';
import '../services/audio/playback_service.dart';
import '../services/db/app_database.dart';
import '../services/radio/radio_service.dart';
import '../services/radio/station_playlist.dart';
import '../widgets/airplay_button.dart';
import '../widgets/live_mini_player.dart';
import '../widgets/sleep_timer_sheet.dart';
import '../widgets/station_widgets.dart';

final radioStationsProvider = StreamProvider<List<RadioStation>>(
  (ref) => ref.watch(radioServiceProvider).watchStations(),
);

/// Saved internet radio stations and the live station controls.
class RadioScreen extends ConsumerWidget {
  const RadioScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final svc = ref.watch(playbackProvider);
    final radio = ref.watch(radioServiceProvider);
    final stations = ref.watch(radioStationsProvider);
    return Scaffold(
      appBar: AppBar(
        title: const Text('Radio'),
        actions: [
          IconButton(
            icon: const Icon(Icons.add_link),
            tooltip: 'Add station by link',
            onPressed: () => showAddStationDialog(context, radio),
          ),
          IconButton(
            icon: const Icon(Icons.file_open_outlined),
            tooltip: 'Import M3U or PLS playlist',
            onPressed: () => _importPlaylist(context, radio),
          ),
          IconButton(
            icon: const Icon(Icons.ios_share),
            tooltip: 'Export favorites as M3U',
            onPressed: () => _exportFavorites(context, radio),
          ),
        ],
      ),
      floatingActionButton: FloatingActionButton.extended(
        icon: const Icon(Icons.travel_explore),
        label: const Text('Browse stations'),
        onPressed: () => context.push('/radio/search'),
      ),
      body: StreamBuilder<PlaybackState>(
        stream: svc.stateStream,
        initialData: svc.state,
        builder: (context, snapshot) {
          final st = snapshot.data ?? svc.state;
          return CustomScrollView(
            slivers: [
              if (!svc.supportsLiveStreams)
                const SliverToBoxAdapter(child: _UnsupportedBanner()),
              if (svc.currentStation != null)
                SliverToBoxAdapter(
                  child: _NowPlayingCard(svc: svc, state: st),
                ),
              ...stations.when(
                data: (list) => list.isEmpty
                    ? [const SliverFillRemaining(child: _EmptyStations())]
                    : [
                        SliverList.builder(
                          itemCount: list.length,
                          itemBuilder: (context, i) => _StationTile(
                            station: list[i],
                            svc: svc,
                            radio: radio,
                            state: st,
                          ),
                        ),
                        const SliverToBoxAdapter(child: SizedBox(height: 88)),
                      ],
                loading: () => [
                  const SliverFillRemaining(
                    child: Center(child: CircularProgressIndicator()),
                  ),
                ],
                error: (error, _) => [
                  SliverFillRemaining(
                    child: Center(child: Text('Stations unavailable: $error')),
                  ),
                ],
              ),
            ],
          );
        },
      ),
    );
  }

  Future<void> _importPlaylist(BuildContext context, RadioService radio) async {
    final messenger = ScaffoldMessenger.of(context);
    try {
      final files = await FilePicker.pickFiles(
        type: FileType.custom,
        allowedExtensions: ['m3u', 'm3u8', 'pls'],
      );
      if (files.isEmpty) return;
      final bytes = await files.first.readAsBytes();
      if (bytes.length > StationPlaylist.maxPlaylistBytes) {
        throw const StationLinkException('The playlist is too large');
      }
      final added = await radio.importPlaylist(
        utf8.decode(bytes, allowMalformed: true),
      );
      messenger.showSnackBar(
        SnackBar(
          content: Text(
            added.length == 1
                ? 'Added ${added.first.name}'
                : 'Added ${added.length} stations',
          ),
        ),
      );
    } catch (error) {
      messenger.showSnackBar(SnackBar(content: Text('Import failed: $error')));
    }
  }

  Future<void> _exportFavorites(
    BuildContext context,
    RadioService radio,
  ) async {
    final messenger = ScaffoldMessenger.of(context);
    try {
      final favorites = (await radio.stations())
          .where((s) => s.favorite)
          .toList();
      if (favorites.isEmpty) {
        messenger.showSnackBar(
          const SnackBar(content: Text('Star a station to export it')),
        );
        return;
      }
      final dir = await getTemporaryDirectory();
      final file = File('${dir.path}/crisperplayer-radio.m3u');
      await file.writeAsString(RadioService.exportM3u(favorites));
      await SharePlus.instance.share(
        ShareParams(
          files: [XFile(file.path, mimeType: 'audio/x-mpegurl')],
          text: 'CrisperPlayer radio favorites',
        ),
      );
    } catch (error) {
      messenger.showSnackBar(SnackBar(content: Text('Export failed: $error')));
    }
  }
}

class _UnsupportedBanner extends StatelessWidget {
  const _UnsupportedBanner();

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    return Card(
      margin: const EdgeInsets.fromLTRB(16, 12, 16, 0),
      color: cs.secondaryContainer,
      child: const ListTile(
        leading: Icon(Icons.info_outline),
        title: Text('Live radio is not available on this platform yet'),
        subtitle: Text(
          'You can save and organize stations here. Playback works on '
          'Android, iOS and macOS.',
        ),
      ),
    );
  }
}

class _EmptyStations extends StatelessWidget {
  const _EmptyStations();

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(32),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(Icons.radio, size: 56, color: cs.primary),
            const SizedBox(height: 12),
            Text(
              'No stations yet',
              style: Theme.of(context).textTheme.titleMedium,
            ),
            const SizedBox(height: 8),
            Text(
              'Browse thousands of popular stations by genre or country, '
              'add one by its stream link, or import an M3U or PLS playlist.',
              textAlign: TextAlign.center,
              style: TextStyle(color: cs.onSurfaceVariant),
            ),
            const SizedBox(height: 16),
            FilledButton.icon(
              icon: const Icon(Icons.travel_explore),
              label: const Text('Browse stations'),
              onPressed: () => context.push('/radio/search'),
            ),
          ],
        ),
      ),
    );
  }
}

class _NowPlayingCard extends StatelessWidget {
  final PlaybackService svc;
  final PlaybackState state;
  const _NowPlayingCard({required this.svc, required this.state});

  @override
  Widget build(BuildContext context) {
    final station = svc.currentStation!;
    final cs = Theme.of(context).colorScheme;
    final busy = state.status == PlaybackStatus.loading;
    final sleeping = svc.sleepRemaining > Duration.zero;
    return Card(
      key: const ValueKey('radio-now-playing'),
      margin: const EdgeInsets.fromLTRB(16, 12, 16, 8),
      color: cs.primaryContainer,
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                const LiveBadge(),
                const SizedBox(width: 8),
                Expanded(
                  child: Text(
                    station.name,
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                    style: Theme.of(context).textTheme.titleMedium?.copyWith(
                      color: cs.onPrimaryContainer,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 8),
            Semantics(
              liveRegion: true,
              child: Text(
                liveStatusText(svc, state),
                maxLines: 3,
                overflow: TextOverflow.ellipsis,
                style: TextStyle(color: cs.onPrimaryContainer),
              ),
            ),
            const SizedBox(height: 12),
            Row(
              children: [
                if (busy)
                  const SizedBox(
                    width: 48,
                    height: 48,
                    child: Padding(
                      padding: EdgeInsets.all(12),
                      child: CircularProgressIndicator(strokeWidth: 2),
                    ),
                  )
                else
                  IconButton.filled(
                    iconSize: 32,
                    tooltip: state.isPlaying ? 'Stop' : 'Play',
                    icon: Icon(
                      state.isPlaying
                          ? Icons.stop_rounded
                          : Icons.play_arrow_rounded,
                    ),
                    onPressed: () => state.isPlaying ? svc.pause() : svc.play(),
                  ),
                const SizedBox(width: 8),
                IconButton(
                  tooltip: sleeping ? 'Sleep timer active' : 'Sleep timer',
                  icon: Icon(
                    sleeping ? Icons.bedtime : Icons.bedtime_outlined,
                    color: cs.onPrimaryContainer,
                  ),
                  onPressed: () => showSleepTimerSheet(context, svc),
                ),
                AirPlayButton(color: cs.onPrimaryContainer),
                const Spacer(),
                TextButton.icon(
                  icon: const Icon(Icons.close),
                  label: const Text('Close radio'),
                  onPressed: () => svc.stopStation(),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}

class _StationTile extends StatelessWidget {
  final RadioStation station;
  final PlaybackService svc;
  final RadioService radio;
  final PlaybackState state;
  const _StationTile({
    required this.station,
    required this.svc,
    required this.radio,
    required this.state,
  });

  @override
  Widget build(BuildContext context) {
    final url = Uri.tryParse(station.streamUrl);
    final current = svc.currentStation?.id == station.id;
    final view = url == null ? null : stationView(station);
    return ListTile(
      key: ValueKey('station-${station.id}'),
      selected: current,
      leading: current && state.isPlaying
          ? const CircleAvatar(child: Icon(Icons.graphic_eq))
          : view == null
          ? const Icon(Icons.radio)
          : StationAvatar(station: view),
      title: Text(station.name, maxLines: 1, overflow: TextOverflow.ellipsis),
      subtitle: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        mainAxisSize: MainAxisSize.min,
        children: [
          Text(
            url?.host ?? station.streamUrl,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
          ),
          if (view != null) StationBadges(station: view),
        ],
      ),
      onTap: svc.supportsLiveStreams ? () => _play(context) : null,
      trailing: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          IconButton(
            tooltip: station.favorite
                ? 'Remove from favorites'
                : 'Add to favorites',
            icon: Icon(station.favorite ? Icons.star : Icons.star_border),
            onPressed: () => radio.setFavorite(station.id, !station.favorite),
          ),
          if (view != null)
            IconButton(
              tooltip: 'Station details',
              icon: const Icon(Icons.info_outline),
              onPressed: () => showStationDetails(
                context,
                station: view,
                saved: true,
                onPlay: svc.supportsLiveStreams ? () => _play(context) : null,
              ),
            ),
          PopupMenuButton<String>(
            tooltip: 'Station options',
            onSelected: (value) => switch (value) {
              'rename' => _rename(context),
              'copy' => _copy(context),
              _ => _delete(context),
            },
            itemBuilder: (_) => const [
              PopupMenuItem(value: 'rename', child: Text('Rename')),
              PopupMenuItem(value: 'copy', child: Text('Copy stream link')),
              PopupMenuItem(value: 'delete', child: Text('Delete')),
            ],
          ),
        ],
      ),
    );
  }

  Future<void> _play(BuildContext context) async {
    final messenger = ScaffoldMessenger.of(context);
    try {
      await svc.playStation(station);
    } catch (error) {
      messenger.showSnackBar(
        SnackBar(content: Text('Could not play ${station.name}: $error')),
      );
    }
  }

  Future<void> _copy(BuildContext context) async {
    final messenger = ScaffoldMessenger.of(context);
    await Clipboard.setData(ClipboardData(text: station.streamUrl));
    messenger.showSnackBar(const SnackBar(content: Text('Stream link copied')));
  }

  Future<void> _rename(BuildContext context) async {
    final name = await showDialog<String>(
      context: context,
      builder: (ctx) => _RenameDialog(initial: station.name),
    );
    if (name == null) return;
    await radio.rename(station.id, name);
  }

  Future<void> _delete(BuildContext context) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text('Delete ${station.name}?'),
        content: const Text('The station is removed from your list.'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx, false),
            child: const Text('Cancel'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(ctx, true),
            child: const Text('Delete'),
          ),
        ],
      ),
    );
    if (confirmed != true) return;
    if (svc.currentStation?.id == station.id) await svc.stopStation();
    await radio.delete(station.id);
  }
}

class _RenameDialog extends StatefulWidget {
  final String initial;
  const _RenameDialog({required this.initial});
  @override
  State<_RenameDialog> createState() => _RenameDialogState();
}

class _RenameDialogState extends State<_RenameDialog> {
  late final _controller = TextEditingController(text: widget.initial);
  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => AlertDialog(
    title: const Text('Rename station'),
    content: TextField(
      controller: _controller,
      autofocus: true,
      decoration: const InputDecoration(labelText: 'Name'),
      onSubmitted: (value) => Navigator.pop(context, value),
    ),
    actions: [
      TextButton(
        onPressed: () => Navigator.pop(context),
        child: const Text('Cancel'),
      ),
      FilledButton(
        onPressed: () => Navigator.pop(context, _controller.text),
        child: const Text('Save'),
      ),
    ],
  );
}

/// Asks for a stream or playlist link and saves the resolved station.
Future<RadioStation?> showAddStationDialog(
  BuildContext context,
  RadioService radio,
) => showDialog<RadioStation>(
  context: context,
  builder: (_) => _AddStationDialog(radio: radio),
);

class _AddStationDialog extends StatefulWidget {
  final RadioService radio;
  const _AddStationDialog({required this.radio});
  @override
  State<_AddStationDialog> createState() => _AddStationDialogState();
}

class _AddStationDialogState extends State<_AddStationDialog> {
  final _link = TextEditingController();
  final _name = TextEditingController();
  String? _error;
  bool _busy = false;

  @override
  void dispose() {
    _link.dispose();
    _name.dispose();
    super.dispose();
  }

  Future<void> _save() async {
    setState(() {
      _busy = true;
      _error = null;
    });
    try {
      final station = await widget.radio.addFromLink(
        _link.text,
        name: _name.text,
      );
      if (mounted) Navigator.pop(context, station);
    } catch (error) {
      if (mounted) {
        setState(() {
          _busy = false;
          _error = error.toString();
        });
      }
    }
  }

  @override
  Widget build(BuildContext context) => AlertDialog(
    title: const Text('Add station'),
    content: Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        TextField(
          key: const ValueKey('station-link'),
          controller: _link,
          autofocus: true,
          enabled: !_busy,
          keyboardType: TextInputType.url,
          decoration: const InputDecoration(
            labelText: 'Stream or playlist link',
            hintText: 'https://…',
          ),
        ),
        const SizedBox(height: 8),
        TextField(
          key: const ValueKey('station-name'),
          controller: _name,
          enabled: !_busy,
          decoration: const InputDecoration(labelText: 'Name (optional)'),
          onSubmitted: (_) => _busy ? null : _save(),
        ),
        if (_error != null) ...[
          const SizedBox(height: 12),
          Text(
            _error!,
            style: TextStyle(color: Theme.of(context).colorScheme.error),
          ),
        ],
      ],
    ),
    actions: [
      TextButton(
        onPressed: _busy ? null : () => Navigator.pop(context),
        child: const Text('Cancel'),
      ),
      FilledButton(
        onPressed: _busy ? null : _save,
        child: _busy
            ? const SizedBox(
                width: 16,
                height: 16,
                child: CircularProgressIndicator(strokeWidth: 2),
              )
            : const Text('Add'),
      ),
    ],
  );
}
