import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../../core/app_theme.dart';
import '../../../../shared/widgets/story_cover.dart';
import '../../../story/presentation/story_detail_screen.dart';
import '../library_providers.dart';
import 'library_models.dart';
import 'library_states.dart';

class LibraryInProgressSection extends ConsumerStatefulWidget {
  const LibraryInProgressSection({
    required this.searchQuery,
    required this.onClearSearch,
    super.key,
  });

  final String searchQuery;
  final VoidCallback onClearSearch;

  @override
  ConsumerState<LibraryInProgressSection> createState() =>
      _LibraryInProgressSectionState();
}

class _LibraryInProgressSectionState
    extends ConsumerState<LibraryInProgressSection> {
  InProgressFilter _filter = InProgressFilter.all;

  static const _endpoints = <String>[
    'continue-reading',
    'continue-listening',
    'continue-watching',
  ];

  /// Opens the reader, player or video straight away instead of the story
  /// details drawer. Falls back to the drawer when no target can be found.
  Future<void> _openEntry(InProgressEntry entry) async {
    final slug = entry.item.story.slug;
    if (slug.isEmpty) return;
    final router = GoRouter.of(context);
    final fallback = '/story/$slug';

    String? route;
    switch (entry.kind) {
      case InProgressKind.listening:
        final audioSlug = entry.item.raw['audio_slug'] as String?;
        if (audioSlug != null && audioSlug.isNotEmpty) {
          route = '/listen/$slug/$audioSlug';
        }
      case InProgressKind.reading:
        final chapterSlug = entry.item.raw['chapter_slug'] as String?;
        if (chapterSlug != null && chapterSlug.isNotEmpty) {
          route = '/read/$slug/$chapterSlug';
        }
      case InProgressKind.watching:
        break;
    }

    if (route == null) {
      try {
        final story = await ref.read(storyDetailProvider(slug).future);
        switch (entry.kind) {
          case InProgressKind.listening:
            if (story.audios.isNotEmpty) {
              route = '/listen/$slug/${story.audios.first.slug}';
            }
          case InProgressKind.reading:
            if (story.chapters.isNotEmpty) {
              route = '/read/$slug/${story.chapters.first.slug}';
            } else if (story.epubFile != null && story.epubFile!.isNotEmpty) {
              route = '/read-epub/$slug';
            } else if (story.pdfFile != null && story.pdfFile!.isNotEmpty) {
              route = '/read-pdf/$slug';
            }
          case InProgressKind.watching:
            final videoSlug = entry.item.raw['video_slug'] as String?;
            final videos = story.videos.where((v) => v.id != null).toList();
            final match = videos.where((v) => v.slug == videoSlug);
            final target = match.isNotEmpty
                ? match.first
                : (videos.isNotEmpty ? videos.first : null);
            if (target != null) route = '/watch/${target.id}';
        }
      } catch (_) {
        // Fall through to the details page below.
      }
    }

    if (!mounted) return;
    unawaited(router.push(route ?? fallback));
  }

  Future<void> _refresh() async {
    for (final endpoint in _endpoints) {
      ref.invalidate(libraryPageProvider(endpoint));
    }
    await Future.wait<void>([
      for (final endpoint in _endpoints)
        ref
            .read(libraryPageProvider(endpoint).future)
            .then<void>((_) {})
            .catchError((_) {}),
    ]);
  }

  void _retry() {
    for (final endpoint in _endpoints) {
      ref.invalidate(libraryPageProvider(endpoint));
    }
  }

  List<InProgressEntry> _mergeEntries({
    required List<InProgressEntry> reading,
    required List<InProgressEntry> listening,
    required List<InProgressEntry> watching,
  }) {
    final all = <InProgressEntry>[...reading, ...listening, ...watching];
    final hasAnyTimestamp = all.any((entry) => entry.item.updatedAt != null);
    if (!hasAnyTimestamp) return all;

    final indexed = all.indexed.toList();
    indexed.sort((a, b) {
      final aTime = a.$2.item.updatedAt;
      final bTime = b.$2.item.updatedAt;
      if (aTime != null && bTime != null) {
        final cmp = bTime.compareTo(aTime);
        if (cmp != 0) return cmp;
      } else if (aTime != null) {
        return -1;
      } else if (bTime != null) {
        return 1;
      }
      return a.$1.compareTo(b.$1);
    });
    return [for (final pair in indexed) pair.$2];
  }

  @override
  Widget build(BuildContext context) {
    final readingAsync = ref.watch(libraryPageProvider('continue-reading'));
    final listeningAsync = ref.watch(libraryPageProvider('continue-listening'));
    final watchingAsync = ref.watch(libraryPageProvider('continue-watching'));

    final states = [readingAsync, listeningAsync, watchingAsync];
    final anyHasData = states.any((state) => state.hasValue);
    final anyLoading = states.any((state) => state.isLoading);
    final allErrored = states.every((state) => state.hasError);

    if (allErrored) {
      return RefreshIndicator(
        onRefresh: _refresh,
        child: LibraryErrorView(error: readingAsync.error!, onRetry: _retry),
      );
    }

    if (!anyHasData && anyLoading) {
      return const InProgressSkeleton();
    }

    final reading = [
      for (final item in readingAsync.asData?.value.items ?? const [])
        if (matchesSearchQuery(item.story.title, widget.searchQuery))
          InProgressEntry(item: item, kind: InProgressKind.reading),
    ];
    final listening = [
      for (final item in listeningAsync.asData?.value.items ?? const [])
        if (matchesSearchQuery(item.story.title, widget.searchQuery))
          InProgressEntry(item: item, kind: InProgressKind.listening),
    ];
    final watching = [
      for (final item in watchingAsync.asData?.value.items ?? const [])
        if (matchesSearchQuery(item.story.title, widget.searchQuery))
          InProgressEntry(item: item, kind: InProgressKind.watching),
    ];

    final merged = _mergeEntries(
      reading: reading,
      listening: listening,
      watching: watching,
    );

    final visible = switch (_filter) {
      InProgressFilter.all => merged,
      InProgressFilter.reading => reading,
      InProgressFilter.listening => listening,
      InProgressFilter.watching => watching,
    };

    int countFor(InProgressFilter filter) => switch (filter) {
      InProgressFilter.all => merged.length,
      InProgressFilter.reading => reading.length,
      InProgressFilter.listening => listening.length,
      InProgressFilter.watching => watching.length,
    };

    final totalUnfiltered =
        (readingAsync.asData?.value.items.length ?? 0) +
        (listeningAsync.asData?.value.items.length ?? 0) +
        (watchingAsync.asData?.value.items.length ?? 0);

    return Column(
      children: [
        if (totalUnfiltered > 0)
          Padding(
            padding: const EdgeInsets.only(top: 6, bottom: 2),
            child: LibrarySubChipBar<InProgressFilter>(
              items: InProgressFilter.values,
              selected: _filter,
              labelBuilder: (f) => '${f.label} (${countFor(f)})',
              onSelected: (f) => setState(() => _filter = f),
            ),
          ),
        Expanded(
          child: RefreshIndicator(
            onRefresh: _refresh,
            child: _buildBody(
              context,
              visible: visible,
              totalUnfiltered: totalUnfiltered,
            ),
          ),
        ),
      ],
    );
  }

  Widget _buildBody(
    BuildContext context, {
    required List<InProgressEntry> visible,
    required int totalUnfiltered,
  }) {
    if (visible.isEmpty) {
      if (widget.searchQuery.trim().isNotEmpty && totalUnfiltered > 0) {
        return LibraryEmptyState(
          icon: Icons.search_off_rounded,
          title: 'No matching stories',
          message:
              'None of your in-progress stories match "${widget.searchQuery.trim()}".',
          actionLabel: 'Clear search',
          onAction: widget.onClearSearch,
        );
      }

      if (_filter != InProgressFilter.all && totalUnfiltered > 0) {
        return LibraryEmptyState(
          icon: Icons.auto_stories_outlined,
          title: 'Nothing in ${_filter.label.toLowerCase()} yet',
          message:
              'Switch back to All to see the rest of your in-progress stories.',
          actionLabel: 'Show all',
          onAction: () => setState(() => _filter = InProgressFilter.all),
        );
      }

      return LibraryEmptyState(
        icon: Icons.menu_book_rounded,
        title: 'Nothing in progress yet',
        message:
            'Start a story and it will appear here, so you can pick it up on any device.',
        actionLabel: 'Browse stories',
        onAction: () => context.go('/library'),
      );
    }

    final hero = visible.first;
    final rest = visible.skip(1).toList();

    return ListView(
      physics: const AlwaysScrollableScrollPhysics(),
      padding: const EdgeInsets.fromLTRB(
        16,
        10,
        16,
        LibraryPalette.bottomNavClearance,
      ),
      children: [
        _InProgressHeroCard(
          entry: hero,
          onOpen: hero.item.story.slug.isEmpty
              ? null
              : () => unawaited(_openEntry(hero)),
        ),
        if (rest.isNotEmpty) ...[
          const SizedBox(height: 22),
          const Text(
            'Keep going',
            style: TextStyle(
              fontFamily: AppTheme.displayFont,
              fontSize: 18,
              fontWeight: FontWeight.w700,
              color: AppTheme.foreground,
            ),
          ),
          const SizedBox(height: 12),
          for (var i = 0; i < rest.length; i++) ...[
            if (i > 0) const SizedBox(height: 10),
            _KeepGoingCard(
              entry: rest[i],
              onOpen: rest[i].item.story.slug.isEmpty
                  ? null
                  : () => unawaited(_openEntry(rest[i])),
            ),
          ],
        ],
      ],
    );
  }
}

