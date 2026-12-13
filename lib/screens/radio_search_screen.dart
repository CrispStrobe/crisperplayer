import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../providers/providers.dart';
import '../services/db/app_database.dart';
import '../services/radio/radio_directory.dart';
import 'radio_screen.dart';

/// Search the community Radio Browser directory and save or try stations.
class RadioSearchScreen extends ConsumerStatefulWidget {
  const RadioSearchScreen({super.key});
  @override
  ConsumerState<RadioSearchScreen> createState() => _RadioSearchScreenState();
}

class _RadioSearchScreenState extends ConsumerState<RadioSearchScreen> {
  final _query = TextEditingController();
  DirectoryField _field = DirectoryField.name;

  /// Offline is the default: the bundled snapshot answers without any
  /// network request. Online reaches the live directory for the long tail.
  bool _online = false;
  String _snapshot = '';

  bool _httpsOnly = false;
  List<DirectoryStation>? _results;
  bool _busy = false;
  bool _more = false;
  String? _error;
  int _generation = 0;

  @override
  void initState() {
    super.initState();
    ref.read(radioCatalogueProvider).data.then((data) {
      if (mounted) setState(() => _snapshot = data.snapshot);
    }, onError: (_) {});
  }

  @override
  void dispose() {
    _query.dispose();
    super.dispose();
  }

  Future<void> _search({bool append = false}) async {
    final text = _query.text.trim();
    if (text.isEmpty) return;
    final generation = ++_generation;
    final offset = append ? _results?.length ?? 0 : 0;
    setState(() {
      _busy = true;
      _error = null;
      if (!append) _results = null;
    });
    try {
      final page = _online
          ? await ref
                .read(radioDirectoryProvider)
                .search(
                  text,
                  field: _field,
                  offset: offset,
                  httpsOnly: _httpsOnly,
                )
          : await ref
                .read(radioCatalogueProvider)
                .search(
                  text,
                  field: _field,
                  offset: offset,
                  httpsOnly: _httpsOnly,
                );
      if (!mounted || generation != _generation) return;
      setState(() {
        _results = [...(append ? _results ?? [] : []), ...page];
        _more = page.length >= RadioDirectory.pageSize;
        _busy = false;
      });
    } catch (error) {
      if (!mounted || generation != _generation) return;
      setState(() {
        _busy = false;
        _error = error.toString();
      });
    }
  }

  Future<void> _save(DirectoryStation station) async {
    final messenger = ScaffoldMessenger.of(context);
    try {
      await ref
          .read(radioServiceProvider)
          .save(
            name: station.name,
            streamUrl: station.streamUrl,
            homepage: station.homepage,
          );
      messenger.showSnackBar(
        SnackBar(content: Text('Added ${station.name} to your stations')),
      );
    } catch (error) {
      messenger.showSnackBar(SnackBar(content: Text('Could not add: $error')));
    }
  }

