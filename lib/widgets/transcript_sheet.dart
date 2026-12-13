import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../providers/providers.dart';
import '../services/audio/playback_service.dart';
import '../services/podcast/podcast_extras.dart';

/// A downloaded episode's transcript (empty for every other book).
final transcriptProvider = FutureProvider.family<List<TranscriptCue>, String>(
  (ref, bookId) => ref.watch(podcastServiceProvider).transcriptFor(bookId),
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
    return IconButton(
      icon: const Icon(Icons.subtitles_outlined),
      tooltip: 'Transcript',
      onPressed: () => showModalBottomSheet<void>(
        context: context,
        isScrollControlled: true,
        showDragHandle: true,
        builder: (_) => TranscriptSheet(cues: cues, svc: svc),
      ),
    );
  }
}

/// The transcript follows playback; tapping a line plays from there.
class TranscriptSheet extends StatefulWidget {
  final List<TranscriptCue> cues;
  final PlaybackService svc;
  const TranscriptSheet({super.key, required this.cues, required this.svc});

  @override
  State<TranscriptSheet> createState() => _TranscriptSheetState();
}

class _TranscriptSheetState extends State<TranscriptSheet> {
  final _keys = <int, GlobalKey>{};
  int _shown = -1;
  bool _follow = true;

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
    final theme = Theme.of(context);
    return DraggableScrollableSheet(
      expand: false,
      initialChildSize: 0.7,
      maxChildSize: 0.95,
      builder: (context, controller) => StreamBuilder(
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
                    widget.svc.seekBook(cue.start);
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
      ),
    );
  }
}
