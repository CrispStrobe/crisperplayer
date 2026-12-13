import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../providers/providers.dart';
import '../services/db/app_database.dart';
import '../services/radio/radio_directory.dart';
import '../widgets/station_widgets.dart';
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
  Timer? _debounce;

  /// Offline is the default: the bundled snapshot answers without any
  /// network request. Online reaches the live directory for the long tail.
  bool _online = false;
  String _snapshot = '';
  List<String> _tags = const [];
  List<String> _countries = const [];
  List<String> _languages = const [];
  final String? _region =
      WidgetsBinding.instance.platformDispatcher.locale.countryCode;

  StationFilter _filter = const StationFilter();
  List<DirectoryStation>? _results;
  bool _busy = false;
  bool _more = false;
  String? _error;
  int _generation = 0;

  static const _bitrates = [0, 64, 128, 192, 320];

  @override
  void initState() {
    super.initState();
    ref.read(radioCatalogueProvider).data.then((data) {
      if (!mounted) return;
      setState(() {
        _snapshot = data.snapshot;
        _tags = data.topTags;
        _countries = data.countries;
        _languages = data.languages;
      });
    }, onError: (_) {});
    // Open on popular stations: browsing needs no typing.
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) _search();
    });
  }

  @override
  void dispose() {
    _debounce?.cancel();
    _query.dispose();
    super.dispose();
  }

  void _setFilter(StationFilter filter) {
    if (filter == _filter) return;
    setState(() => _filter = filter);
    _search();
  }

  /// Typing narrows the list as you go; the online directory is asked only
  /// after a short pause so each keystroke is not a request.
  void _typed(String text) {
    _debounce?.cancel();
    _debounce = Timer(
      Duration(milliseconds: _online ? 600 : 120),
      () => _setFilter(_filter.copyWith(text: text)),
    );
  }

  Future<void> _search({bool append = false}) async {
    final generation = ++_generation;
    final offset = append ? _results?.length ?? 0 : 0;
    setState(() {
      _busy = true;
      _error = null;
      if (!append && _online) _results = null;
    });
    try {
      final page = _online
          ? await ref
                .read(radioDirectoryProvider)
                .query(_filter, offset: offset)
          : await ref
                .read(radioCatalogueProvider)
                .query(_filter, offset: offset);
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
            details: station,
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
          codec: station.codec,
          bitrate: station.bitrate,
          hls: station.hls,
          countryCode: station.countryCode,
          language: station.language,
          tags: station.tags.join(','),
          logoUrl: station.logoUrl,
          directoryUuid: station.uuid,
        ),
      );
    } catch (error) {
      messenger.showSnackBar(
        SnackBar(content: Text('Could not play ${station.name}: $error')),
      );
    }
  }

  String _countryLabel(String code) => '${countryFlag(code)} $code'.trim();

  @override
  Widget build(BuildContext context) {
    final saved = {
      for (final station
          in ref.watch(radioStationsProvider).value ?? const <RadioStation>[])
        station.streamUrl,
    };
    final svc = ref.watch(playbackProvider);
    final results = _results;
    final f = _filter;
    final regions = [
      if (_region != null && _region.length == 2) _region.toUpperCase(),
      for (final c in _countries)
        if (c != _region?.toUpperCase()) c,
    ];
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
                });
                _search();
              },
            ),
          ),
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 8, 16, 4),
            child: TextField(
              key: const ValueKey('directory-query'),
              controller: _query,
              textInputAction: TextInputAction.search,
              decoration: InputDecoration(
                labelText: _online
                    ? 'Filter by station name'
                    : 'Filter by name or genre',
                hintText: 'Type to narrow the list',
                prefixIcon: const Icon(Icons.search),
                suffixIcon: _query.text.isEmpty
                    ? null
                    : IconButton(
                        tooltip: 'Clear',
                        icon: const Icon(Icons.clear),
                        onPressed: () {
                          _query.clear();
                          _debounce?.cancel();
                          _setFilter(f.copyWith(text: ''));
                        },
                      ),
              ),
              onChanged: _typed,
              onSubmitted: (text) {
                _debounce?.cancel();
                _setFilter(f.copyWith(text: text));
              },
            ),
          ),
          SizedBox(
            height: 48,
            child: ListView(
              key: const ValueKey('filter-bar'),
              scrollDirection: Axis.horizontal,
              padding: const EdgeInsets.symmetric(horizontal: 16),
              children: [
                _FilterMenu<String>(
                  key: const ValueKey('filter-region'),
                  icon: Icons.place_outlined,
                  label: f.countryCode == null
                      ? 'Region'
                      : _countryLabel(f.countryCode!),
                  active: f.countryCode != null,
                  options: [
                    ('', 'Any region'),
                    for (final c in regions)
                      (
                        c,
                        c == _region?.toUpperCase()
                            ? '${_countryLabel(c)} (your region)'
                            : _countryLabel(c),
                      ),
                  ],
                  onSelected: (c) => _setFilter(
                    f.copyWith(countryCode: () => c.isEmpty ? null : c),
                  ),
                ),
                _FilterMenu<String>(
                  key: const ValueKey('filter-language'),
                  icon: Icons.translate,
                  label: f.language ?? 'Language',
                  active: f.language != null,
                  options: [
                    ('', 'Any language'),
                    for (final l in _languages) (l, l),
                  ],
                  onSelected: (l) => _setFilter(
                    f.copyWith(language: () => l.isEmpty ? null : l),
                  ),
                ),
                _FilterMenu<int>(
                  key: const ValueKey('filter-quality'),
                  icon: Icons.high_quality_outlined,
                  label: f.minBitrate == 0
                      ? 'Quality'
                      : '≥ ${f.minBitrate} kbps',
                  active: f.minBitrate > 0,
                  options: [
                    for (final b in _bitrates)
                      (b, b == 0 ? 'Any quality' : 'At least $b kbps'),
                  ],
                  onSelected: (b) => _setFilter(f.copyWith(minBitrate: b)),
                ),
                _FilterMenu<StationSort>(
                  key: const ValueKey('filter-sort'),
                  icon: Icons.sort,
                  label: f.sort.label,
                  active: f.sort != StationSort.popular,
                  options: [for (final s in StationSort.values) (s, s.label)],
                  onSelected: (s) => _setFilter(f.copyWith(sort: s)),
                ),
                Padding(
                  padding: const EdgeInsets.only(right: 8),
                  child: FilterChip(
                    avatar: const Icon(Icons.lock_outline, size: 18),
                    label: const Text('HTTPS only'),
                    tooltip: 'Only encrypted streams',
                    selected: f.httpsOnly,
                    onSelected: (v) => _setFilter(f.copyWith(httpsOnly: v)),
                  ),
                ),
              ],
            ),
          ),
          SizedBox(
            height: 44,
            child: ListView(
              key: const ValueKey('browse-chips'),
              scrollDirection: Axis.horizontal,
              padding: const EdgeInsets.symmetric(horizontal: 16),
              children: [
                for (final tag in [null, ..._tags])
                  Padding(
                    padding: const EdgeInsets.only(right: 8),
                    child: ChoiceChip(
                      label: Text(tag ?? 'All genres'),
                      selected: f.tag == tag,
                      onSelected: (_) => _setFilter(f.copyWith(tag: () => tag)),
                    ),
                  ),
              ],
            ),
          ),
          if (_busy) const LinearProgressIndicator(minHeight: 2),
          Expanded(
            child: results == null
                ? _Notice(error: _error, online: _online, snapshot: _snapshot)
                : results.isEmpty
                ? const Center(child: Text('No stations match these filters'))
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
                        _Attribution(
                          snapshot: _online ? '' : _snapshot,
                          online: _online,
                        ),
                      ],
                    ),
                    onPlay: _play,
                    onSave: _save,
                    source: _online
                        ? 'From the live Radio Browser directory.'
                        : 'From the bundled Radio Browser snapshot'
                              '${_snapshot.isEmpty ? '' : ' of $_snapshot'}.',
                  ),
          ),
        ],
      ),
    );
  }
}

