import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../../core/app_theme.dart';
import '../../../../shared/widgets/story_cover.dart';
import '../../data/library_repository.dart';
import '../library_providers.dart';
import 'library_models.dart';
import 'library_states.dart';

class LibraryFavoritesSection extends ConsumerStatefulWidget {
  const LibraryFavoritesSection({
    required this.searchQuery,
    required this.onClearSearch,
    super.key,
  });

  final String searchQuery;
  final VoidCallback onClearSearch;

  @override
  ConsumerState<LibraryFavoritesSection> createState() =>
      _LibraryFavoritesSectionState();
}

class _LibraryFavoritesSectionState
    extends ConsumerState<LibraryFavoritesSection> {
  FavoritesTab _tab = FavoritesTab.favorites;

  @override
  Widget build(BuildContext context) {
    final endpoint = _tab == FavoritesTab.favorites ? 'favorites' : 'reviews';
    final asyncPage = ref.watch(libraryPageProvider(endpoint));

    return Column(
      children: [
        Padding(
          padding: const EdgeInsets.only(top: 6, bottom: 2),
          child: LibrarySubChipBar<FavoritesTab>(
            items: FavoritesTab.values,
            selected: _tab,
            labelBuilder: (tab) => tab.label,
            onSelected: (tab) => setState(() => _tab = tab),
          ),
        ),
        Expanded(
          child: asyncPage.when(
            loading: () => _tab == FavoritesTab.favorites
                ? const FavoritesGridSkeleton()
                : const ReviewsListSkeleton(),
            error: (error, _) => RefreshIndicator(
              onRefresh: () =>
                  ref.refresh(libraryPageProvider(endpoint).future),
              child: LibraryErrorView(
                error: error,
                onRetry: () => ref.invalidate(libraryPageProvider(endpoint)),
              ),
            ),
            data: (page) {
              final filtered = [
                for (final item in page.items)
                  if (matchesSearchQuery(item.story.title, widget.searchQuery))
                    item,
              ];
              return RefreshIndicator(
                onRefresh: () =>
                    ref.refresh(libraryPageProvider(endpoint).future),
                child: filtered.isEmpty
                    ? _emptyState(context, totalCount: page.items.length)
                    : _tab == FavoritesTab.favorites
                    ? _FavoritesGrid(items: filtered)
                    : _ReviewsList(items: filtered),
              );
            },
          ),
        ),
      ],
    );
  }

  Widget _emptyState(BuildContext context, {required int totalCount}) {
    if (widget.searchQuery.trim().isNotEmpty && totalCount > 0) {
      return LibraryEmptyState(
        icon: Icons.search_off_rounded,
        title: 'No matching stories',
        message:
            'Nothing in ${_tab.label.toLowerCase()} matches "${widget.searchQuery.trim()}".',
        actionLabel: 'Clear search',
        onAction: widget.onClearSearch,
      );
    }

    if (_tab == FavoritesTab.favorites) {
      return LibraryEmptyState(
        icon: Icons.favorite_border_rounded,
        title: 'No favorites yet',
        message:
            'Tap the heart on any story to save it here for quick access later.',
        actionLabel: 'Browse stories',
        onAction: () => context.go('/library'),
      );
    }

    return LibraryEmptyState(
      icon: Icons.rate_review_outlined,
      title: 'No reviews yet',
      message: 'Ratings and reviews you leave on stories will appear here.',
      actionLabel: 'Browse stories',
      onAction: () => context.go('/library'),
    );
  }
}

class _FavoritesGrid extends StatelessWidget {
  const _FavoritesGrid({required this.items});

  final List<LibraryItem> items;

