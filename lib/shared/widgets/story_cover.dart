import 'package:flutter/material.dart';

import '../../core/app_theme.dart';
import 'cached_app_image.dart';

/// Shared book/story cover thumbnail with rounded corners, cached network
/// loading, and a typographic gradient fallback (never a broken-image icon).
class StoryCover extends StatelessWidget {
  const StoryCover({
    required this.title,
    this.imageUrl,
    this.width,
    this.height,
    this.borderRadius = 10,
    super.key,
  });

  final String title;
  final String? imageUrl;
  final double? width;
  final double? height;
  final double borderRadius;

  static const _palettes = <(Color, Color)>[
    (Color(0xFF1F2937), Color(0xFF4B2138)),
    (Color(0xFF1E293B), Color(0xFF312E81)),
    (Color(0xFF1E3A3A), Color(0xFF134E4A)),
    (Color(0xFF3B1D2E), Color(0xFF7C2D12)),
    (Color(0xFF1F2430), Color(0xFF374151)),
  ];

  @override
  Widget build(BuildContext context) {
    final radius = BorderRadius.circular(borderRadius);
    final url = imageUrl?.trim();
    final hasImage = url != null && url.isNotEmpty;

    Widget fallback(BuildContext _) => _CoverFallback(
      title: title,
      palette: _palettes[title.hashCode.abs() % _palettes.length],
    );

    return ClipRRect(
      borderRadius: radius,
      child: SizedBox(
        width: width,
        height: height,
        child: hasImage
            ? CachedAppImage(
                imageUrl: url,
                width: width,
                height: height,
                fit: BoxFit.cover,
                decodeWidth: width == null ? 360 : (width! * 2.5).round(),
                placeholder: fallback,
                error: fallback,
              )
            : fallback(context),
      ),
    );
  }
}

class _CoverFallback extends StatelessWidget {
  const _CoverFallback({required this.title, required this.palette});

  final String title;
  final (Color, Color) palette;

  @override
  Widget build(BuildContext context) => LayoutBuilder(
    builder: (context, constraints) {
      final compact = constraints.maxWidth < 56;
      return Container(
        decoration: BoxDecoration(
          gradient: LinearGradient(
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
            colors: [palette.$1, palette.$2],
          ),
        ),
        padding: EdgeInsets.all(compact ? 5 : 8),
        alignment: Alignment.bottomLeft,
        child: Text(
          title,
          maxLines: compact ? 2 : 3,
          overflow: TextOverflow.ellipsis,
          style: TextStyle(
            color: Colors.white.withValues(alpha: 0.92),
            fontFamily: AppTheme.displayFont,
            fontSize: compact ? 9 : 11,
            fontWeight: FontWeight.w600,
            height: 1.15,
          ),
        ),
      );
    },
  );
}
