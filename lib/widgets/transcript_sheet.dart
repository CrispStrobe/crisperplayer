import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../providers/providers.dart';
import '../services/audio/playback_service.dart';
import '../services/podcast/podcast_extras.dart';
import '../services/transcription/passage_search_service.dart';
import '../utils/format.dart';

/// A downloaded episode's transcript (empty for every other book).
final transcriptProvider = FutureProvider.family<List<TranscriptCue>, String>(
  (ref, bookId) => ref.watch(podcastServiceProvider).transcriptFor(bookId),
);

/// `generated` for an on-device transcript, `publisher`, or null.
final transcriptKindProvider = FutureProvider.family<String?, String>(
  (ref, bookId) => ref.watch(transcriptionProvider).transcriptKind(bookId),
);

/// Whether the book's transcript can be searched by meaning right now.
final passageIndexStateProvider =
    FutureProvider.family<PassageIndexState, String>(
      (ref, bookId) => ref.watch(passageSearchProvider).state(bookId),
    );

/// Shows a transcript button only when the book has one.
class TranscriptButton extends ConsumerWidget {
  final String bookId;
  final PlaybackService svc;
  const TranscriptButton({super.key, required this.bookId, required this.svc});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final cues = ref.watch(transcriptProvider(bookId)).value ?? const [];
    if (cues.isEmpty) return const SizedBox.shrink();
    final meaningReady =
        PassageSearchService.supported &&
        ref.watch(passageSearchProvider).isSetUp;
    return IconButton(
      icon: const Icon(Icons.subtitles_outlined),
      tooltip: 'Transcript',
      onPressed: () => showModalBottomSheet<void>(
        context: context,
        isScrollControlled: true,
        showDragHandle: true,
        builder: (_) => TranscriptSheet(
          cues: cues,
          svc: svc,
          generated:
              ref.read(transcriptKindProvider(bookId)).value == 'generated',
          onDelete: () async {
            await ref.read(transcriptionProvider).deleteGenerated(bookId);
            await ref.read(passageSearchProvider).delete(bookId);
            ref.invalidate(transcriptProvider(bookId));
            ref.invalidate(transcriptKindProvider(bookId));
            ref.invalidate(passageIndexStateProvider(bookId));
          },
          meaningIndexed:
              meaningReady &&
              ref.read(passageIndexStateProvider(bookId)).value ==
                  PassageIndexState.current,
          searchMeaning: meaningReady
              ? (query) => ref
                    .read(passageSearchProvider)
                    .search(query, bookId: bookId)
              : null,
          buildMeaningIndex: meaningReady
              ? () async {
                  await ref.read(passageSearchProvider).index(bookId);
                  ref.invalidate(passageIndexStateProvider(bookId));
                }
              : null,
          meaningProgress: () => ref.read(passageSearchProvider).progress,
          cancelMeaningIndex: () => ref.read(passageSearchProvider).cancel(),
        ),
      ),
    );
  }
}

/// The transcript follows playback; tapping a line plays from there.
class TranscriptSheet extends StatefulWidget {
  final List<TranscriptCue> cues;
  final PlaybackService svc;

  /// Made on this device, so it can be deleted here.
  final bool generated;
  final Future<void> Function()? onDelete;

  /// Where tapping a line goes; playback's book seek by default.
  final Future<void> Function(Duration)? onSeek;

  /// Search by meaning (CP-12), when an embedder is set up on this device.
  /// [meaningIndexed] says whether the current transcript is indexed;
  /// otherwise [buildMeaningIndex] offers to index it first.
  final bool meaningIndexed;
  final Future<List<PassageHit>> Function(String query)? searchMeaning;
  final Future<void> Function()? buildMeaningIndex;

  /// Indexing a long book takes minutes: how far it is (null if unknown),
  /// and how to stop it.
  final double? Function()? meaningProgress;
  final VoidCallback? cancelMeaningIndex;

  const TranscriptSheet({
    super.key,
    required this.cues,
    required this.svc,
    this.generated = false,
    this.onDelete,
    this.onSeek,
    this.meaningIndexed = false,
    this.searchMeaning,
    this.buildMeaningIndex,
    this.meaningProgress,
    this.cancelMeaningIndex,
  });

  Future<void> seek(Duration to) => (onSeek ?? svc.seekBook)(to);

  @override
  State<TranscriptSheet> createState() => _TranscriptSheetState();
}

class _TranscriptSheetState extends State<TranscriptSheet> {
  final _keys = <int, GlobalKey>{};
  int _shown = -1;
  bool _follow = true;
  final _search = TextEditingController();
  String _query = '';