  @override
  Widget build(BuildContext context) => GridView.builder(
    physics: const AlwaysScrollableScrollPhysics(),
    padding: const EdgeInsets.fromLTRB(
      16,
      10,
      16,
      LibraryPalette.bottomNavClearance,
    ),
    gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
      crossAxisCount: 2,
      crossAxisSpacing: 14,
      mainAxisSpacing: 18,
      childAspectRatio: 0.54,
    ),
    itemCount: items.length,
    itemBuilder: (context, index) {
      final item = items[index];
      final rating = item.storyRating;
      return Semantics(
        button: true,
        label: '${item.story.title}, favorite',
        child: InkWell(
          borderRadius: BorderRadius.circular(12),
          onTap: item.story.slug.isEmpty
              ? null
              : () => context.push('/story/${item.story.slug}'),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              AspectRatio(
                aspectRatio: 3 / 4,
                child: Stack(
                  fit: StackFit.expand,
                  children: [
                    StoryCover(
                      title: item.story.title,
                      imageUrl: item.coverUrl,
                      borderRadius: 12,
                    ),
                    Positioned(
                      top: 8,
                      right: 8,
                      child: Container(
                        width: 30,
                        height: 30,
                        decoration: BoxDecoration(
                          color: Colors.white,
                          shape: BoxShape.circle,
                          boxShadow: [
                            BoxShadow(
                              color: Colors.black.withValues(alpha: 0.14),
                              blurRadius: 6,
                              offset: const Offset(0, 2),
                            ),
                          ],
                        ),
                        child: const Icon(
                          Icons.favorite_rounded,
                          color: LibraryPalette.buttonFill,
                          size: 16,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 8),
              Text(
                item.story.title,
                maxLines: 2,
                overflow: TextOverflow.ellipsis,
                style: const TextStyle(
                  fontFamily: AppTheme.displayFont,
                  fontSize: 14,
                  fontWeight: FontWeight.w700,
                  height: 1.2,
                  color: AppTheme.foreground,
                ),
              ),
              if (item.story.author != null &&
                  item.story.author!.isNotEmpty) ...[
                const SizedBox(height: 2),
                Text(
                  item.story.author!,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(
                    fontSize: 12,
                    color: LibraryPalette.muted,
                  ),
                ),
              ],
              if (rating != null && rating > 0) ...[
                const SizedBox(height: 4),
                Row(
                  children: [
                    const Icon(
                      Icons.star_rounded,
                      size: 14,
                      color: Color(0xFFD97706),
                    ),
                    const SizedBox(width: 3),
                    Text(
                      rating.toStringAsFixed(1),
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
      );
    },
  );
}

class _ReviewsList extends StatelessWidget {
  const _ReviewsList({required this.items});

  final List<LibraryItem> items;

  @override
  Widget build(BuildContext context) => ListView.separated(
    physics: const AlwaysScrollableScrollPhysics(),
    padding: const EdgeInsets.fromLTRB(
      16,
      10,
      16,
      LibraryPalette.bottomNavClearance,
    ),
    itemCount: items.length,
    separatorBuilder: (_, _) => const SizedBox(height: 10),
    itemBuilder: (context, index) {
      final item = items[index];
      final rating = (item.rating ?? 0).clamp(0, 5);
      final comment = item.comment?.trim();

      return Material(
        color: Colors.white,
        borderRadius: BorderRadius.circular(14),
        clipBehavior: Clip.antiAlias,
        child: InkWell(
          onTap: item.story.slug.isEmpty
              ? null
              : () => context.push('/story/${item.story.slug}'),
          child: Container(
            padding: const EdgeInsets.all(14),
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(14),
              border: Border.all(color: AppTheme.border),
            ),
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                StoryCover(
                  title: item.story.title,
                  imageUrl: item.coverUrl,
                  width: 52,
                  height: 70,
                  borderRadius: 8,
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        item.story.title,
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(
                          fontFamily: AppTheme.displayFont,
                          fontSize: 15,
                          fontWeight: FontWeight.w700,
                          color: AppTheme.foreground,
                        ),
                      ),
                      if (rating > 0) ...[
                        const SizedBox(height: 6),
                        Row(
                          children: [
                            for (var s = 1; s <= 5; s++)
                              Icon(
                                s <= rating
                                    ? Icons.star_rounded
                                    : Icons.star_outline_rounded,
                                size: 16,
                                color: const Color(0xFFD97706),
                              ),
                            const SizedBox(width: 6),
                            Text(
                              '$rating/5',
                              style: const TextStyle(
                                fontSize: 12,
                                fontWeight: FontWeight.w600,
                                color: LibraryPalette.muted,
                              ),
                            ),
                          ],
                        ),
                      ],
                      if (comment != null && comment.isNotEmpty) ...[
                        const SizedBox(height: 6),
                        Text(
                          comment,
                          maxLines: 4,
                          overflow: TextOverflow.ellipsis,
                          style: const TextStyle(
                            fontSize: 13,
                            height: 1.4,
                            color: AppTheme.foreground,
                          ),
                        ),
                      ],
                    ],
                  ),
                ),
              ],
            ),
          ),
        ),
      );
    },
  );
}