/// A chip that opens a menu of choices; long lists scroll.
class _FilterMenu<T> extends StatelessWidget {
  final IconData icon;
  final String label;
  final bool active;
  final List<(T, String)> options;
  final ValueChanged<T> onSelected;
  const _FilterMenu({
    super.key,
    required this.icon,
    required this.label,
    required this.active,
    required this.options,
    required this.onSelected,
  });

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.only(right: 8),
    child: PopupMenuButton<T>(
      tooltip: label,
      onSelected: onSelected,
      constraints: const BoxConstraints(maxHeight: 420, minWidth: 180),
      itemBuilder: (_) => [
        for (final (value, text) in options)
          PopupMenuItem(value: value, child: Text(text)),
      ],
      child: IgnorePointer(
        child: FilterChip(
          avatar: Icon(icon, size: 18),
          label: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Text(label),
              const Icon(Icons.arrow_drop_down, size: 18),
            ],
          ),
          selected: active,
          showCheckmark: false,
          onSelected: (_) {},
        ),
      ),
    ),
  );
}

/// A list on phones, a card grid on wider screens (tablets, desktop).
/// Tapping a station shows its details; the play button tries it at once.
class _Results extends StatelessWidget {
  final List<DirectoryStation> results;
  final Set<String> saved;
  final bool canPlay;
  final Widget footer;
  final void Function(DirectoryStation) onPlay;
  final void Function(DirectoryStation) onSave;
  final String source;
  const _Results({
    required this.results,
    required this.saved,
    required this.canPlay,
    required this.footer,
    required this.onPlay,
    required this.onSave,
    required this.source,
  });

