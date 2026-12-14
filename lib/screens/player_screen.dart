import 'dart:io';

import 'package:flutter/services.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../providers/providers.dart';
import '../services/audio/playback_service.dart';
import '../services/db/app_database.dart';
import '../services/transcription/transcription_service.dart';
import '../utils/format.dart';
import '../widgets/chapter_tile.dart';
import '../widgets/chapter_progress.dart';
import '../widgets/playback_seek_slider.dart';
import '../widgets/audio_waveform_panel.dart';
import '../widgets/jump_to_time_dialog.dart';
import '../widgets/volume_control.dart';
import '../widgets/airplay_button.dart';
import '../widgets/sleep_timer_sheet.dart';
import '../widgets/speed_sheet.dart';
import '../widgets/chapter_list_sheet.dart';
import '../widgets/book_details_sheet.dart';
import '../widgets/book_preferences_sheet.dart';
import '../widgets/queue_sheet.dart';
import '../widgets/return_trail_sheet.dart';
import '../widgets/listening_coverage_sheet.dart';
import '../widgets/transcript_sheet.dart';

class PlayerScreen extends ConsumerStatefulWidget {
  final String bookId;
  const PlayerScreen({super.key, required this.bookId});
  @override
  ConsumerState<PlayerScreen> createState() => _PlayerScreenState();
}

class _PlayerScreenState extends ConsumerState<PlayerScreen> {
  PopupMenuItem<String> _transcriptionItem() {
    final job = ref.read(transcriptionProvider).job;
    if (job == null) {
      return const PopupMenuItem(
        value: 'transcribe',
        child: Text('Transcribe on this device'),
      );
    }
    if (job.bookId != widget.bookId) {
      return const PopupMenuItem(
        enabled: false,
        child: Text('Transcribing another book…'),
      );
    }
    return PopupMenuItem(
      value: 'transcribeCancel',
      child: Text(
        job.within > 0
            ? 'Cancel transcription (${(job.progress * 100).floor()} %)'
            : 'Cancel transcription '
                  '(${job.track} of ${job.tracks} tracks done)',
      ),
    );
  }

  /// Runs in the background; playback and bookmarks stay usable meanwhile.
  Future<void> _transcribe() async {
    final messenger = ScaffoldMessenger.of(context);
    final transcriber = ref.read(transcriptionProvider);
    final bookId = widget.bookId;
    messenger.showSnackBar(
      const SnackBar(
        content: Text(
          'Transcribing on this device. Keep listening; cancel from the menu.',
        ),
      ),
    );
    try {
      final count = await transcriber.transcribe(bookId);
      ref.invalidate(transcriptProvider(bookId));
      messenger.showSnackBar(
        SnackBar(content: Text('Transcript ready: $count lines.')),
      );
    } on TranscriptionCancelled {
      messenger.showSnackBar(
        const SnackBar(content: Text('Transcription cancelled.')),
      );
    } catch (e) {
      messenger.showSnackBar(
        SnackBar(
          content: Text(
            'Could not transcribe: ${e is StateError ? e.message : e}',
          ),
        ),
      );
    }
  }

  bool _showChapters = false;
  bool _ready = false;
  String? _pendingNavigation;

