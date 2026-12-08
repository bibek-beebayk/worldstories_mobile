import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../../../../core/app_theme.dart';
import 'passport_logic.dart';

class StampBadge extends StatefulWidget {
  const StampBadge({
    required this.state,
    required this.code,
    this.size = 52,
    this.animate = false,
    super.key,
  });

  final StampState state;
  final String code;
  final double size;
  final bool animate;

  @override
  State<StampBadge> createState() => _StampBadgeState();
}

class _StampBadgeState extends State<StampBadge>
    with SingleTickerProviderStateMixin {
  AnimationController? _controller;
  Animation<double>? _fade;
  Animation<double>? _scale;
  bool _initialized = false;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (_initialized) return;
    _initialized = true;

    final reduceMotion = MediaQuery.disableAnimationsOf(context);
    if (widget.animate && !reduceMotion) {
      final controller = AnimationController(
        vsync: this,
        duration: const Duration(milliseconds: 340),
      );
      _controller = controller;
      _fade = CurvedAnimation(parent: controller, curve: Curves.easeOut);
      _scale = Tween<double>(
        begin: 0.84,
        end: 1.0,
      ).animate(CurvedAnimation(parent: controller, curve: Curves.easeOutBack));
      controller.forward();
    }
  }

  @override
  void dispose() {
    _controller?.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final badge = _buildBadge();
    if (_fade == null || _scale == null) return badge;
    return FadeTransition(
      opacity: _fade!,
      child: ScaleTransition(scale: _scale!, child: badge),
    );
  }

  Widget _buildBadge() {
    final size = widget.size;
    switch (widget.state) {
      case StampState.notStarted:
        return SizedBox(
          width: size,
          height: size,
          child: CustomPaint(
            painter: const DashedCirclePainter(
              color: PassportPalette.dashedGrey,
              strokeWidth: 2,
            ),
            child: Center(
              child: Text(
                widget.code,
                style: TextStyle(
                  fontFamily: AppTheme.displayFont,
                  fontSize: size * 0.29,
                  fontWeight: FontWeight.w700,
                  letterSpacing: 0.5,
                  color: PassportPalette.muted,
                ),
              ),
            ),
          ),
        );
      case StampState.stamped:
        return Container(
          width: size,
          height: size,
          decoration: BoxDecoration(
            color: PassportPalette.stampPinkFill,
            shape: BoxShape.circle,
            border: Border.all(color: PassportPalette.buttonFill, width: 2.5),
          ),
          alignment: Alignment.center,
          child: Transform.rotate(
            angle: -8 * math.pi / 180,
            child: Text(
              widget.code,
              style: TextStyle(
                fontFamily: AppTheme.displayFont,
                fontSize: size * 0.30,
                fontWeight: FontWeight.w700,
                letterSpacing: 0.6,
                color: PassportPalette.stampPinkText,
              ),
            ),
          ),
        );
      case StampState.completed:
        return Container(
          width: size,
          height: size,
          decoration: BoxDecoration(
            color: PassportPalette.goldFill,
            shape: BoxShape.circle,
            border: Border.all(color: PassportPalette.gold, width: 3),
          ),
          alignment: Alignment.center,
          child: Icon(
            Icons.check_rounded,
            color: PassportPalette.gold,
            size: size * 0.48,
          ),
        );
    }
  }
}

class DashedCirclePainter extends CustomPainter {
  const DashedCirclePainter({
    required this.color,
    this.strokeWidth = 2,
    this.dashCount = 14,
  });

  final Color color;
  final double strokeWidth;
  final int dashCount;

  @override
  void paint(Canvas canvas, Size size) {
    final center = Offset(size.width / 2, size.height / 2);
    final radius = (math.min(size.width, size.height) - strokeWidth) / 2;
    final rect = Rect.fromCircle(center: center, radius: radius);

    final paint = Paint()
      ..color = color
      ..style = PaintingStyle.stroke
      ..strokeWidth = strokeWidth
      ..strokeCap = StrokeCap.round;

    final step = (2 * math.pi) / dashCount;
    final sweep = step * 0.56;
    for (var i = 0; i < dashCount; i++) {
      canvas.drawArc(rect, i * step, sweep, false, paint);
    }
  }

  @override
  bool shouldRepaint(covariant DashedCirclePainter oldDelegate) =>
      oldDelegate.color != color ||
      oldDelegate.strokeWidth != strokeWidth ||
      oldDelegate.dashCount != dashCount;
}