  Future<void> _play(DirectoryStation station) async {
    final svc = ref.read(playbackProvider);
    final messenger = ScaffoldMessenger.of(context);
    // Try a station without saving it. In online mode the directory counts
    // the play, as its client guidance asks; that request never delays
    // playback. Offline results contact nobody but the station.
    if (_online) ref.read(radioDirectoryProvider).countClick(station.uuid);
    try {
      await svc.playStation(
        RadioStation(
          id: 'directory:${station.uuid}',
          name: station.name,
          streamUrl: station.streamUrl.toString(),
          homepage: station.homepage,
          favorite: false,
          addedAtMs: DateTime.now().millisecondsSinceEpoch,
        ),
      );
    } catch (error) {
      messenger.showSnackBar(
        SnackBar(content: Text('Could not play ${station.name}: $error')),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final saved = {
      for (final station
          in ref.watch(radioStationsProvider).value ?? const <RadioStation>[])
        station.streamUrl,
    };
    final svc = ref.watch(playbackProvider);
    final results = _results;
    return Scaffold(
      appBar: AppBar(title: const Text('Find stations')),
      body: Column(
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 8, 16, 0),
            child: SegmentedButton<bool>(
              key: const ValueKey('directory-source'),
              segments: const [
                ButtonSegment(
                  value: false,
                  icon: Icon(Icons.offline_pin_outlined),
                  label: Text('Offline catalogue'),
                ),
                ButtonSegment(
                  value: true,
                  icon: Icon(Icons.public),
                  label: Text('Online directory'),
                ),
              ],
              selected: {_online},
              onSelectionChanged: (value) => setState(() {
                _online = value.single;
                _results = null;
                _error = null;
                _generation++;
                _busy = false;
              }),
            ),
          ),
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 8, 16, 0),
            child: Row(
              children: [
                Expanded(
                  child: TextField(
                    key: const ValueKey('directory-query'),
                    controller: _query,
                    textInputAction: TextInputAction.search,
                    decoration: InputDecoration(
                      labelText: 'Search by ${_field.label.toLowerCase()}',
                      hintText: switch (_field) {
                        DirectoryField.name => 'Station name',
                        DirectoryField.tag => 'jazz, news, classical…',
                        DirectoryField.countryCode => 'DE, US, FR…',
                        DirectoryField.language => 'german, english…',
                      },
                      prefixIcon: const Icon(Icons.search),
                    ),
                    onSubmitted: (_) => _search(),
                  ),
                ),
                const SizedBox(width: 8),
                DropdownButton<DirectoryField>(
                  value: _field,
                  onChanged: (field) {
                    if (field != null) setState(() => _field = field);
                  },
                  items: [
                    for (final field in DirectoryField.values)
                      DropdownMenuItem(value: field, child: Text(field.label)),
                  ],
                ),
              ],
            ),
          ),
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 16),
            child: Row(
              children: [
                FilterChip(
                  label: const Text('Encrypted (https) only'),
                  selected: _httpsOnly,
                  onSelected: (value) => setState(() => _httpsOnly = value),
                ),
                const Spacer(),
                FilledButton(
                  onPressed: _busy ? null : _search,
                  child: const Text('Search'),
                ),
              ],
            ),
          ),
          if (_busy && results == null) const LinearProgressIndicator(),
          Expanded(
            child: results == null
                ? _Notice(error: _error, online: _online, snapshot: _snapshot)
                : results.isEmpty
                ? const Center(child: Text('No stations found'))
                : ListView.builder(
                    itemCount: results.length + 1,
                    itemBuilder: (context, i) {
                      if (i == results.length) {
                        return Padding(
                          padding: const EdgeInsets.all(16),
                          child: Column(
                            children: [
                              if (_error != null)
                                Text(
                                  _error!,
                                  style: TextStyle(
                                    color: Theme.of(context).colorScheme.error,
                                  ),
                                ),
                              if (_more)
                                OutlinedButton(
                                  onPressed: _busy
                                      ? null
                                      : () => _search(append: true),
                                  child: const Text('More results'),
                                ),
                              const SizedBox(height: 8),
                              _Attribution(snapshot: _online ? '' : _snapshot),
                            ],
                          ),
                        );
                      }
                      final station = results[i];
                      final isSaved = saved.contains(
                        station.streamUrl.toString(),
                      );
                      return ListTile(
                        key: ValueKey('directory-${station.uuid}'),
                        leading: const Icon(Icons.radio),
                        title: Text(
                          station.name,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                        ),
                        subtitle: Text(
                          [
                            if (station.countryCode.isNotEmpty)
                              station.countryCode,
                            if (station.format.isNotEmpty) station.format,
                            if (station.streamUrl.scheme == 'http')
                              'not encrypted',
                            if (station.tags.isNotEmpty)
                              station.tags.take(3).join(', '),
                          ].join(' · '),
                          maxLines: 2,
                          overflow: TextOverflow.ellipsis,
                        ),
                        onTap: svc.supportsLiveStreams
                            ? () => _play(station)
                            : null,
                        trailing: IconButton(
                          tooltip: isSaved
                              ? 'In your stations'
                              : 'Add to your stations',
                          icon: Icon(
                            isSaved ? Icons.check_circle : Icons.add_circle,
                          ),
                          onPressed: isSaved ? null : () => _save(station),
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

class _Notice extends StatelessWidget {
  final String? error;
  final bool online;
  final String snapshot;
  const _Notice({this.error, required this.online, required this.snapshot});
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
          online
              ? 'Search the live community Radio Browser directory. Your '
                    'search text and IP address are sent to its servers; '
                    'playing a result also tells the directory that the '
                    'station was played. Nothing from your library is sent.'
              : 'Search the most played stations of the community Radio '
                    'Browser directory, bundled with the app. Searching sends '
                    'nothing; only a station you play is contacted. Switch to '
                    'the online directory for the newest and rarer stations.',
          textAlign: TextAlign.center,
          style: TextStyle(color: cs.onSurfaceVariant),
        ),
        const SizedBox(height: 12),
        _Attribution(snapshot: online ? '' : snapshot),
      ],
    );
  }
}

class _Attribution extends StatelessWidget {
  final String snapshot;
  const _Attribution({this.snapshot = ''});
  @override
  Widget build(BuildContext context) => Text(
    'Station data: radio-browser.info, maintained by its community'
    '${snapshot.isEmpty ? '' : ' (snapshot $snapshot, public domain)'}. '
    'Stations are not checked or endorsed by CrisperPlayer.',
    textAlign: TextAlign.center,
    style: Theme.of(context).textTheme.bodySmall,
  );
}
