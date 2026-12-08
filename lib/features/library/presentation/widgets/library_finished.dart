import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../../core/app_theme.dart';
import '../../../../shared/widgets/story_cover.dart';
import '../../data/library_repository.dart';
import '../library_providers.dart';
import 'library_models.dart';
import 'library_states.dart';

class LibraryFinishedSection extends ConsumerStatefulWidget {
  const LibraryFinishedSection({
    required this.searchQuery,
    required this.onClearSearch,
    super.key,
  });

  final String searchQuery;
  final VoidCallback onClearSearch;

  @override
  ConsumerState<LibraryFinishedSection> createState() =>
      _LibraryFinishedSectionState();
}

class _LibraryFinishedSectionState
    extends ConsumerState<LibraryFinishedSection> {
  FinishedTab _tab = FinishedTab.completed;

  @override
  Widget build(BuildContext context) {
    final endpoint = _tab == FinishedTab.completed
        ? 'completed-reading'
        : 'reading-history';
    final asyncPage = ref.watch(libraryPageProvider(endpoint));

    return Column(
      children: [
        Padding(
          padding: const EdgeInsets.only(top: 6, bottom: 2),
          child: LibrarySubChipBar<FinishedTab>(
            items: FinishedTab.values,
            selected: _tab,
            labelBuilder: (tab) => tab.label,
            onSelected: (tab) => setState(() => _tab = tab),
          ),
        ),
        Expanded(
          child: asyncPage.when(
            loading: () => _tab == FinishedTab.completed
                ? const CompletedGridSkeleton()
                : const HistoryListSkeleton(),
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
                    : _tab == FinishedTab.completed
                    ? _CompletedGrid(items: filtered)
                    : _HistoryList(items: filtered),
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

    if (_tab == FinishedTab.completed) {
      return LibraryEmptyState(
        icon: Icons.check_circle_outline_rounded,
        title: 'No finished stories yet',
        message:
            'Stories you finish reading or listening to will show up here.',
        actionLabel: 'Browse stories',
        onAction: () => context.go('/library'),
      );
    }

    return LibraryEmptyState(
      icon: Icons.history_rounded,
      title: 'No reading history yet',
      message: 'Once you open a story, your recent activity will appear here.',
      actionLabel: 'Browse stories',
      onAction: () => context.go('/library'),
    );
  }
}

class _CompletedGrid extends StatelessWidget {
  const _CompletedGrid({required this.items});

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
      crossAxisCount: 3,
      crossAxisSpacing: 12,
      mainAxisSpacing: 16,
      childAspectRatio: 0.56,
    ),
    itemCount: items.length,
    itemBuilder: (context, index) {
      final item = items[index];
      return Semantics(
        button: true,
        label: '${item.story.title}, completed',
        child: InkWell(
          borderRadius: BorderRadius.circular(10),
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
                      borderRadius: 10,
                    ),
                    Positioned(
                      top: 6,
                      right: 6,
                      child: Container(
                        width: 24,
                        height: 24,
                        decoration: const BoxDecoration(
                          color: LibraryPalette.completedGreen,
                          shape: BoxShape.circle,
                        ),
                        child: const Icon(
                          Icons.check_rounded,
                          color: Colors.white,
                          size: 15,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 6),
              Text(
                item.story.title,
                maxLines: 2,
                overflow: TextOverflow.ellipsis,
                style: const TextStyle(
                  fontSize: 12,
                  fontWeight: FontWeight.w600,
                  height: 1.25,
                  color: AppTheme.foreground,
                ),
              ),
            ],
          ),
        ),
      );
    },
  );
}

class _HistoryList extends StatelessWidget {
  const _HistoryList({required this.items});

  final List<LibraryItem> items;

  List<(String heading, List<LibraryItem> group)> _groupItems() {
    final hasAnyTimestamp = items.any((item) => item.updatedAt != null);
    if (!hasAnyTimestamp) {
      return [('Recently opened', items)];
    }

    final now = DateTime.now();
    final todayStart = DateTime(now.year, now.month, now.day);
    final yesterdayStart = todayStart.subtract(const Duration(days: 1));

    final today = <LibraryItem>[];
    final yesterday = <LibraryItem>[];
    final earlier = <LibraryItem>[];

    for (final item in items) {
      final ts = item.updatedAt?.toLocal();
      if (ts != null && !ts.isBefore(todayStart)) {
        today.add(item);
      } else if (ts != null && !ts.isBefore(yesterdayStart)) {
        yesterday.add(item);
      } else {
        earlier.add(item);
      }
    }

    return [
      if (today.isNotEmpty) ('Today', today),
      if (yesterday.isNotEmpty) ('Yesterday', yesterday),
      if (earlier.isNotEmpty) ('Earlier', earlier),
    ];
  }

  String _statusText(LibraryItem item) {
    if (item.completed == true) return 'Completed';
    final progress = item.historyProgress ?? item.overallProgress;
    if (progress != null) {
      return '${(progress.clamp(0.0, 1.0) * 100).round()}% read';
    }
    return 'Opened';
  }

  @override
  Widget build(BuildContext context) {
    final groups = _groupItems();

    return ListView(
      physics: const AlwaysScrollableScrollPhysics(),
      padding: const EdgeInsets.fromLTRB(
        16,
        10,
        16,
        LibraryPalette.bottomNavClearance,
      ),
      children: [
        for (var g = 0; g < groups.length; g++) ...[
          if (g > 0) const SizedBox(height: 18),
          Padding(
            padding: const EdgeInsets.only(bottom: 8),
            child: Text(
              groups[g].$1,
              style: const TextStyle(
                fontFamily: AppTheme.displayFont,
                fontSize: 15,
                fontWeight: FontWeight.w700,
                color: AppTheme.foreground,
              ),
            ),
          ),
          for (final item in groups[g].$2) ...[
            Material(
              color: Colors.white,
              borderRadius: BorderRadius.circular(12),
              clipBehavior: Clip.antiAlias,
              child: InkWell(
                onTap: item.story.slug.isEmpty
                    ? null
                    : () => context.push('/story/${item.story.slug}'),
                child: Container(
                  constraints: const BoxConstraints(minHeight: 64),
                  padding: const EdgeInsets.symmetric(
                    horizontal: 10,
                    vertical: 8,
                  ),
                  decoration: BoxDecoration(
                    borderRadius: BorderRadius.circular(12),
                    border: Border.all(color: AppTheme.border),
                  ),
                  child: Row(
                    children: [
                      StoryCover(
                        title: item.story.title,
                        imageUrl: item.coverUrl,
                        width: 40,
                        height: 54,
                        borderRadius: 6,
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
                                fontSize: 14,
                                fontWeight: FontWeight.w600,
                                color: AppTheme.foreground,
                              ),
                            ),
                            const SizedBox(height: 3),
                            Text(
                              _statusText(item),
                              style: TextStyle(
                                fontSize: 12,
                                fontWeight: FontWeight.w500,
                                color: item.completed == true
                                    ? LibraryPalette.completedGreen
                                    : LibraryPalette.muted,
                              ),
                            ),
                          ],
                        ),
                      ),
                      const Icon(
                        Icons.chevron_right_rounded,
                        color: LibraryPalette.muted,
                        size: 20,
                      ),
                    ],
                  ),
                ),
              ),
            ),
            const SizedBox(height: 8),
          ],
        ],
      ],
    );
  }
}
