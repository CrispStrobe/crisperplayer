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
    PlaybackStatus.playing => svc.liveTitle ?? 'Live',
    _ => svc.liveTitle == null ? 'Paused' : 'Paused · ${svc.liveTitle}',
  };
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
                IconButton(
                  tooltip: st.isPlaying ? 'Stop' : 'Play',
                  icon: Icon(
                    st.isPlaying
                        ? Icons.stop_rounded
                        : Icons.play_arrow_rounded,
                  ),
                  onPressed: () => st.isPlaying ? svc.pause() : svc.play(),
                ),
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
