import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../providers/providers.dart';
import '../services/db/app_database.dart';
import '../services/radio/radio_directory.dart';
import 'radio_screen.dart';

/// Browse and search stations (bundled catalogue or the live directory);
/// try them or save them.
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

  /// Browse filters for the offline catalogue (no query needed).
  String? _tag;
  bool _myCountry = false;
  List<String> _tags = const [];
  final String? _region =
      WidgetsBinding.instance.platformDispatcher.locale.countryCode;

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
      if (!mounted) return;
      setState(() {
        _snapshot = data.snapshot;
        _tags = data.topTags;
      });
    }, onError: (_) {});
    // Open on popular stations: browsing needs no typing.
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) _search();
    });
  }

  @override
  void dispose() {
    _query.dispose();
    super.dispose();
  }

  Future<void> _search({bool append = false}) async {
    final text = _query.text.trim();
    if (text.isEmpty && _online) return;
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
          : text.isEmpty
          ? await ref
                .read(radioCatalogueProvider)
                .browse(
                  tag: _tag,
                  countryCode: _myCountry ? _region : null,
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
      appBar: AppBar(title: const Text('Browse stations')),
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
              onSelectionChanged: (value) {
                setState(() {
                  _online = value.single;
                  _results = null;
                  _error = null;
                  _generation++;
                  _busy = false;
                });
                if (!_online) _search();
              },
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
                    onChanged: (text) {
                      // Clearing the search returns to browsing.
                      if (text.isEmpty && !_online) _search();
                    },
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
          if (!_online)
            SizedBox(
              height: 48,
              child: ListView(
                key: const ValueKey('browse-chips'),
                scrollDirection: Axis.horizontal,
                padding: const EdgeInsets.symmetric(horizontal: 16),
                children: [
                  if (_region != null)
                    Padding(
                      padding: const EdgeInsets.only(right: 8),
                      child: FilterChip(
                        avatar: const Icon(Icons.place_outlined, size: 18),
                        label: Text(_region),
                        tooltip: 'Stations from your region',
                        selected: _myCountry,
                        onSelected: (value) {
                          setState(() => _myCountry = value);
                          _search();
                        },
                      ),
                    ),
                  for (final tag in [null, ..._tags])
                    Padding(
                      padding: const EdgeInsets.only(right: 8),
                      child: ChoiceChip(
                        label: Text(tag ?? 'All'),
                        selected: _tag == tag,
                        onSelected: (_) {
                          setState(() {
                            _tag = tag;
                            _query.clear();
                          });
                          _search();
                        },
                      ),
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
                : _Results(
                    results: results,
                    saved: saved,
                    canPlay: svc.supportsLiveStreams,
                    footer: Column(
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
                            child: const Text('More stations'),
                          ),
                        const SizedBox(height: 8),
                        _Attribution(snapshot: _online ? '' : _snapshot),
                      ],
                    ),
                    onPlay: _play,
                    onSave: _save,
                  ),
          ),
        ],
      ),
    );
  }
}

/// A list on phones, a card grid on wider screens (tablets, desktop).
class _Results extends StatelessWidget {
  final List<DirectoryStation> results;
  final Set<String> saved;
  final bool canPlay;
  final Widget footer;
  final void Function(DirectoryStation) onPlay;
  final void Function(DirectoryStation) onSave;
  const _Results({
    required this.results,
    required this.saved,
    required this.canPlay,
    required this.footer,
    required this.onPlay,
    required this.onSave,
  });

  @override
  Widget build(BuildContext context) => LayoutBuilder(
    builder: (context, constraints) {
      final grid = constraints.maxWidth >= 600;
      Widget tile(DirectoryStation station) {
        final isSaved = saved.contains(station.streamUrl.toString());
        final item = ListTile(
          key: ValueKey('directory-${station.uuid}'),
          leading: _StationAvatar(name: station.name),
          title: Text(
            station.name,
            maxLines: grid ? 2 : 1,
            overflow: TextOverflow.ellipsis,
          ),
          subtitle: Text(
            [
              if (station.countryCode.isNotEmpty) station.countryCode,
              if (station.format.isNotEmpty) station.format,
              if (station.streamUrl.scheme == 'http') 'not encrypted',
              if (station.tags.isNotEmpty) station.tags.take(3).join(', '),
            ].join(' · '),
            maxLines: 2,
            overflow: TextOverflow.ellipsis,
          ),
          onTap: canPlay ? () => onPlay(station) : null,
          trailing: IconButton(
            tooltip: isSaved ? 'In your stations' : 'Add to your stations',
            icon: Icon(isSaved ? Icons.check_circle : Icons.add_circle),
            onPressed: isSaved ? null : () => onSave(station),
          ),
        );
        return grid
            ? Card(
                clipBehavior: Clip.antiAlias,
                child: Center(child: item),
              )
            : item;
      }

      return CustomScrollView(
        slivers: [
          if (grid)
            SliverPadding(
              padding: const EdgeInsets.fromLTRB(12, 4, 12, 0),
              sliver: SliverGrid.builder(
                gridDelegate: const SliverGridDelegateWithMaxCrossAxisExtent(
                  maxCrossAxisExtent: 360,
                  mainAxisExtent: 96,
                  crossAxisSpacing: 4,
                  mainAxisSpacing: 4,
                ),
                itemCount: results.length,
                itemBuilder: (_, i) => tile(results[i]),
              ),
            )
          else
            SliverList.builder(
              itemCount: results.length,
              itemBuilder: (_, i) => tile(results[i]),
            ),
          SliverToBoxAdapter(
            child: Padding(padding: const EdgeInsets.all(16), child: footer),
          ),
        ],
      );
    },
  );
}

/// No logos are bundled; a stable colored initial stands in.
class _StationAvatar extends StatelessWidget {
  final String name;
  const _StationAvatar({required this.name});

  @override
  Widget build(BuildContext context) {
    final letter = name.trim().isEmpty
        ? '?'
        : name.trim().characters.first.toUpperCase();
    final hue = (name.hashCode % 360).abs().toDouble();
    return CircleAvatar(
      backgroundColor: HSLColor.fromAHSL(1, hue, 0.45, 0.42).toColor(),
      foregroundColor: Colors.white,
      child: Text(letter),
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
