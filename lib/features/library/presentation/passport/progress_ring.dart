import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../../../../core/app_theme.dart';
import 'passport_logic.dart';

class ProgressRing extends StatelessWidget {
  const ProgressRing({
    required this.explored,
    required this.total,
    this.size = 92,
    this.strokeWidth = 8,
    super.key,
  });

  final int explored;
  final int total;
  final double size;
  final double strokeWidth;

  @override
  Widget build(BuildContext context) {
    final progress = total > 0 ? (explored / total).clamp(0.0, 1.0) : 0.0;

    return Semantics(
      label: '$explored of $total countries explored',
      child: SizedBox(
        width: size,
        height: size,
        child: CustomPaint(
          painter: _ProgressRingPainter(
            progress: progress,
            strokeWidth: strokeWidth,
          ),
          child: Center(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Text(
                  '$explored',
                  style: const TextStyle(
                    fontFamily: AppTheme.displayFont,
                    fontSize: 24,
                    fontWeight: FontWeight.w700,
                    height: 1.0,
                    color: Colors.white,
                  ),
                ),
                const SizedBox(height: 2),
                Text(
                  'of $total',
                  style: TextStyle(
                    fontSize: 11,
                    fontWeight: FontWeight.w500,
                    color: Colors.white.withValues(alpha: 0.72),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _ProgressRingPainter extends CustomPainter {
  const _ProgressRingPainter({
    required this.progress,
    required this.strokeWidth,
  });

  final double progress;
  final double strokeWidth;

  @override
  void paint(Canvas canvas, Size size) {
    final center = Offset(size.width / 2, size.height / 2);
    final radius = (math.min(size.width, size.height) - strokeWidth) / 2;
    final rect = Rect.fromCircle(center: center, radius: radius);

    final trackPaint = Paint()
      ..color = Colors.white.withValues(alpha: 0.20)
      ..style = PaintingStyle.stroke
      ..strokeWidth = strokeWidth;

    canvas.drawCircle(center, radius, trackPaint);

    if (progress <= 0) return;

    final valuePaint = Paint()
      ..color = PassportPalette.ringAccent
      ..style = PaintingStyle.stroke
      ..strokeWidth = strokeWidth
      ..strokeCap = StrokeCap.round;

    final sweepAngle = 2 * math.pi * progress;
    canvas.drawArc(rect, -math.pi / 2, sweepAngle, false, valuePaint);
  }

  @override
  bool shouldRepaint(covariant _ProgressRingPainter oldDelegate) =>
      oldDelegate.progress != progress ||
      oldDelegate.strokeWidth != strokeWidth;
}
