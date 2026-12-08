import 'package:flutter/material.dart';

import '../../../../core/api_exception.dart';
import '../../../../core/app_theme.dart';
import 'passport_logic.dart';

class PassportLoadingSkeleton extends StatelessWidget {
  const PassportLoadingSkeleton({super.key});

  @override
  Widget build(BuildContext context) => ListView(
    physics: const AlwaysScrollableScrollPhysics(),
    padding: const EdgeInsets.fromLTRB(16, 16, 16, 40),
    children: [
      Container(
        padding: const EdgeInsets.all(20),
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(22),
          gradient: const LinearGradient(
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
            colors: PassportPalette.heroGradient,
          ),
        ),
        child: Column(
          children: [
            Row(
              children: [
                _Box(
                  width: 92,
                  height: 92,
                  radius: 46,
                  color: Colors.white.withValues(alpha: 0.14),
                ),
                const SizedBox(width: 18),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      _Box(
                        width: 72,
                        height: 11,
                        color: Colors.white.withValues(alpha: 0.14),
                      ),
                      const SizedBox(height: 8),
                      _Box(
                        width: 140,
                        height: 22,
                        color: Colors.white.withValues(alpha: 0.18),
                      ),
                      const SizedBox(height: 8),
                      _Box(
                        width: double.infinity,
                        height: 13,
                        color: Colors.white.withValues(alpha: 0.12),
                      ),
                    ],
                  ),
                ),
              ],
            ),
            const SizedBox(height: 18),
            Row(
              children: [
                Expanded(
                  child: _Box(
                    height: 60,
                    radius: 14,
                    color: Colors.white.withValues(alpha: 0.10),
                  ),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: _Box(
                    height: 60,
                    radius: 14,
                    color: Colors.white.withValues(alpha: 0.10),
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
      const SizedBox(height: 18),
      for (var i = 0; i < 4; i++) ...[
        Container(
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
          decoration: BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.circular(18),
            border: Border.all(color: PassportPalette.cardBorder),
          ),
          child: const Row(
            children: [
              _Box(width: 52, height: 52, radius: 26),
              SizedBox(width: 14),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    _Box(width: 130, height: 15),
                    SizedBox(height: 6),
                    _Box(width: 95, height: 11),
                    SizedBox(height: 10),
                    _Box(width: double.infinity, height: 5, radius: 99),
                  ],
                ),
              ),
            ],
          ),
        ),
        const SizedBox(height: 10),
      ],
    ],
  );
}

class PassportErrorView extends StatelessWidget {
  const PassportErrorView({
    required this.error,
    required this.onRetry,
    super.key,
  });

  final Object error;
  final VoidCallback onRetry;

  @override
  Widget build(BuildContext context) {
    final message = error is ApiException
        ? (error as ApiException).message
        : 'We could not load your Story Passport right now. Please try again.';

    return ListView(
      physics: const AlwaysScrollableScrollPhysics(),
      padding: const EdgeInsets.fromLTRB(24, 72, 24, 40),
      children: [
        Center(
          child: Container(
            width: 56,
            height: 56,
            decoration: const BoxDecoration(
              color: PassportPalette.headerBg,
              shape: BoxShape.circle,
            ),
            child: const Icon(
              Icons.public_off_rounded,
              color: PassportPalette.buttonFill,
              size: 26,
            ),
          ),
        ),
        const SizedBox(height: 16),
        const Text(
          'Could not load Story Passport',
          textAlign: TextAlign.center,
          style: TextStyle(
            fontFamily: AppTheme.displayFont,
            fontSize: 18,
            fontWeight: FontWeight.w700,
            color: AppTheme.foreground,
          ),
        ),
        const SizedBox(height: 8),
        Text(
          message,
          textAlign: TextAlign.center,
          style: const TextStyle(
            fontSize: 14,
            height: 1.45,
            color: PassportPalette.muted,
          ),
        ),
        const SizedBox(height: 20),
        Center(
          child: FilledButton.icon(
            onPressed: onRetry,
            style: FilledButton.styleFrom(
              backgroundColor: PassportPalette.buttonFill,
              foregroundColor: Colors.white,
              minimumSize: const Size(128, 44),
              shape: const StadiumBorder(),
            ),
            icon: const Icon(Icons.refresh_rounded, size: 18),
            label: const Text('Retry'),
          ),
        ),
      ],
    );
  }
}

class _Box extends StatelessWidget {
  const _Box({
    this.width,
    required this.height,
    this.radius = 8,
    this.color = const Color(0xFFECEEF1),
  });

  final double? width;
  final double height;
  final double radius;
  final Color color;

  @override
  Widget build(BuildContext context) => Container(
    width: width,
    height: height,
    decoration: BoxDecoration(
      color: color,
      borderRadius: BorderRadius.circular(radius),
    ),
  );
}
