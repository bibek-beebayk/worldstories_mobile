import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../../core/app_theme.dart';
import '../../../../shared/widgets/story_cover.dart';
import '../../../home/data/home_repository.dart';
import '../library_providers.dart';
import 'library_models.dart';
import 'library_states.dart';

class LibraryForYouSection extends ConsumerWidget {
  const LibraryForYouSection({
    required this.searchQuery,
    required this.onClearSearch,
    super.key,
  });

  final String searchQuery;
  final VoidCallback onClearSearch;

  String? _mostRecentTitle(WidgetRef ref) {
    for (final endpoint in const [
      'continue-reading',
      'completed-reading',
      'reading-history',
    ]) {
      final items = ref
          .watch(libraryPageProvider(endpoint))
          .asData
          ?.value
          .items;
      if (items != null && items.isNotEmpty) {
        return items.first.story.title;
      }
    }
    return null;
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final asyncRecs = ref.watch(recommendationsProvider);
    final recentTitle = _mostRecentTitle(ref);

    return asyncRecs.when(
      loading: () => const ForYouSkeleton(),
      error: (error, _) => RefreshIndicator(
        onRefresh: () => ref.refresh(recommendationsProvider.future),
        child: LibraryErrorView(
          error: error,
          onRetry: () => ref.invalidate(recommendationsProvider),
        ),
      ),
      data: (stories) {
        final filtered = [
          for (final story in stories)
            if (matchesSearchQuery(story.title, searchQuery)) story,
        ];

        return RefreshIndicator(
          onRefresh: () => ref.refresh(recommendationsProvider.future),
          child: filtered.isEmpty
              ? _emptyState(context, totalCount: stories.length)
              : _buildCarousels(
                  context,
                  stories: filtered,
                  recentTitle: recentTitle,
                ),
        );
      },
    );
  }

  Widget _emptyState(BuildContext context, {required int totalCount}) {
    if (searchQuery.trim().isNotEmpty && totalCount > 0) {
      return LibraryEmptyState(
        icon: Icons.search_off_rounded,
        title: 'No matching recommendations',
        message: 'No recommended stories match "${searchQuery.trim()}".',
        actionLabel: 'Clear search',
        onAction: onClearSearch,
      );
    }

    return LibraryEmptyState(
      icon: Icons.auto_awesome_outlined,
      title: 'No recommendations yet',
      message:
          'Read or listen to a few stories and we will tailor picks for you here.',
      actionLabel: 'Browse stories',
      onAction: () => context.go('/library'),
    );
  }

  Widget _buildCarousels(
    BuildContext context, {
    required List<StorySummary> stories,
    required String? recentTitle,
  }) {
    final heading = recentTitle != null && recentTitle.isNotEmpty
        ? 'Because you read $recentTitle'
        : 'Recommended for you';

    final quickReads = [
      for (final story in stories)
        if (story.storyType != null &&
            story.storyType!.toLowerCase().contains('quick'))
          story,
    ];

    return ListView(
      physics: const AlwaysScrollableScrollPhysics(),
      padding: const EdgeInsets.fromLTRB(
        0,
        14,
        0,
        LibraryPalette.bottomNavClearance,
      ),
      children: [
        _StoryCarousel(title: heading, stories: stories),
        if (quickReads.isNotEmpty) ...[
          const SizedBox(height: 24),
          _StoryCarousel(title: 'Quick reads', stories: quickReads),
        ],
      ],
    );
  }
}

class _StoryCarousel extends StatelessWidget {
  const _StoryCarousel({required this.title, required this.stories});

  final String title;
  final List<StorySummary> stories;

  @override
  Widget build(BuildContext context) => Column(
    crossAxisAlignment: CrossAxisAlignment.start,
    children: [
      Padding(
        padding: const EdgeInsets.symmetric(horizontal: 16),
        child: Text(
          title,
          maxLines: 2,
          overflow: TextOverflow.ellipsis,
          style: const TextStyle(
            fontFamily: AppTheme.displayFont,
            fontSize: 18,
            fontWeight: FontWeight.w700,
            color: AppTheme.foreground,
          ),
        ),
      ),
      const SizedBox(height: 12),
      SizedBox(
        height: 214,
        child: ListView.separated(
          scrollDirection: Axis.horizontal,
          padding: const EdgeInsets.symmetric(horizontal: 16),
          itemCount: stories.length,
          separatorBuilder: (_, _) => const SizedBox(width: 12),
          itemBuilder: (context, index) {
            final story = stories[index];
            return SizedBox(
              width: 112,
              child: Semantics(
                button: true,
                label: story.title,
                child: InkWell(
                  borderRadius: BorderRadius.circular(10),
                  onTap: story.slug.isEmpty
                      ? null
                      : () => context.push('/story/${story.slug}'),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      StoryCover(
                        title: story.title,
                        imageUrl: story.coverImage,
                        width: 112,
                        height: 150,
                        borderRadius: 10,
                      ),
                      const SizedBox(height: 7),
                      Text(
                        story.title,
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(
                          fontSize: 13,
                          fontWeight: FontWeight.w600,
                          height: 1.2,
                          color: AppTheme.foreground,
                        ),
                      ),
                      if (story.author != null && story.author!.isNotEmpty) ...[
                        const SizedBox(height: 2),
                        Text(
                          story.author!,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: const TextStyle(
                            fontSize: 11,
                            color: LibraryPalette.muted,
                          ),
                        ),
                      ],
                    ],
                  ),
                ),
              ),
            );
          },
        ),
      ),
    ],
  );
}