  Future<void> _openRequestedBook() async {
    if (!mounted) return;
    final requested = widget.bookId;
    final svc = ref.read(playbackProvider);
    try {
      if (svc.currentBookId != requested) await svc.loadBook(requested);
      if (mounted && widget.bookId == requested) setState(() => _ready = true);
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(
          context,
        ).showSnackBar(SnackBar(content: Text('Load failed: $e')));
      }
    }
  }

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) => _openRequestedBook());
  }

  @override
  void didUpdateWidget(covariant PlayerScreen oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.bookId != widget.bookId) {
      _ready = false;
      _pendingNavigation = null;
      WidgetsBinding.instance.addPostFrameCallback((_) => _openRequestedBook());
    }
  }

  @override
  Widget build(BuildContext context) {
    final svc = ref.watch(playbackProvider);
    final bookAsync = ref.watch(bookProvider(widget.bookId));
    final chaptersAsync = ref.watch(chaptersProvider(widget.bookId));
    final bookmarksAsync = ref.watch(bookmarksProvider(widget.bookId));

    return bookAsync.when(
      data: (book) {
        if (book == null) {
          return Scaffold(
            appBar: AppBar(title: const Text('Not found')),
            body: const Center(child: Text('Book not found')),
          );
        }
        final music = book.mediaType == 'music';
        return StreamBuilder(
          stream: svc.stateStream,
          initialData: svc.state,
          builder: (ctx, snap) {
            final active = svc.currentBookId;
            if (_ready &&
                active != null &&
                active != widget.bookId &&
                _pendingNavigation != active) {
              _pendingNavigation = active;
              WidgetsBinding.instance.addPostFrameCallback((_) {
                _pendingNavigation = null;
                if (context.mounted && svc.currentBookId == active) {
                  context.replace('/player/$active');
                }
              });
            }
            final st = snap.data ?? svc.state;
            // Albums seek and show progress per track; audiobooks show the
            // whole long-form timeline.
            final wholeDuration = music ? null : svc.bookDuration;
            final displayDuration = wholeDuration ?? st.duration;
            final displayPosition = wholeDuration == null
                ? st.position
                : svc.bookPosition;
            final remaining = Duration(
              milliseconds:
                  ((displayDuration.inMilliseconds -
                                  displayPosition.inMilliseconds)
                              .clamp(0, displayDuration.inMilliseconds) /
                          st.speed)
                      .ceil(),
            );
            final displayProgress = displayDuration.inMilliseconds == 0
                ? 0.0
                : (displayPosition.inMilliseconds /
                          displayDuration.inMilliseconds)
                      .clamp(0.0, 1.0);
            final hasCover = book.coverPath.isNotEmpty;
            final cs = Theme.of(context).colorScheme;
            final chapters = chaptersAsync.value ?? <Chapter>[];
            final currentChapter = _currentChapter(chapters, svc.bookPosition);
            final coverSize = (MediaQuery.sizeOf(context).height * 0.20).clamp(
              64.0,
              160.0,
            );

            return Focus(
              autofocus: true,
              onKeyEvent: (node, event) {
                if (event is! KeyDownEvent) return KeyEventResult.ignored;
                final focused = FocusManager.instance.primaryFocus?.context;
                if (focused?.findAncestorWidgetOfExactType<EditableText>() !=
                    null) {
                  return KeyEventResult.ignored;
                }
                Future<void>? command;
                final key = event.logicalKey;
                if (key == LogicalKeyboardKey.space) {
                  command = st.isPlaying ? svc.pause() : svc.play();
                }
                if (key == LogicalKeyboardKey.arrowLeft) {
                  command = HardwareKeyboard.instance.isShiftPressed
                      ? (music ? svc.previousTrack() : svc.previousChapter())
                      : svc.skipBack();
                }
                if (key == LogicalKeyboardKey.arrowRight) {
                  command = HardwareKeyboard.instance.isShiftPressed
                      ? (music ? svc.nextTrack() : svc.nextChapter())
                      : svc.skipForward();
                }
                if (!music &&
                    key == LogicalKeyboardKey.keyB &&
                    !HardwareKeyboard.instance.isMetaPressed &&
                    !HardwareKeyboard.instance.isControlPressed) {
                  command = svc.addManualBookmark().then<void>((_) {});
                }
                if (command == null) return KeyEventResult.ignored;
                command.catchError((Object e) {
                  if (context.mounted) {
                    ScaffoldMessenger.of(
                      context,
                    ).showSnackBar(SnackBar(content: Text(e.toString())));
                  }
                });
                return KeyEventResult.handled;
              },
              child: Scaffold(
                appBar: AppBar(
                  title: Text(
                    book.title,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                  ),
                  actions: [
                    const AirPlayButton(),
                    IconButton(
                      icon: const Icon(Icons.bedtime_outlined),
                      tooltip: 'Sleep timer',
                      onPressed: () => showSleepTimerSheet(context, svc),
                    ),
                    IconButton(
                      icon: const Icon(Icons.speed),
                      tooltip: 'Speed',
                      onPressed: () => showSpeedSheet(context, svc),
                    ),
                    if (!music)
                      TranscriptButton(bookId: widget.bookId, svc: svc),
                    if (!music)
                      IconButton(
                        icon: const Icon(Icons.bookmark_border),
                        tooltip: 'Bookmarks',
                        onPressed: () =>
                            context.push('/bookmarks/${widget.bookId}'),
                      ),
                    PopupMenuButton<String>(
                      onSelected: (v) async {
                        if (v == 'shortcuts') {
                          showDialog<void>(
                            context: context,
                            builder: (_) => const AlertDialog(
                              title: Text('Keyboard shortcuts'),
                              content: Text(
                                'Space: play / pause\nLeft / right: skip backward / forward\nShift + left / right: previous / next chapter\nB: add bookmark',
                              ),
                            ),
                          );
                          return;
                        }
                        if (v == 'edit') {
                          await showBookDetails(context, book);
                          return;
                        }
                        if (v == 'preferences') {
                          await showBookPreferences(context, book);
                          return;
                        }
                        if (v == 'transcribe') {
                          _transcribe();
                          return;
                        }
                        if (v == 'transcribeCancel') {
                          ref.read(transcriptionProvider).cancel();
                          return;
                        }
                        if (v == 'queue') {
                          await showQueue(context);
                          return;
                        }
                        if (v == 'loopA' || v == 'loopB' || v == 'loopClear') {
                          final messenger = ScaffoldMessenger.of(context);
                          try {
                            if (v == 'loopA') {
                              final a = await svc.setLoopStart();
                              messenger.showSnackBar(
                                SnackBar(
                                  content: Text(
                                    'A marked at ${formatDuration(a)}. '
                                    'Mark B where the passage ends.',
                                  ),
                                ),
                              );
                            } else if (v == 'loopB') {
                              await svc.setLoopEnd();
                            } else {
                              svc.clearLoop();
                            }
                          } catch (e) {
                            messenger.showSnackBar(
                              SnackBar(
                                content: Text(
                                  e is StateError ? e.message : '$e',
                                ),
                              ),
                            );
                          }
                          if (mounted) setState(() {});
                          return;
                        }
                        if (v == 'refreshChapters') {
                          try {
                            final refreshed = await svc.refreshChapters(
                              widget.bookId,
                            );
                            if (context.mounted) {
                              ScaffoldMessenger.of(context).showSnackBar(
                                SnackBar(
                                  content: Text(
                                    refreshed
                                        ? 'Chapters updated'
                                        : 'No embedded chapters found',
                                  ),
                                ),
                              );
                            }
                          } catch (e) {
                            if (context.mounted) {
                              ScaffoldMessenger.of(context).showSnackBar(
                                SnackBar(
                                  content: Text(
                                    'Could not reload chapters: $e',
                                  ),
                                ),
                              );
                            }
                          }
                        }
                        if (!context.mounted) return;
                        if (v == 'chapters') {
                          setState(() => _showChapters = !_showChapters);
                        }
                        if (v == 'chaptersSheet') {
                          showChapterListSheet(
                            context,
                            chapters: chapters,
                            position: st.position,
                            svc: svc,
                          );
                        }
                      },
                      itemBuilder: (_) => [
                        const PopupMenuItem(
                          value: 'shortcuts',
                          child: Text('Keyboard shortcuts'),
                        ),
                        PopupMenuItem(
                          value: 'edit',
                          child: Text(
                            music ? 'Edit album details' : 'Edit book details',
                          ),
                        ),
                        PopupMenuItem(
                          value: 'preferences',
                          child: Text(
                            music
                                ? 'Playback for this album'
                                : 'Playback for this book',
                          ),
                        ),
                        const PopupMenuItem(
                          value: 'queue',
                          child: Text('Up next'),
                        ),
                        if (!music && TranscriptionService.supported)
                          _transcriptionItem(),
                        if (!music) ...[
                          if (svc.loopStart == null || svc.loopEnd != null)
                            const PopupMenuItem(
                              value: 'loopA',
                              child: Text('A–B replay: mark A here'),
                            )
                          else
                            const PopupMenuItem(
                              value: 'loopB',
                              child: Text('A–B replay: mark B here'),
                            ),
                          if (svc.loopStart != null)
                            const PopupMenuItem(
                              value: 'loopClear',
                              child: Text('Stop A–B replay'),
                            ),
                          const PopupMenuItem(
                            value: 'refreshChapters',
                            child: Text('Reload embedded chapters'),
                          ),
                          PopupMenuItem(
                            value: 'chapters',
                            child: Text(
                              _showChapters
                                  ? 'Hide chapters'
                                  : 'Show inline chapters',
                            ),
                          ),
                          const PopupMenuItem(
                            value: 'chaptersSheet',
                            child: Text('Open chapter list'),
                          ),
                        ],
                      ],
                    ),
                  ],
                ),
                bottomNavigationBar: Material(
                  color: cs.surfaceContainerLow,
                  child: SafeArea(
                    top: false,
                    child: Padding(
                      padding: const EdgeInsets.fromLTRB(16, 4, 16, 8),
                      child: Column(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          if (!music && svc.loopStart != null)
                            _LoopChip(svc: svc),
                          // Chapter progress with markers + slider
                          if (chapters.isNotEmpty &&
                              wholeDuration != null &&
                              wholeDuration != Duration.zero)
                            ChapterProgressBar(
                              position: displayPosition,
                              duration: displayDuration,
                              chapters: chapters,
                              onSeek: (d) => svc.seekBook(d),
                              step: Duration(seconds: svc.seekSeconds),
                            )
                          else
                            PlaybackSeekSlider(
                              position: displayPosition,
                              duration: displayDuration,
                              step: Duration(seconds: svc.seekSeconds),
                              onSeek: wholeDuration == null
                                  ? svc.seek
                                  : svc.seekBook,
                            ),

                          SizedBox(
                            width: double.infinity,
                            child: Row(
                              children: [
                                Expanded(
                                  child: Wrap(
                                    children: [
                                      TextButton.icon(
                                        key: const ValueKey(
                                          'edit-playback-time',
                                        ),
                                        icon: const Icon(
                                          Icons.edit_outlined,
                                          size: 16,
                                        ),
                                        label: Text(
                                          formatDuration(displayPosition),
                                        ),
                                        style: TextButton.styleFrom(
                                          minimumSize: const Size(48, 48),
                                        ),
                                        onPressed:
                                            displayDuration > Duration.zero
                                            ? () async {
                                                final target =
                                                    await showJumpToTimeDialog(
                                                      context,
                                                      position: displayPosition,
                                                      duration: displayDuration,
                                                      wholeBook:
                                                          wholeDuration != null,
                                                    );
                                                if (target == null ||
                                                    !context.mounted ||
                                                    svc.currentBookId !=
                                                        widget.bookId) {
                                                  return;
                                                }
                                                if (wholeDuration == null) {
                                                  await svc.seek(target);
                                                } else {
                                                  await svc.seekBook(target);
                                                }
                                              }
                                            : null,
                                      ),
                                      VolumeControlButton(
                                        playback: svc,
                                        volume: st.volume,
                                      ),
                                    ],
                                  ),
                                ),
                                const SizedBox(width: 8),
                                Expanded(
                                  child: Text(
                                    '${(displayProgress * 100).toStringAsFixed(0)}% • ${formatDuration(remaining)} left',
                                    style: const TextStyle(fontSize: 12),
                                    textAlign: TextAlign.end,
                                  ),
                                ),
                              ],
                            ),
                          ),
                          if (music)
                            Row(
                              children: [
                                IconButton(
                                  icon: const Icon(Icons.shuffle),
                                  tooltip: svc.shuffleEnabled
                                      ? 'Shuffle on'
                                      : 'Shuffle off',
                                  color: svc.shuffleEnabled ? cs.primary : null,
                                  onPressed: () =>
                                      svc.setShuffle(!svc.shuffleEnabled),
                                ),
                                const Spacer(),
                                TextButton.icon(
                                  onPressed: svc.cycleRepeatMode,
                                  icon: Icon(
                                    svc.repeatMode == 'one'
                                        ? Icons.repeat_one
                                        : Icons.repeat,
                                  ),
                                  label: Text(switch (svc.repeatMode) {
                                    'all' => 'Repeat album',
                                    'one' => 'Repeat track',
                                    _ => 'Repeat off',
                                  }),
                                ),
                              ],
                            ),
                          const SizedBox(height: 12),

                          // Transport controls
                          Row(
                            mainAxisAlignment: MainAxisAlignment.spaceEvenly,
                            children: [
                              IconButton(
                                icon: const Icon(Icons.skip_previous),
                                iconSize: 36,
                                tooltip: music
                                    ? 'Previous track'
                                    : 'Previous chapter',
                                onPressed: () => music
                                    ? svc.previousTrack()
                                    : svc.previousChapter(),
                              ),
                              IconButton(
                                icon: const Icon(Icons.replay),
                                iconSize: 36,
                                tooltip: 'Skip back ${svc.seekSeconds} seconds',
                                onPressed: () => svc.skipBack(),
                              ),
                              FilledButton(
                                key: const ValueKey('player-play-pause'),
                                style: FilledButton.styleFrom(
                                  shape: const CircleBorder(),
                                  padding: const EdgeInsets.all(18),
                                ),
                                onPressed: () =>
                                    st.isPlaying ? svc.pause() : svc.play(),
                                child: Icon(
                                  st.isPlaying ? Icons.pause : Icons.play_arrow,
                                  semanticLabel: st.isPlaying
                                      ? 'Pause'
                                      : 'Play',
                                  size: 36,
                                ),
                              ),
                              IconButton(
                                icon: const Icon(Icons.forward),
                                iconSize: 36,
                                tooltip:
                                    'Skip forward ${svc.seekSeconds} seconds',
                                onPressed: () => svc.skipForward(),
                              ),
                              IconButton(
                                icon: const Icon(Icons.skip_next),
                                iconSize: 36,
                                tooltip: music ? 'Next track' : 'Next chapter',
                                onPressed: () =>
                                    music ? svc.nextTrack() : svc.nextChapter(),
                              ),
                            ],
                          ),
                          const SizedBox(height: 12),
                        ],
                      ),
                    ),
                  ),
                ),
                body: Column(
                  children: [
                    Expanded(
                      child: SingleChildScrollView(
                        padding: const EdgeInsets.all(16),
                        child: Column(
                          children: [
                            if (!music) ...[
                              ReturnTrailCard(
                                playback: svc,
                                bookId: widget.bookId,
                              ),
                              const SizedBox(height: 8),
                              ListeningCoverageCard(
                                playback: svc,
                                bookId: widget.bookId,
                              ),
                              const SizedBox(height: 16),
                            ],
                            // Cover with waveform overlay
                            SizedBox(
                              width: coverSize,
                              height: coverSize,
                              child: Container(
                                decoration: BoxDecoration(
                                  borderRadius: BorderRadius.circular(18),
                                  color: cs.primaryContainer,
                                  boxShadow: [
                                    BoxShadow(
                                      color: Colors.black.withValues(
                                        alpha: 0.12,
                                      ),
                                      blurRadius: 16,
                                      offset: const Offset(0, 6),
                                    ),
                                  ],
                                ),
                                clipBehavior: Clip.antiAlias,
                                child: Stack(
                                  fit: StackFit.expand,
                                  children: [
                                    hasCover
                                        ? Image.file(
                                            File(book.coverPath),
                                            fit: BoxFit.cover,
                                            errorBuilder: (_, _, _) => Center(
                                              child: Icon(
                                                music
                                                    ? Icons.album
                                                    : Icons.menu_book,
                                                size: 96,
                                                color: cs.onPrimaryContainer,
                                              ),
                                            ),
                                          )
                                        : Center(
                                            child: Icon(
                                              music
                                                  ? Icons.album
                                                  : Icons.menu_book,
                                              size: 96,
                                              color: cs.onPrimaryContainer,
                                            ),
                                          ),
                                    // playback indicator overlay
                                    Positioned(
                                      right: 12,
                                      top: 12,
                                      child: Container(
                                        padding: const EdgeInsets.symmetric(
                                          horizontal: 10,
                                          vertical: 6,
                                        ),
                                        decoration: BoxDecoration(
                                          color: Colors.black.withValues(
                                            alpha: 0.55,
                                          ),
                                          borderRadius: BorderRadius.circular(
                                            20,
                                          ),
                                        ),
                                        child: Row(
                                          mainAxisSize: MainAxisSize.min,
                                          children: [
                                            Icon(
                                              st.isPlaying
                                                  ? Icons.graphic_eq
                                                  : Icons.pause,
                                              size: 14,
                                              color: Colors.white,
                                            ),
                                            const SizedBox(width: 6),
                                            Text(
                                              st.isPlaying
                                                  ? 'Playing'
                                                  : 'Paused',
                                              style: const TextStyle(
                                                color: Colors.white,
                                                fontSize: 11,
                                                fontWeight: FontWeight.w600,
                                              ),
                                            ),
                                          ],
                                        ),
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                            ),
                            const SizedBox(height: 16),
                            Text(
                              book.title,
                              maxLines: 2,
                              overflow: TextOverflow.ellipsis,
                              textAlign: TextAlign.center,
                              style: const TextStyle(
                                fontSize: 18,
                                fontWeight: FontWeight.bold,
                              ),
                            ),
                            Text(
                              music
                                  ? (book.albumArtist.isNotEmpty
                                        ? book.albumArtist
                                        : book.author)
                                  : book.author,
                              style: TextStyle(
                                color: Theme.of(context)
                                    .textTheme
                                    .bodySmall
                                    ?.color
                                    ?.withValues(alpha: 0.7),
                              ),
                            ),
                            if (music) ...[
                              const SizedBox(height: 4),
                              Text(
                                svc.currentTrackTitle ??
                                    'Track ${st.currentIndex + 1}',
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: const TextStyle(
                                  fontWeight: FontWeight.w600,
                                ),
                              ),
                            ],
                            const SizedBox(height: 8),

                            // Current chapter
                            if (!music && chapters.isNotEmpty)
                              Container(
                                padding: const EdgeInsets.symmetric(
                                  horizontal: 12,
                                  vertical: 6,
                                ),
                                decoration: BoxDecoration(
                                  color: cs.secondaryContainer,
                                  borderRadius: BorderRadius.circular(20),
                                ),
                                child: Row(
                                  mainAxisSize: MainAxisSize.min,
                                  children: [
                                    Icon(
                                      Icons.menu_book_outlined,
                                      size: 14,
                                      color: cs.onSecondaryContainer,
                                    ),
                                    const SizedBox(width: 6),
                                    Flexible(
                                      child: Text(
                                        currentChapter?.title ?? 'Chapter',
                                        maxLines: 1,
                                        overflow: TextOverflow.ellipsis,
                                        style: TextStyle(
                                          color: cs.onSecondaryContainer,
                                          fontWeight: FontWeight.w600,
                                          fontSize: 12,
                                        ),
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                            const SizedBox(height: 6),

                            // Sleep timer chips
                            if (svc.sleepRemaining != Duration.zero ||
                                svc.isWaitingForChapterEnd)
                              Wrap(
                                spacing: 6,
                                children: [
                                  if (svc.sleepRemaining != Duration.zero &&
                                      !svc.isWaitingForChapterEnd)
                                    Chip(
                                      label: Text(
                                        'Sleep in ${formatDuration(svc.sleepRemaining)}',
                                      ),
                                      onDeleted: () => svc.cancelSleepTimer(),
                                      deleteIcon: const Icon(
                                        Icons.close,
                                        size: 16,
                                      ),
                                    ),
                                  if (svc.isWaitingForChapterEnd)
                                    Chip(
                                      label: Text(
                                        music
                                            ? 'Sleep: end of track'
                                            : 'Sleep: end of chapter',
                                      ),
                                      onDeleted: () => svc.cancelSleepTimer(),
                                      deleteIcon: const Icon(
                                        Icons.close,
                                        size: 16,
                                      ),
                                    ),
                                  if (svc.sleepEndOfChapter &&
                                      svc.sleepRemaining != Duration.zero &&
                                      !svc.isWaitingForChapterEnd)
                                    Chip(
                                      label: Text(
                                        'Sleep: ${formatDuration(svc.sleepRemaining)} → ${music ? 'end of track' : 'end of chapter'}',
                                      ),
                                      onDeleted: () => svc.cancelSleepTimer(),
                                      deleteIcon: const Icon(
                                        Icons.close,
                                        size: 16,
                                      ),
                                    ),
                                ],
                              ),

                            const SizedBox(height: 12),

                            // Waveform view
                            AudioWaveformPanel(
                              path: st.currentFile,
                              position: st.position,
                              duration: st.duration,
                              onSeek: svc.seek,
                              visible: svc.settings?.showWaveform ?? true,
                              onVisibilityChanged: (visible) => setState(() {
                                svc.settings?.showWaveform = visible;
                              }),
                            ),
                            const SizedBox(height: 8),

                            if (music) ...[
                              Align(
                                alignment: Alignment.centerLeft,
                                child: Text(
                                  'Tracks',
                                  style: Theme.of(
                                    context,
                                  ).textTheme.titleMedium,
                                ),
                              ),
                              _TrackList(
                                bookId: widget.bookId,
                                currentIndex: st.currentIndex,
                                onPlay: (i) => svc.playTrack(i),
                              ),
                            ],

                            // Quick chapter jump row
                            if (!music && chapters.isNotEmpty)
                              SizedBox(
                                height:
                                    MediaQuery.textScalerOf(context).scale(14) +
                                    32,
                                child: ListView.separated(
                                  scrollDirection: Axis.horizontal,
                                  itemCount: chapters.length,
                                  separatorBuilder: (_, _) =>
                                      const SizedBox(width: 8),
                                  itemBuilder: (ctx, i) {
                                    final ch = chapters[i];
                                    final isCur = currentChapter?.id == ch.id;
                                    return ChoiceChip(
                                      key: ValueKey('chapter-${ch.id}'),
                                      showCheckmark: false,
                                      label: Text(
                                        ch.title,
                                        maxLines: 1,
                                        overflow: TextOverflow.ellipsis,
                                      ),
                                      selected: isCur,
                                      onSelected: (_) async =>
                                          svc.seekChapter(ch),
                                      avatar: isCur
                                          ? Icon(
                                              Icons.play_arrow,
                                              size: 14,
                                              color: cs.primary,
                                            )
                                          : null,
                                    );
                                  },
                                ),
                              ),
                            if (!music && chapters.isNotEmpty)
                              TextButton.icon(
                                icon: const Icon(Icons.list, size: 16),
                                label: const Text('Show all chapters'),
                                onPressed: () => showChapterListSheet(
                                  context,
                                  chapters: chapters,
                                  position: st.position,
                                  svc: svc,
                                ),
                              ),

                            const SizedBox(height: 8),

                            // Speed presets wrap below the current speed at large text sizes.
                            Card(
                              child: Padding(
                                padding: const EdgeInsets.symmetric(
                                  horizontal: 12,
                                  vertical: 8,
                                ),
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Row(
                                      children: [
                                        const Icon(Icons.speed, size: 18),
                                        const SizedBox(width: 8),
                                        Expanded(
                                          child: Text(
                                            '${st.speed.toStringAsFixed(2)}×',
                                            semanticsLabel:
                                                'Playback speed ${st.speed.toStringAsFixed(2)} times',
                                            style: const TextStyle(
                                              fontWeight: FontWeight.bold,
                                            ),
                                          ),
                                        ),
                                        IconButton(
                                          icon: const Icon(
                                            Icons.tune,
                                            size: 18,
                                          ),
                                          tooltip: 'More speeds',
                                          onPressed: () =>
                                              showSpeedSheet(context, svc),
                                        ),
                                      ],
                                    ),
                                    Wrap(
                                      spacing: 6,
                                      runSpacing: 4,
                                      children: [
                                        for (final speed in [
                                          0.8,
                                          1.0,
                                          1.25,
                                          1.5,
                                          2.0,
                                        ])
                                          ChoiceChip(
                                            key: ValueKey('speed-$speed'),
                                            showCheckmark: false,
                                            label: Text(
                                              '$speed×',
                                              semanticsLabel:
                                                  '$speed times speed',
                                            ),
                                            selected:
                                                (st.speed - speed).abs() < 0.02,
                                            onSelected: (_) =>
                                                svc.setSpeed(speed),
                                          ),
                                      ],
                                    ),
                                  ],
                                ),
                              ),
                            ),
                            const SizedBox(height: 8),

                            // Bookmarks preview
                            if (!music)
                              bookmarksAsync.when(
                                data: (bms) {
                                  if (bms.isEmpty) {
                                    return const SizedBox.shrink();
                                  }
                                  return Column(
                                    crossAxisAlignment:
                                        CrossAxisAlignment.stretch,
                                    children: [
                                      Row(
                                        children: [
                                          const Expanded(
                                            child: Text(
                                              'Bookmarks',
                                              style: TextStyle(
                                                fontWeight: FontWeight.bold,
                                              ),
                                            ),
                                          ),
                                          TextButton(
                                            onPressed: () => context.push(
                                              '/bookmarks/${widget.bookId}',
                                            ),
                                            child: const Text('View all'),
                                          ),
                                        ],
                                      ),
                                      ...bms
                                          .take(3)
                                          .map(
                                            (bm) => ListTile(
                                              dense: true,
                                              leading: Icon(
                                                bm.kind == 'return-trail'
                                                    ? Icons.restore
                                                    : bm.kind == 'auto'
                                                    ? Icons.bookmark_border
                                                    : Icons.bookmark,
                                                size: 18,
                                              ),
                                              title: Text(
                                                bm.title,
                                                maxLines: 1,
                                              ),
                                              subtitle: Text(
                                                '${bm.kind == 'return-trail' ? 'Return Trail saved place · ' : ''}${formatDuration(Duration(milliseconds: bm.positionMs))}',
                                              ),
                                              onTap: () async =>
                                                  svc.seekBookmark(bm),
                                            ),
                                          ),
                                    ],
                                  );
                                },
                                loading: () => const SizedBox.shrink(),
                                error: (_, _) => const SizedBox.shrink(),
                              ),
                            const SizedBox(height: 12),

                            if (!music)
                              FilledButton.icon(
                                icon: const Icon(Icons.bookmark_add),
                                label: const Text('Add bookmark'),
                                onPressed: () async {
                                  final titleCtrl = TextEditingController(
                                    text:
                                        'Bookmark @ ${formatDuration(displayPosition)}',
                                  );
                                  final noteCtrl = TextEditingController();
                                  final ok = await showDialog<bool>(
                                    context: context,
                                    builder: (ctx) => AlertDialog(
                                      title: const Text('New bookmark'),
                                      content: Column(
                                        mainAxisSize: MainAxisSize.min,
                                        children: [
                                          TextField(
                                            controller: titleCtrl,
                                            decoration: const InputDecoration(
                                              labelText: 'Title',
                                            ),
                                          ),
                                          TextField(
                                            controller: noteCtrl,
                                            decoration: const InputDecoration(
                                              labelText: 'Note (optional)',
                                            ),
                                          ),
                                        ],
                                      ),
                                      actions: [
                                        TextButton(
                                          onPressed: () =>
                                              Navigator.pop(ctx, false),
                                          child: const Text('Cancel'),
                                        ),
                                        FilledButton(
                                          onPressed: () =>
                                              Navigator.pop(ctx, true),
                                          child: const Text('Save'),
                                        ),
                                      ],
                                    ),
                                  );
                                  if (ok == true) {
                                    await svc.addManualBookmark(
                                      title: titleCtrl.text,
                                      note: noteCtrl.text.isEmpty
                                          ? null
                                          : noteCtrl.text,
                                    );
                                    if (context.mounted) {
                                      ScaffoldMessenger.of(
                                        context,
                                      ).showSnackBar(
                                        const SnackBar(
                                          content: Text('Bookmark saved'),
                                        ),
                                      );
                                    }
                                  }
                                },
                              ),

                            if (!music && _showChapters) ...[
                              const Divider(height: 24),
                              const Align(
                                alignment: Alignment.centerLeft,
                                child: Text(
                                  'Chapters',
                                  style: TextStyle(fontWeight: FontWeight.bold),
                                ),
                              ),
                              ...chapters.map(
                                (ch) => ChapterTile(
                                  chapter: ch,
                                  isCurrent: currentChapter?.id == ch.id,
                                  onTap: () async => svc.seekChapter(ch),
                                ),
                              ),
                            ],
                          ],
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            );
          },
        );
      },
      loading: () => Scaffold(
        appBar: AppBar(),
        body: const Center(child: CircularProgressIndicator()),
      ),
      error: (e, st) => Scaffold(
        appBar: AppBar(),
        body: Center(child: Text('Error: $e')),
      ),
    );
  }

  Chapter? _currentChapter(List<Chapter> chapters, Duration position) {
    for (final chapter in chapters) {
      if (position.inMilliseconds >= chapter.startMs &&
          position.inMilliseconds < chapter.endMs) {
        return chapter;
      }
    }
    return chapters.isEmpty ? null : chapters.last;
  }
}

/// Music-only track list. Kept separate so audiobooks never open the track
/// query or hold its database stream while the player is on screen.
class _TrackList extends ConsumerWidget {
  final String bookId;
  final int currentIndex;
  final ValueChanged<int> onPlay;

  const _TrackList({
    required this.bookId,
    required this.currentIndex,
    required this.onPlay,
  });

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    return ref
        .watch(tracksProvider(bookId))
        .when(
          data: (tracks) => Column(
            children: [
              for (var i = 0; i < tracks.length; i++)
                ListTile(
                  key: ValueKey('player-track-$i'),
                  dense: true,
                  contentPadding: EdgeInsets.zero,
                  selected: currentIndex == i,
                  leading: Text(
                    tracks[i].trackNumber == null
                        ? '${i + 1}'
                        : '${tracks[i].trackNumber}',
                  ),
                  title: Text(
                    (tracks[i].trackTitle?.trim().isNotEmpty ?? false)
                        ? tracks[i].trackTitle!
                        : 'Track ${i + 1}',
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                  ),
                  subtitle: tracks[i].discNumber == null
                      ? null
                      : Text('Disc ${tracks[i].discNumber}'),
                  trailing: tracks[i].durationMs == null
                      ? null
                      : Text(
                          formatDuration(
                            Duration(milliseconds: tracks[i].durationMs!),
                          ),
                        ),
                  onTap: () => onPlay(i),
                ),
            ],
          ),
          loading: () => const Padding(
            padding: EdgeInsets.all(12),
            child: CircularProgressIndicator(),
          ),
          error: (error, _) => Text('Could not read tracks: $error'),
        );
  }
}

/// Shows a marked A, or the active A–B passage, with a way to stop it.
class _LoopChip extends StatelessWidget {
  final PlaybackService svc;

  const _LoopChip({required this.svc});

  @override
  Widget build(BuildContext context) {
    final a = svc.loopStart!, b = svc.loopEnd;
    final label = b == null
        ? 'A at ${formatDuration(a)} · mark B in the menu'
        : 'Replaying ${formatDuration(a)}–${formatDuration(b)}';
    return Align(
      alignment: Alignment.centerLeft,
      child: Semantics(
        liveRegion: true,
        child: InputChip(
          key: const Key('ab-loop-chip'),
          avatar: const Icon(Icons.repeat_one, size: 18),
          label: Text(label, overflow: TextOverflow.ellipsis),
          deleteButtonTooltipMessage: 'Stop A–B replay',
          onDeleted: svc.clearLoop,
        ),
      ),
    );
  }
}
