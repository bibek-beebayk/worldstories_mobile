import 'package:flutter/material.dart';

import '../../../../core/app_theme.dart';
import '../format_duration.dart';

class PlayerSeekBar extends StatefulWidget {
  const PlayerSeekBar({
    super.key,
    required this.position,
    required this.bufferedPosition,
    required this.duration,
    required this.onSeek,
  });

  final Duration position;
  final Duration bufferedPosition;
  final Duration duration;
  final ValueChanged<Duration> onSeek;

  @override
  State<PlayerSeekBar> createState() => _PlayerSeekBarState();
}

class _PlayerSeekBarState extends State<PlayerSeekBar> {
  double? _dragValueMs;
  bool _showRemaining = true;

  @override
  Widget build(BuildContext context) {
    final totalMs = widget.duration.inMilliseconds;
    final sliderMax = totalMs > 0 ? totalMs.toDouble() : 1.0;
    final rawValue = _dragValueMs ?? widget.position.inMilliseconds.toDouble();
    final clampedValue = rawValue.clamp(0.0, sliderMax);
    final bufferedMs = widget.bufferedPosition.inMilliseconds.toDouble().clamp(
      0.0,
      sliderMax,
    );

    final displayedPosition = Duration(milliseconds: clampedValue.round());
    final remaining = widget.duration - displayedPosition;
    final rightLabel = _showRemaining
        ? '-${formatDuration(remaining.isNegative ? Duration.zero : remaining)}'
        : formatDuration(widget.duration);

    final timeStyle = Theme.of(context).textTheme.bodySmall?.copyWith(
      color: AppTheme.mutedForeground,
      fontWeight: FontWeight.w500,
      fontFeatures: const [FontFeature.tabularFigures()],
    );

    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        Semantics(
          label: 'Playback position',
          value:
              '${formatDuration(displayedPosition)} of ${formatDuration(widget.duration)}',
          child: SliderTheme(
            data: SliderTheme.of(context).copyWith(
              trackHeight: 4,
              activeTrackColor: AppTheme.primary,
              inactiveTrackColor: AppTheme.border,
              secondaryActiveTrackColor: AppTheme.primary.withValues(
                alpha: 0.28,
              ),
              thumbColor: AppTheme.primary,
              overlayColor: AppTheme.primary.withValues(alpha: 0.14),
              thumbShape: const RoundSliderThumbShape(enabledThumbRadius: 7),
              overlayShape: const RoundSliderOverlayShape(overlayRadius: 16),
            ),
            child: Slider(
              min: 0,
              max: sliderMax,
              value: clampedValue,
              secondaryTrackValue: totalMs > 0 ? bufferedMs : 0,
              onChangeStart: totalMs > 0
                  ? (value) => setState(() => _dragValueMs = value)
                  : null,
              onChanged: totalMs > 0
                  ? (value) => setState(() => _dragValueMs = value)
                  : null,
              onChangeEnd: totalMs > 0
                  ? (value) {
                      setState(() => _dragValueMs = null);
                      widget.onSeek(Duration(milliseconds: value.round()));
                    }
                  : null,
            ),
          ),
        ),
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 6),
          child: Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text(formatDuration(displayedPosition), style: timeStyle),
              Semantics(
                button: true,
                label: _showRemaining
                    ? 'Time remaining, tap to show total duration'
                    : 'Total duration, tap to show time remaining',
                child: InkWell(
                  borderRadius: BorderRadius.circular(6),
                  onTap: () => setState(() => _showRemaining = !_showRemaining),
                  child: Padding(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 4,
                      vertical: 2,
                    ),
                    child: Text(rightLabel, style: timeStyle),
                  ),
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }
}
