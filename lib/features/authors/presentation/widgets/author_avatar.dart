import 'package:flutter/material.dart';

import '../../../../core/app_theme.dart';
import '../../../../shared/widgets/cached_app_image.dart';
import '../../data/authors_repository.dart';

class AuthorAvatar extends StatelessWidget {
  const AuthorAvatar({
    required this.name,
    this.imageUrl,
    this.size = 48,
    this.showPinkRing = false,
    super.key,
  });

  final String name;
  final String? imageUrl;
  final double size;
  final bool showPinkRing;

  static const _palettes = <(Color, Color)>[
    (Color(0xFF1A212D), Color(0xFF35202D)),
    (Color(0xFF1E293B), Color(0xFF312E81)),
    (Color(0xFF1E3A3A), Color(0xFF115E59)),
    (Color(0xFF3B1D2E), Color(0xFF7C2D12)),
    (Color(0xFF1F2430), Color(0xFF475569)),
  ];

  @override
  Widget build(BuildContext context) {
    final palette = _palettes[name.hashCode.abs() % _palettes.length];
    final initials = authorAvatarInitials(name);
    final url = imageUrl?.trim();
    final hasImage = url != null && url.isNotEmpty;

    final innerSize = showPinkRing ? size - 6 : size;

    Widget fallback(BuildContext _) => Container(
      width: innerSize,
      height: innerSize,
      decoration: BoxDecoration(
        shape: BoxShape.circle,
        gradient: LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [palette.$1, palette.$2],
        ),
      ),
      alignment: Alignment.center,
      child: Text(
        initials,
        style: TextStyle(
          fontFamily: AppTheme.displayFont,
          fontSize: innerSize * 0.34,
          fontWeight: FontWeight.w700,
          color: Colors.white,
        ),
      ),
    );

    final avatar = ClipOval(
      child: SizedBox(
        width: innerSize,
        height: innerSize,
        child: hasImage
            ? CachedAppImage(
                imageUrl: url,
                width: innerSize,
                height: innerSize,
                fit: BoxFit.cover,
                decodeWidth: (innerSize * 2.5).round(),
                placeholder: fallback,
                error: fallback,
              )
            : fallback(context),
      ),
    );

    if (!showPinkRing) return avatar;

    return Container(
      width: size,
      height: size,
      padding: const EdgeInsets.all(2),
      decoration: BoxDecoration(
        shape: BoxShape.circle,
        border: Border.all(color: const Color(0xFFD92F4C), width: 2),
      ),
      child: Center(child: avatar),
    );
  }
}