  // Search by meaning: off until chosen; results arrive on submit.
  late bool _indexed = widget.meaningIndexed;
  bool _byMeaning = false;
  bool _busy = false;
  String? _meaningError;
  Timer? _ticker;
  List<PassageHit>? _hits;

  bool get _meaningAvailable =>
      widget.searchMeaning != null &&
      (_indexed || widget.buildMeaningIndex != null);

  Future<void> _runMeaning() async {
    final query = _search.text.trim();
    if (query.isEmpty || _busy) return;
    setState(() {
      _busy = true;
      _meaningError = null;
    });
    try {
      if (!_indexed) {
        _ticker = Timer.periodic(const Duration(milliseconds: 500), (_) {
          if (mounted) setState(() {});
        });
        await widget.buildMeaningIndex!();
        if (!mounted) return;
        setState(() => _indexed = true);
      }
      final hits = await widget.searchMeaning!(query);
      if (mounted) setState(() => _hits = hits);
    } catch (e) {
      if (mounted) {
        setState(() => _meaningError = e is StateError ? e.message : '$e');
      }
    } finally {
      _ticker?.cancel();
      if (mounted) setState(() => _busy = false);
    }
  }

  @override
  void dispose() {
    _ticker?.cancel();
    _search.dispose();
    super.dispose();
  }

  Widget _header(BuildContext context, int matches) => Padding(
    padding: const EdgeInsets.fromLTRB(16, 0, 16, 8),
    child: Row(
      children: [
        Expanded(
          child: TextField(
            key: const Key('transcript-search'),
            controller: _search,
            decoration: InputDecoration(
              isDense: true,
              prefixIcon: const Icon(Icons.search),
              hintText: _byMeaning
                  ? 'Describe what you are looking for'
                  : 'Search the transcript',
              helperText: _byMeaning
                  ? (_busy
                        ? (_indexed
                              ? 'Searching on this device…'
                              : 'Indexing on this device, once…')
                        : _meaningError ??
                              (_hits == null
                                  ? 'Press Enter to search by meaning'
                                  : '${_hits!.length} closest passages'))
                  : _query.isEmpty
                  ? (widget.generated ? 'Made on this device' : null)
                  : '$matches ${matches == 1 ? 'match' : 'matches'}',
              helperMaxLines: 3,
            ),
            textInputAction: TextInputAction.search,
            onChanged: (v) => setState(() {
              _query = v.trim().toLowerCase();
              if (v.trim().isEmpty) _hits = null;
            }),
            onSubmitted: (_) {
              if (_byMeaning) _runMeaning();
            },
          ),
        ),
        if (_meaningAvailable)
          IconButton(
            key: const Key('transcript-meaning'),
            tooltip: _byMeaning ? 'Search for words' : 'Search by meaning',
            isSelected: _byMeaning,
            icon: const Icon(Icons.manage_search),
            onPressed: _busy
                ? null
                : () => setState(() {
                    _byMeaning = !_byMeaning;
                    _hits = null;
                    _meaningError = null;
                    if (_byMeaning && _search.text.trim().isNotEmpty) {
                      _runMeaning();
                    }
                  }),
          ),
        if (widget.generated && widget.onDelete != null)
          IconButton(
            key: const Key('transcript-delete'),
            tooltip: 'Delete this transcript',
            icon: const Icon(Icons.delete_outline),
            onPressed: () async {
              final navigator = Navigator.of(context);
              final ok = await showDialog<bool>(
                context: context,
                builder: (context) => AlertDialog(
                  title: const Text('Delete the transcript?'),
                  content: const Text(
                    'The transcript made on this device is removed. The '
                    'audio, your place and your bookmarks stay.',
                  ),
                  actions: [
                    TextButton(
                      onPressed: () => Navigator.pop(context, false),
                      child: const Text('Cancel'),
                    ),
                    FilledButton(
                      onPressed: () => Navigator.pop(context, true),
                      child: const Text('Delete'),
                    ),
                  ],
                ),
              );
              if (ok != true) return;
              await widget.onDelete!();
              navigator.pop();
            },
          ),
      ],
    ),
  );

  /// Literal search: every line containing the text, with its time.
  Widget _results(ScrollController controller, List<int> matches) =>
      ListView.builder(
        controller: controller,
        padding: const EdgeInsets.fromLTRB(16, 0, 16, 24),
        itemCount: matches.length,
        itemBuilder: (context, i) {
          final cue = widget.cues[matches[i]];
          return ListTile(
            dense: true,
            leading: Text(formatDuration(cue.start)),
            title: Text(cue.text),
            onTap: () {
              setState(() {
                _follow = true;
                _query = '';
                _search.clear();
              });
              widget.seek(cue.start);
            },
          );
        },
      );

