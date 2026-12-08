import 'package:flutter/material.dart';

import '../../../../core/app_theme.dart';
import '../../../../shared/widgets/story_cover.dart';
import '../../../home/data/home_repository.dart';
import '../../data/search_repository.dart';
import 'search_logic.dart';

class TitleResultTile extends StatelessWidget {
  const TitleResultTile({
    required this.story,
    required this.query,
    required this.onTap,
    super.key,
  });

  final StorySummary story;
  final String query;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final titleStyle = const TextStyle(
      fontFamily: AppTheme.displayFont,
      fontSize: 15,
      fontWeight: FontWeight.w700,
      height: 1.25,
      color: AppTheme.foreground,
    );

    return Material(
      color: Colors.white,
      borderRadius: BorderRadius.circular(14),
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: onTap,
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
                    Text.rich(
                      TextSpan(
                        children: buildHighlightedText(
                          story.title,
                          query,
                          baseStyle: titleStyle,
                        ),
                      ),
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                    ),
                    if (story.author != null && story.author!.isNotEmpty) ...[
                      const SizedBox(height: 4),
                      Text(
                        story.author!,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(
                          fontSize: 13,
                          color: SearchPalette.muted,
                        ),
                      ),
                    ],
                    if (story.rating != null && story.rating! > 0) ...[
                      const SizedBox(height: 6),
                      Row(
                        children: [
                          const Icon(
                            Icons.star_rounded,
                            size: 15,
                            color: SearchPalette.ratingGold,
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
                    ],
                  ],
                ),
              ),
              const SizedBox(width: 8),
              const Icon(
                Icons.chevron_right_rounded,
                color: SearchPalette.muted,
                size: 20,
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class AuthorResultTile extends StatelessWidget {
  const AuthorResultTile({
    required this.author,
    required this.query,
    this.onTap,
    super.key,
  });

  final AuthorResult author;
  final String query;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final nameStyle = const TextStyle(
      fontFamily: AppTheme.displayFont,
      fontSize: 15,
      fontWeight: FontWeight.w700,
      color: AppTheme.foreground,
    );
    final storyLabel = author.count == 1
        ? '1 story'
        : '${author.count} stories';

    return Material(
      color: Colors.white,
      borderRadius: BorderRadius.circular(14),
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: onTap,
        child: Container(
          constraints: const BoxConstraints(minHeight: 72),
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(14),
            border: Border.all(color: AppTheme.border),
          ),
          child: Row(
            children: [
              Container(
                width: 52,
                height: 52,
                decoration: const BoxDecoration(
                  shape: BoxShape.circle,
                  gradient: LinearGradient(
                    begin: Alignment.topLeft,
                    end: Alignment.bottomRight,
                    colors: SearchPalette.avatarGradient,
                  ),
                ),
                alignment: Alignment.center,
                child: Text(
                  authorInitials(author.name),
                  style: const TextStyle(
                    fontFamily: AppTheme.displayFont,
                    fontSize: 17,
                    fontWeight: FontWeight.w700,
                    color: Colors.white,
                  ),
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Text.rich(
                      TextSpan(
                        children: buildHighlightedText(
                          author.name,
                          query,
                          baseStyle: nameStyle,
                        ),
                      ),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                    ),
                    const SizedBox(height: 3),
                    Text(
                      storyLabel,
                      style: const TextStyle(
                        fontSize: 13,
                        color: SearchPalette.muted,
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(width: 8),
              const Icon(
                Icons.chevron_right_rounded,
                color: SearchPalette.muted,
                size: 20,
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class ChapterResultTile extends StatelessWidget {
  const ChapterResultTile({
    required this.chapter,
    required this.query,
    required this.onTap,
    super.key,
  });

  final ChapterResult chapter;
  final String query;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final excerpt = plainExcerpt(chapter.excerpt);
    const excerptStyle = TextStyle(
      fontSize: 13,
      height: 1.4,
      color: AppTheme.foreground,
    );

    return Material(
      color: Colors.white,
      borderRadius: BorderRadius.circular(14),
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: onTap,
        child: Container(
          padding: const EdgeInsets.all(12),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(14),
            border: Border.all(color: AppTheme.border),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  StoryCover(
                    title: chapter.storyTitle,
                    width: 28,
                    height: 38,
                    borderRadius: 5,
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          chapter.storyTitle,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: const TextStyle(
                            fontSize: 12,
                            color: SearchPalette.muted,
                          ),
                        ),
                        const SizedBox(height: 2),
                        Text(
                          chapter.chapterTitle,
                          maxLines: 2,
                          overflow: TextOverflow.ellipsis,
                          style: const TextStyle(
                            fontSize: 14,
                            fontWeight: FontWeight.w700,
                            color: AppTheme.foreground,
                          ),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(width: 6),
                  const Icon(
                    Icons.chevron_right_rounded,
                    color: SearchPalette.muted,
                    size: 20,
                  ),
                ],
              ),
              if (excerpt.isNotEmpty) ...[
                const SizedBox(height: 10),
                Container(
                  padding: const EdgeInsets.only(left: 10),
                  decoration: const BoxDecoration(
                    border: Border(
                      left: BorderSide(
                        color: SearchPalette.excerptBorder,
                        width: 3,
                      ),
                    ),
                  ),
                  child: Text.rich(
                    TextSpan(
                      children: buildHighlightedText(
                        excerpt,
                        query,
                        baseStyle: excerptStyle,
                      ),
                    ),
                    maxLines: 3,
                    overflow: TextOverflow.ellipsis,
                  ),
                ),
              ],
            ],
          ),
        ),
      ),
    );
  }
}
