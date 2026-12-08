import 'package:flutter/material.dart';

import '../../../../core/app_theme.dart';
import '../../../../core/format_icons.dart';
import '../../../../shared/widgets/story_cover.dart';
import '../../data/authors_repository.dart';
import 'author_avatar.dart';

abstract final class AuthorsPalette {
  static const headerBg = Color(0xFFFFF1F3);
  static const headerBorder = Color(0x38ED405A);
  static const buttonFill = Color(0xFFD92F4C);
  static const muted = Color(0xFF5B6270);
  static const highlightBg = Color(0xFFFDE3E7);
  static const highlightText = Color(0xFFC21F3C);
  static const ratingGold = Color(0xFFB45309);
  static const readColor = Color(0xFFD92F4C);
  static const listenColor = Color(0xFF7C3AED);
  static const watchColor = Color(0xFFC2410C);
  static const heroGradient = <Color>[
    Color(0xFF1A212D),
    Color(0xFF1D283A),
    Color(0xFF35202D),
  ];
}

class AuthorRow extends StatelessWidget {
  const AuthorRow({required this.author, required this.onTap, super.key});

  final AuthorSummary author;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final eraLabel = author.era.isEmpty ? '' : eraDisplayLabel(author.era);
    final metaParts = <String>[
      if (author.countryLabel.isNotEmpty) author.countryLabel,
      if (eraLabel.isNotEmpty) eraLabel,
    ];
    final storyLabel = author.storiesCount == 1
        ? '1 story'
        : '${author.storiesCount} stories';

    return Semantics(
      button: true,
      label: '${author.name}, $storyLabel',
      child: Material(
        color: Colors.white,
        borderRadius: BorderRadius.circular(14),
        clipBehavior: Clip.antiAlias,
        child: InkWell(
          onTap: onTap,
          child: Container(
            constraints: const BoxConstraints(minHeight: 68),
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(14),
              border: Border.all(color: AppTheme.border),
            ),
            child: Row(
              children: [
                AuthorAvatar(
                  name: author.name,
                  imageUrl: author.image,
                  size: 48,
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Text(
                        author.name,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(
                          fontFamily: AppTheme.displayFont,
                          fontSize: 15,
                          fontWeight: FontWeight.w700,
                          color: AppTheme.foreground,
                        ),
                      ),
                      if (metaParts.isNotEmpty) ...[
                        const SizedBox(height: 2),
                        Text(
                          metaParts.join(' · '),
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: const TextStyle(
                            fontSize: 12,
                            color: AuthorsPalette.muted,
                          ),
                        ),
                      ],
                      if (author.knownFor.isNotEmpty) ...[
                        const SizedBox(height: 2),
                        Text(
                          author.knownFor,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: const TextStyle(
                            fontSize: 12,
                            color: AuthorsPalette.muted,
                          ),
                        ),
                      ],
                    ],
                  ),
                ),
                const SizedBox(width: 10),
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 10,
                    vertical: 5,
                  ),
                  decoration: BoxDecoration(
                    color: AppTheme.muted,
                    borderRadius: BorderRadius.circular(999),
                  ),
                  child: Text(
                    '${author.storiesCount}',
                    style: const TextStyle(
                      fontSize: 12,
                      fontWeight: FontWeight.w700,
                      color: AppTheme.foreground,
                    ),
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

class AuthorStoryRow extends StatelessWidget {
  const AuthorStoryRow({required this.item, required this.onTap, super.key});

  final AuthorStory item;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final story = item.story;
    final metaParts = <String>[
      if (story.storyType != null && story.storyType!.isNotEmpty)
        story.storyType!,
      if (item.readingTimeMinutes != null && item.readingTimeMinutes! > 0)
        '${item.readingTimeMinutes} min',
    ];

    return Material(
      color: Colors.white,
      borderRadius: BorderRadius.circular(14),
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: story.slug.isEmpty ? null : onTap,
        child: Container(
          constraints: const BoxConstraints(minHeight: 88),
          padding: const EdgeInsets.all(10),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(14),
            border: Border.all(color: AppTheme.border),
          ),
          child: Row(
            children: [
              StoryCover(
                title: story.title,
                imageUrl: story.coverImage,
                width: 56,
                height: 78,
                borderRadius: 8,
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Text(
                      story.title,
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(
                        fontFamily: AppTheme.displayFont,
                        fontSize: 15,
                        fontWeight: FontWeight.w700,
                        height: 1.2,
                        color: AppTheme.foreground,
                      ),
                    ),
                    if (metaParts.isNotEmpty) ...[
                      const SizedBox(height: 3),
                      Text(
                        metaParts.join(' · '),
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(
                          fontSize: 12,
                          color: AuthorsPalette.muted,
                        ),
                      ),
                    ],
                    const SizedBox(height: 6),
                    Wrap(
                      spacing: 10,
                      runSpacing: 4,
                      crossAxisAlignment: WrapCrossAlignment.center,
                      children: [
                        if (story.rating != null && story.rating! > 0)
                          Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              const Icon(
                                Icons.star_rounded,
                                size: 14,
                                color: AuthorsPalette.ratingGold,
                              ),
                              const SizedBox(width: 3),
                              Text(
                                story.rating!.toStringAsFixed(1),
                                style: const TextStyle(
                                  fontSize: 12,
                                  fontWeight: FontWeight.w600,
                                  color: AppTheme.foreground,
                                ),
                              ),
                            ],
                          ),
                        if (item.hasReadableText)
                          const _FormatTag(
                            icon: FormatIcons.read,
                            label: 'Read',
                            color: AuthorsPalette.readColor,
                          ),
                        if (item.hasAudio)
                          const _FormatTag(
                            icon: FormatIcons.listen,
                            label: 'Listen',
                            color: AuthorsPalette.listenColor,
                          ),
                        if (item.hasVideo)
                          const _FormatTag(
                            icon: FormatIcons.watch,
                            label: 'Watch',
                            color: AuthorsPalette.watchColor,
                          ),
                      ],
                    ),
                  ],
                ),
              ),
              const SizedBox(width: 8),
              const Icon(
                Icons.chevron_right_rounded,
                color: AuthorsPalette.muted,
                size: 20,
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _FormatTag extends StatelessWidget {
  const _FormatTag({
    required this.icon,
    required this.label,
    required this.color,
  });

  final IconData icon;
  final String label;
  final Color color;

  @override
  Widget build(BuildContext context) => Row(
    mainAxisSize: MainAxisSize.min,
    children: [
      Icon(icon, size: 13, color: color),
      const SizedBox(width: 3),
      Text(
        label,
        style: TextStyle(
          fontSize: 11,
          fontWeight: FontWeight.w600,
          color: color,
        ),
      ),
    ],
  );
}