  /// Search by meaning: the closest passages, best first.
  Widget _passages(ScrollController controller, List<PassageHit> hits) =>
      ListView.builder(
        controller: controller,
        padding: const EdgeInsets.fromLTRB(16, 0, 16, 24),
        itemCount: hits.length,
        itemBuilder: (context, i) {
          final passage = hits[i].passage;
          return ListTile(
            dense: true,
            leading: Text(formatDuration(passage.start)),
            title: Text(passage.text),
            onTap: () {
              setState(() {
                _follow = true;
                _query = '';
                _hits = null;
                _search.clear();
              });
              widget.seek(passage.start);
            },
          );
        },
      );

  void _scrollTo(int index) {
    final ctx = _keys[index]?.currentContext;
    if (ctx == null) return;
    Scrollable.ensureVisible(
      ctx,
      alignment: 0.3,
      duration: const Duration(milliseconds: 250),
    );
  }

  @override
  Widget build(BuildContext context) {
    return DraggableScrollableSheet(
      expand: false,
      initialChildSize: 0.7,
      maxChildSize: 0.95,
      builder: (context, controller) {
        final matches = [
          if (_query.isNotEmpty && !_byMeaning)
            for (var i = 0; i < widget.cues.length; i++)
              if (widget.cues[i].text.toLowerCase().contains(_query)) i,
        ];
        return Column(
          children: [
            _header(context, matches.length),
            if (_busy)
              Row(
                children: [
                  Expanded(
                    child: LinearProgressIndicator(
                      value: _indexed ? null : widget.meaningProgress?.call(),
                      semanticsLabel: _indexed ? 'Searching' : 'Indexing',
                    ),
                  ),
                  if (!_indexed && widget.cancelMeaningIndex != null)
                    TextButton(
                      onPressed: widget.cancelMeaningIndex,
                      child: const Text('Cancel'),
                    ),
                ],
              ),
            Expanded(
              child: _byMeaning && _hits != null
                  ? _passages(controller, _hits!)
                  : _query.isNotEmpty && !_byMeaning
                  ? _results(controller, matches)
                  : _followingList(controller),
            ),
          ],
        );
      },
    );
  }

  Widget _followingList(ScrollController controller) {
    final theme = Theme.of(context);
    return StreamBuilder(
      stream: widget.svc.stateStream,
      builder: (context, _) {
        final current = PodcastExtras.cueAt(
          widget.cues,
          widget.svc.bookPosition,
        );
        if (current != _shown) {
          _shown = current;
          if (_follow && current >= 0) {
            WidgetsBinding.instance.addPostFrameCallback(
              (_) => _scrollTo(current),
            );
          }
        }
        return NotificationListener<UserScrollNotification>(
          onNotification: (_) {
            // Reading ahead pauses following until a line is tapped.
            if (_follow) setState(() => _follow = false);
            return false;
          },
          child: ListView.builder(
            controller: controller,
            padding: const EdgeInsets.fromLTRB(16, 0, 16, 24),
            itemCount: widget.cues.length,
            itemBuilder: (context, i) {
              final cue = widget.cues[i];
              final active = i == current;
              final showSpeaker =
                  cue.speaker.isNotEmpty &&
                  (i == 0 || widget.cues[i - 1].speaker != cue.speaker);
              return InkWell(
                key: _keys.putIfAbsent(i, GlobalKey.new),
                onTap: () {
                  setState(() => _follow = true);
                  widget.seek(cue.start);
                },
                child: Container(
                  padding: const EdgeInsets.symmetric(
                    vertical: 6,
                    horizontal: 8,
                  ),
                  decoration: BoxDecoration(
                    color: active ? theme.colorScheme.primaryContainer : null,
                    borderRadius: BorderRadius.circular(8),
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      if (showSpeaker)
                        Text(
                          cue.speaker,
                          style: theme.textTheme.labelMedium?.copyWith(
                            color: theme.colorScheme.primary,
                          ),
                        ),
                      Text(
                        cue.text,
                        style: active
                            ? theme.textTheme.bodyLarge?.copyWith(
                                fontWeight: FontWeight.w600,
                              )
                            : theme.textTheme.bodyLarge,
                      ),
                    ],
                  ),
                ),
              );
            },
          ),
        );
      },
    );
  }
}