class _InProgressHeroCard extends StatelessWidget {
  const _InProgressHeroCard({required this.entry, required this.onOpen});

  final InProgressEntry entry;
  final VoidCallback? onOpen;

  @override
  Widget build(BuildContext context) {
    final item = entry.item;
    final kind = entry.kind;
    final progress = (item.overallProgress ?? 0).clamp(0.0, 1.0);
    final pct = (progress * 100).round();
    final remaining = item.remainingMinutes;
    final detailParts = <String>[
      if (item.story.author != null && item.story.author!.isNotEmpty)
        item.story.author!,
      if (entry.detail != null && entry.detail!.isNotEmpty) entry.detail!,
    ];

    return Material(
      color: Colors.transparent,
      borderRadius: BorderRadius.circular(18),
      clipBehavior: Clip.antiAlias,
      child: Ink(
        decoration: const BoxDecoration(
          gradient: LinearGradient(
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
            colors: LibraryPalette.heroGradient,
          ),
        ),
        child: InkWell(
          onTap: onOpen,
          child: Padding(
            padding: const EdgeInsets.all(16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Text(
                      'Pick up where you left off',
                      style: TextStyle(
                        fontSize: 12,
                        fontWeight: FontWeight.w600,
                        letterSpacing: 0.3,
                        color: Colors.white.withValues(alpha: 0.78),
                      ),
                    ),
                    const Spacer(),
                    Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 8,
                        vertical: 4,
                      ),
                      decoration: BoxDecoration(
                        color: Colors.white.withValues(alpha: 0.12),
                        borderRadius: BorderRadius.circular(999),
                      ),
                      child: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Icon(kind.icon, size: 13, color: Colors.white),
                          const SizedBox(width: 4),
                          Text(
                            kind.label,
                            style: const TextStyle(
                              fontSize: 11,
                              fontWeight: FontWeight.w600,
                              color: Colors.white,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 14),
                Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    StoryCover(
                      title: item.story.title,
                      imageUrl: item.coverUrl,
                      width: 96,
                      height: 128,
                      borderRadius: 10,
                    ),
                    const SizedBox(width: 14),
                    Expanded(
                      child: SizedBox(
                        height: 128,
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              item.story.title,
                              maxLines: 2,
                              overflow: TextOverflow.ellipsis,
                              style: const TextStyle(
                                fontFamily: AppTheme.displayFont,
                                fontSize: 18,
                                fontWeight: FontWeight.w700,
                                height: 1.2,
                                color: Colors.white,
                              ),
                            ),
                            if (detailParts.isNotEmpty) ...[
                              const SizedBox(height: 6),
                              Text(
                                detailParts.join(' • '),
                                maxLines: 2,
                                overflow: TextOverflow.ellipsis,
                                style: TextStyle(
                                  fontSize: 13,
                                  height: 1.3,
                                  color: Colors.white.withValues(alpha: 0.75),
                                ),
                              ),
                            ],
                            const Spacer(),
                            ClipRRect(
                              borderRadius: BorderRadius.circular(99),
                              child: LinearProgressIndicator(
                                value: progress,
                                minHeight: 6,
                                backgroundColor: Colors.white.withValues(
                                  alpha: 0.18,
                                ),
                                valueColor: const AlwaysStoppedAnimation<Color>(
                                  AppTheme.primary,
                                ),
                              ),
                            ),
                            const SizedBox(height: 7),
                            Row(
                              children: [
                                Text(
                                  '$pct% ${kind.progressVerb}',
                                  style: const TextStyle(
                                    fontSize: 12,
                                    fontWeight: FontWeight.w600,
                                    color: Colors.white,
                                  ),
                                ),
                                if (remaining != null) ...[
                                  const Spacer(),
                                  Text(
                                    formatTimeLeft(remaining),
                                    style: TextStyle(
                                      fontSize: 12,
                                      color: Colors.white.withValues(
                                        alpha: 0.78,
                                      ),
                                    ),
                                  ),
                                ],
                              ],
                            ),
                          ],
                        ),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 16),
                SizedBox(
                  width: double.infinity,
                  child: FilledButton.icon(
                    onPressed: onOpen,
                    style: FilledButton.styleFrom(
                      backgroundColor: LibraryPalette.buttonFill,
                      foregroundColor: Colors.white,
                      minimumSize: const Size.fromHeight(44),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(12),
                      ),
                    ),
                    icon: const Icon(Icons.play_arrow_rounded, size: 20),
                    label: Text(
                      kind.ctaLabel,
                      style: const TextStyle(
                        fontSize: 14,
                        fontWeight: FontWeight.w700,
                      ),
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

class _KeepGoingCard extends StatelessWidget {
  const _KeepGoingCard({required this.entry, required this.onOpen});

  final InProgressEntry entry;
  final VoidCallback? onOpen;

  @override
  Widget build(BuildContext context) {
    final item = entry.item;
    final kind = entry.kind;
    final progress = (item.overallProgress ?? 0).clamp(0.0, 1.0);
    final pct = (progress * 100).round();
    final remaining = item.remainingMinutes;
    final detail = entry.detail;

    return Material(
      color: Colors.white,
      borderRadius: BorderRadius.circular(14),
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: onOpen,
        child: Container(
          padding: const EdgeInsets.all(12),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(14),
            border: Border.all(color: AppTheme.border),
          ),
          child: Row(
            children: [
              StoryCover(
                title: item.story.title,
                imageUrl: item.coverUrl,
                width: 62,
                height: 84,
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
                    const SizedBox(height: 5),
                    Row(
                      children: [
                        Icon(kind.icon, size: 13, color: kind.color),
                        const SizedBox(width: 4),
                        Text(
                          kind.label,
                          style: TextStyle(
                            fontSize: 11,
                            fontWeight: FontWeight.w700,
                            color: kind.color,
                          ),
                        ),
                        if (detail != null && detail.isNotEmpty) ...[
                          const Text(
                            ' • ',
                            style: TextStyle(
                              fontSize: 11,
                              color: LibraryPalette.muted,
                            ),
                          ),
                          Expanded(
                            child: Text(
                              detail,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: const TextStyle(
                                fontSize: 11,
                                color: LibraryPalette.muted,
                              ),
                            ),
                          ),
                        ],
                      ],
                    ),
                    const SizedBox(height: 7),
                    ClipRRect(
                      borderRadius: BorderRadius.circular(99),
                      child: LinearProgressIndicator(
                        value: progress,
                        minHeight: 4,
                        backgroundColor: AppTheme.muted,
                        valueColor: AlwaysStoppedAnimation<Color>(kind.color),
                      ),
                    ),
                    const SizedBox(height: 5),
                    Text(
                      remaining != null
                          ? formatTimeLeft(remaining)
                          : '$pct% ${kind.progressVerb}',
                      style: const TextStyle(
                        fontSize: 11,
                        fontWeight: FontWeight.w500,
                        color: LibraryPalette.muted,
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(width: 10),
              Semantics(
                button: true,
                label: 'Continue ${item.story.title}',
                child: SizedBox(
                  width: 44,
                  height: 44,
                  child: IconButton(
                    onPressed: onOpen,
                    tooltip: kind.ctaLabel,
                    style: IconButton.styleFrom(
                      side: BorderSide(
                        color: kind.color.withValues(alpha: 0.45),
                      ),
                      shape: const CircleBorder(),
                    ),
                    icon: Icon(
                      Icons.play_arrow_rounded,
                      color: kind.color,
                      size: 22,
                    ),
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
