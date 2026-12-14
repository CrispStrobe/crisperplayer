import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

import '../models/playback_state.dart';
import '../services/audio/playback_service.dart';

/// Status text for a live station: what is on air, or why nothing is.
String liveStatusText(PlaybackService svc, PlaybackState state) {
  if (svc.isReconnecting) return 'Reconnecting…';
  return switch (state.status) {
    PlaybackStatus.loading => 'Connecting…',
    PlaybackStatus.error => state.error ?? 'The station could not be played',
    PlaybackStatus.playing =>
      svc.liveBehind == Duration.zero
          ? svc.liveTitle ?? 'Live'
          : [
              '${_clock(svc.liveBehind)} behind live',
              ?svc.liveTitle,
            ].join(' · '),
    _ => svc.liveTitle == null ? 'Paused' : 'Paused · ${svc.liveTitle}',
  };
}

String _clock(Duration d) =>
    '${d.inMinutes}:${(d.inSeconds % 60).toString().padLeft(2, '0')}';

/// Pauses a station that can be continued; any other one is stopped.
class LivePlayButton extends StatelessWidget {
  final PlaybackService svc;
  final bool playing, filled;
  const LivePlayButton({
    super.key,
    required this.svc,
    required this.playing,
    this.filled = false,
  });

  @override
  Widget build(BuildContext context) {
    final pause = svc.canRewindLive;
    final icon = Icon(
      !playing
          ? Icons.play_arrow_rounded
          : pause
          ? Icons.pause_rounded
          : Icons.stop_rounded,
    );
    final tooltip = !playing
        ? 'Play'
        : pause
        ? 'Pause'
        : 'Stop';
    void press() => playing ? svc.pause() : svc.play();
    return filled
        ? IconButton.filled(
            iconSize: 32,
            tooltip: tooltip,
            icon: icon,
            onPressed: press,
          )
        : IconButton(tooltip: tooltip, icon: icon, onPressed: press);
  }
}

/// Back, forward and return to the broadcast, where the station is kept.
class LiveRewindControls extends StatelessWidget {
  final PlaybackService svc;
  final Color? color;
  const LiveRewindControls({super.key, required this.svc, this.color});

  @override
  Widget build(BuildContext context) {
    if (!svc.canRewindLive) return const SizedBox.shrink();
    final behind = svc.liveBehind > Duration.zero;
    const step = Duration(seconds: 30);
    return Wrap(
      key: const ValueKey('live-rewind-controls'),
      crossAxisAlignment: WrapCrossAlignment.center,
      children: [
        IconButton(
          tooltip: 'Back 30 seconds',
          icon: const Icon(Icons.replay_30),
          color: color,
          onPressed: () => svc.rewindLive(step),
        ),
        if (behind) ...[
          IconButton(
            tooltip: 'Forward 30 seconds',
            icon: const Icon(Icons.forward_30),
            color: color,
            onPressed: () => svc.rewindLive(-step),
          ),
          TextButton.icon(
            icon: const Icon(Icons.sensors),
            label: const Text('Back to live'),
            onPressed: () => svc.goLive(),
          ),
        ],
      ],
    );
  }
}

/// A small "LIVE" badge. Live media has no position or duration to show.
class LiveBadge extends StatelessWidget {
  const LiveBadge({super.key});

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    return Semantics(
      label: 'Live',
      excludeSemantics: true,
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 1),
        decoration: BoxDecoration(
          color: cs.errorContainer,
          borderRadius: BorderRadius.circular(4),
        ),
        child: Text(
          'LIVE',
          style: TextStyle(
            fontSize: 10,
            fontWeight: FontWeight.w700,
            letterSpacing: .5,
            color: cs.onErrorContainer,
          ),
        ),
      ),
    );
  }
}

class LiveMiniPlayer extends StatelessWidget {
  final PlaybackService svc;
  const LiveMiniPlayer({super.key, required this.svc});

  @override
  Widget build(BuildContext context) {
    final station = svc.currentStation;
    if (station == null) return const SizedBox.shrink();
    final st = svc.state;
    final cs = Theme.of(context).colorScheme;
    final busy = st.status == PlaybackStatus.loading;
    return Material(
      key: const ValueKey('live-mini-player'),
      elevation: 8,
      color: cs.surfaceContainer,
      child: InkWell(
        onTap: () => context.push('/radio'),
        child: Padding(
          padding: const EdgeInsets.fromLTRB(8, 6, 4, 6),
          child: Row(
            children: [
              Container(
                width: 40,
                height: 40,
                decoration: BoxDecoration(
                  color: cs.primaryContainer,
                  borderRadius: BorderRadius.circular(8),
                ),
                child: Icon(
                  Icons.radio,
                  size: 20,
                  color: cs.onPrimaryContainer,
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        const LiveBadge(),
                        const SizedBox(width: 6),
                        Flexible(
                          child: Text(
                            station.name,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: const TextStyle(
                              fontWeight: FontWeight.w600,
                              fontSize: 13,
                            ),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 2),
                    Text(
                      liveStatusText(svc, st),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(
                        fontSize: 11,
                        color: cs.onSurfaceVariant,
                      ),
                    ),
                  ],
                ),
              ),
              if (busy)
                const Padding(
                  padding: EdgeInsets.all(12),
                  child: SizedBox(
                    width: 24,
                    height: 24,
                    child: CircularProgressIndicator(strokeWidth: 2),
                  ),
                )
              else
                LivePlayButton(svc: svc, playing: st.isPlaying),
              IconButton(
                icon: const Icon(Icons.close, size: 18),
                tooltip: 'Close radio',
                onPressed: () => svc.stopStation(),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