  @override
  Widget build(BuildContext context) => LayoutBuilder(
    builder: (context, constraints) {
      final grid = constraints.maxWidth >= 600;
      Widget tile(DirectoryStation station) {
        final isSaved = saved.contains(station.streamUrl.toString());
        final item = ListTile(
          key: ValueKey('directory-${station.uuid}'),
          leading: StationAvatar(station: station),
          title: Text(
            station.name,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
          ),
          subtitle: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            mainAxisSize: MainAxisSize.min,
            children: [
              const SizedBox(height: 2),
              StationBadges(station: station),
              if (station.tags.isNotEmpty)
                Text(
                  station.tags.take(3).join(', '),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                ),
            ],
          ),
          onTap: () => showStationDetails(
            context,
            station: station,
            saved: isSaved,
            onPlay: canPlay ? () => onPlay(station) : null,
            onSave: () => onSave(station),
            source: source,
          ),
          trailing: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              if (canPlay)
                IconButton(
                  tooltip: 'Play ${station.name}',
                  icon: const Icon(Icons.play_circle_outline),
                  onPressed: () => onPlay(station),
                ),
              IconButton(
                tooltip: isSaved ? 'In your stations' : 'Add to your stations',
                icon: Icon(isSaved ? Icons.check_circle : Icons.add_circle),
                onPressed: isSaved ? null : () => onSave(station),
              ),
            ],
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
                  maxCrossAxisExtent: 420,
                  mainAxisExtent: 104,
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
              ? 'Browse the live community Radio Browser directory. Your '
                    'filters and IP address are sent to its servers; '
                    'playing a result also tells the directory that the '
                    'station was played. Nothing from your library is sent.'
              : 'Browse the most played stations of the community Radio '
                    'Browser directory, bundled with the app. Filtering sends '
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
  final bool online;
  const _Attribution({this.snapshot = '', this.online = false});
  @override
  Widget build(BuildContext context) => Text(
    '${online ? 'Online: your filters and IP address are sent to '
              'radio-browser.info. ' : ''}'
    'Station data: radio-browser.info, maintained by its community'
    '${snapshot.isEmpty ? '' : ' (snapshot $snapshot, public domain)'}. '
    'Stations are not checked or endorsed by CrisperPlayer.',
    textAlign: TextAlign.center,
    style: Theme.of(context).textTheme.bodySmall,
  );
}
