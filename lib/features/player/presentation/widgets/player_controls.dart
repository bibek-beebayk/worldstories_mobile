import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../../../../core/app_theme.dart';

class PlayerControls extends StatelessWidget {
  const PlayerControls({
    super.key,
    required this.isPlaying,
    required this.isBuffering,
    required this.hasPrevious,
    required this.hasNext,
    required this.onPrevious,
    required this.onRewind15,
    required this.onTogglePlay,
    required this.onForward30,
    required this.onNext,
  });

  final bool isPlaying;
  final bool isBuffering;
  final bool hasPrevious;
  final bool hasNext;
  final VoidCallback onPrevious;
  final VoidCallback onRewind15;
  final VoidCallback onTogglePlay;
  final VoidCallback onForward30;
  final VoidCallback onNext;

  void _withHaptic(VoidCallback action) {
    HapticFeedback.selectionClick();
    action();
  }

  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisAlignment: MainAxisAlignment.center,
      children: [
        Semantics(
          button: true,
          label: 'Previous track',
          enabled: hasPrevious,
          child: IconButton(
            iconSize: 30,
            icon: const Icon(Icons.skip_previous_rounded),
            color: AppTheme.foreground,
            disabledColor: AppTheme.mutedForeground.withValues(alpha: 0.35),
            tooltip: 'Previous track',
            onPressed: hasPrevious ? () => _withHaptic(onPrevious) : null,
          ),
        ),
        const SizedBox(width: 6),
        Semantics(
          button: true,
          label: 'Rewind 15 seconds',
          child: IconButton(
            iconSize: 30,
            tooltip: 'Rewind 15 seconds',
            onPressed: () => _withHaptic(onRewind15),
            icon: const _SkipBack15Icon(),
          ),
        ),
        const SizedBox(width: 14),
        Semantics(
          button: true,
          label: isBuffering ? 'Loading audio' : (isPlaying ? 'Pause' : 'Play'),
          child: SizedBox(
            width: 68,
            height: 68,
            child: Material(
              color: AppTheme.primary,
              shape: const CircleBorder(),
              elevation: 4,
              shadowColor: AppTheme.primary.withValues(alpha: 0.4),
              child: InkWell(
                customBorder: const CircleBorder(),
                onTap: () => _withHaptic(onTogglePlay),
                child: Tooltip(
                  message: isPlaying ? 'Pause' : 'Play',
                  child: Center(
                    child: isBuffering
                        ? const SizedBox(
                            width: 26,
                            height: 26,
                            child: CircularProgressIndicator(
                              strokeWidth: 2.8,
                              color: Colors.white,
                            ),
                          )
                        : Icon(
                            isPlaying
                                ? Icons.pause_rounded
                                : Icons.play_arrow_rounded,
                            size: 38,
                            color: Colors.white,
                          ),
                  ),
                ),
              ),
            ),
          ),
        ),
        const SizedBox(width: 14),
        Semantics(
          button: true,
          label: 'Forward 30 seconds',
          child: IconButton(
            iconSize: 30,
            icon: const Icon(Icons.forward_30_rounded),
            color: AppTheme.foreground,
            tooltip: 'Forward 30 seconds',
            onPressed: () => _withHaptic(onForward30),
          ),
        ),
        const SizedBox(width: 6),
        Semantics(
          button: true,
          label: 'Next track',
          enabled: hasNext,
          child: IconButton(
            iconSize: 30,
            icon: const Icon(Icons.skip_next_rounded),
            color: AppTheme.foreground,
            disabledColor: AppTheme.mutedForeground.withValues(alpha: 0.35),
            tooltip: 'Next track',
            onPressed: hasNext ? () => _withHaptic(onNext) : null,
          ),
        ),
      ],
    );
  }
}

class _SkipBack15Icon extends StatelessWidget {
  const _SkipBack15Icon();

  @override
  Widget build(BuildContext context) => SizedBox(
    width: 30,
    height: 30,
    child: Stack(
      alignment: Alignment.center,
      children: [
        const Icon(Icons.replay_rounded, size: 30, color: AppTheme.foreground),
        Padding(
          padding: const EdgeInsets.only(top: 3),
          child: Text(
            '15',
            style: Theme.of(context).textTheme.labelSmall?.copyWith(
              fontSize: 8.5,
              fontWeight: FontWeight.w800,
              color: AppTheme.foreground,
              height: 1,
            ),
          ),
        ),
      ],
    ),
  );
}
