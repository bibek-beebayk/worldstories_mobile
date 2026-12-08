import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../../../../core/app_theme.dart';
import '../../../../shared/widgets/cached_app_image.dart';

class PlayerArtwork extends StatelessWidget {
  const PlayerArtwork({
    super.key,
    required this.coverImage,
    required this.isPlaying,
    required this.storyTitle,
  });

  final String? coverImage;
  final bool isPlaying;
  final String storyTitle;

  @override
  Widget build(BuildContext context) {
    final screenWidth = MediaQuery.sizeOf(context).width;
    final size = math.min(screenWidth * 0.7, 260.0);

    return Semantics(
      label: 'Cover art for $storyTitle',
      image: true,
      child: AnimatedScale(
        scale: isPlaying ? 1.0 : 0.92,
        duration: const Duration(milliseconds: 240),
        curve: Curves.easeOutCubic,
        child: Container(
          width: size,
          height: size,
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(20),
            boxShadow: [
              BoxShadow(
                color: AppTheme.foreground.withValues(
                  alpha: isPlaying ? 0.18 : 0.1,
                ),
                blurRadius: isPlaying ? 28 : 16,
                offset: const Offset(0, 12),
              ),
            ],
          ),
          child: ClipRRect(
            borderRadius: BorderRadius.circular(20),
            child: coverImage != null && coverImage!.isNotEmpty
                ? CachedAppImage(
                    imageUrl: coverImage!,
                    width: size,
                    height: size,
                    fit: BoxFit.cover,
                    decodeWidth: 600,
                    diskCacheWidth: 900,
                    error: (_) => const _ArtworkPlaceholder(),
                  )
                : const _ArtworkPlaceholder(),
          ),
        ),
      ),
    );
  }
}

class _ArtworkPlaceholder extends StatelessWidget {
  const _ArtworkPlaceholder();

  @override
  Widget build(BuildContext context) => Container(
    color: AppTheme.primary.withValues(alpha: 0.12),
    alignment: Alignment.center,
    child: Icon(
      Icons.headphones_rounded,
      size: 64,
      color: AppTheme.primary.withValues(alpha: 0.75),
    ),
  );
}
