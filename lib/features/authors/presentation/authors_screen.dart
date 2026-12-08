import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../core/api_exception.dart';
import '../../../core/app_theme.dart';
import '../data/authors_repository.dart';
import 'authors_providers.dart';
import 'widgets/author_avatar.dart';
import 'widgets/author_row.dart';
import 'widgets/authors_filter_sheet.dart';

class AuthorsScreen extends ConsumerStatefulWidget {
  const AuthorsScreen({super.key});

  @override
  ConsumerState<AuthorsScreen> createState() => _AuthorsScreenState();
}

class _AuthorsScreenState extends ConsumerState<AuthorsScreen> {
  final _searchController = TextEditingController();
  final _scrollController = ScrollController();
  Timer? _debounce;

  AuthorsQuery _query = const AuthorsQuery();
  final List<AuthorSummary> _extraAuthors = [];
  int _loadedPage = 1;
  bool _loadingMore = false;
  bool _hasMore = false;

  @override
  void initState() {
    super.initState();
    _scrollController.addListener(_onScroll);
  }

  @override
  void dispose() {
    _debounce?.cancel();
    _scrollController
      ..removeListener(_onScroll)
      ..dispose();
    _searchController.dispose();
    super.dispose();
  }

  void _onScroll() {
    if (_loadingMore || !_hasMore || !_scrollController.hasClients) return;
    final pos = _scrollController.position;
    if (pos.pixels >= pos.maxScrollExtent - 320) {
      unawaited(_loadNextPage());
    }
  }

  Future<void> _loadNextPage() async {
    if (_loadingMore || !_hasMore) return;
    setState(() => _loadingMore = true);
    final nextPage = _loadedPage + 1;
    final currentQuery = _query;
    try {
      final page = await ref.read(
        authorsDirectoryProvider(currentQuery.copyWith(page: nextPage)).future,
      );
      if (!mounted || _query != currentQuery) return;
      setState(() {
        _extraAuthors.addAll(page.results);
        _loadedPage = nextPage;
        _hasMore = page.hasNext;
        _loadingMore = false;
      });
    } catch (_) {
      if (!mounted) return;
      setState(() => _loadingMore = false);
    }
  }

  void _updateQuery(AuthorsQuery next) {
    setState(() {
      _query = next.copyWith(page: 1);
      _extraAuthors.clear();
      _loadedPage = 1;
      _loadingMore = false;
      _hasMore = false;
    });
  }

  void _onSearchChanged(String value) {
    setState(() {});
    _debounce?.cancel();
    final trimmed = value.trim();
    if (trimmed.isEmpty) {
      if (_query.q.isNotEmpty) {
        _updateQuery(_query.copyWith(q: ''));
      }
      return;
    }
    if (trimmed.length < 2) return;
    _debounce = Timer(const Duration(milliseconds: 350), () {
      if (!mounted) return;
      _updateQuery(_query.copyWith(q: trimmed));
    });
  }

  Future<void> _openFilterSheet(
    AuthorsOverview? overview,
    int? totalCount,
  ) async {
    final result = await showAuthorsFilterSheet(
      context,
      current: _query,
      overview: overview,
      lastTotalCount: totalCount,
    );
    if (result != null && result != _query) {
      _updateQuery(result);
    }
  }

  Future<void> _refresh() async {
    setState(() {
      _extraAuthors.clear();
      _loadedPage = 1;
      _loadingMore = false;
    });
    ref.invalidate(authorsOverviewProvider);
    ref.invalidate(authorsDirectoryProvider(_query));
    await Future.wait<void>([
      ref
          .read(authorsOverviewProvider.future)
          .then<void>((_) {})
          .catchError((_) {}),
      ref
          .read(authorsDirectoryProvider(_query).future)
          .then<void>((_) {})
          .catchError((_) {}),
    ]);
  }

  String _countryLabelFor(String code, AuthorsOverview? overview) {
    if (overview != null) {
      for (final c in overview.countries) {
        if (c.country == code) return c.label;
      }
    }
    return code;
  }

  @override
  Widget build(BuildContext context) {
    final overviewAsync = ref.watch(authorsOverviewProvider);
    final directoryAsync = ref.watch(authorsDirectoryProvider(_query));
    final overview = overviewAsync.asData?.value;
    final firstPage = directoryAsync.asData?.value;

    if (firstPage != null && _loadedPage == 1) {
      _hasMore = firstPage.hasNext;
    }

    final allAuthors = <AuthorSummary>[
      ...?firstPage?.results,
      ..._extraAuthors,
    ];
    final showRail =
        _query.sort == 'az' &&
        overview != null &&
        overview.letters.isNotEmpty &&
        allAuthors.isNotEmpty;

    return Scaffold(
      backgroundColor: Colors.white,
      appBar: AppBar(
        backgroundColor: AuthorsPalette.headerBg,
        foregroundColor: AppTheme.foreground,
        surfaceTintColor: Colors.transparent,
        elevation: 0,
        shape: const Border(
          bottom: BorderSide(color: AuthorsPalette.headerBorder),
        ),
        title: const Text(
          'Authors',
          style: TextStyle(
            fontFamily: AppTheme.displayFont,
            fontSize: 20,
            fontWeight: FontWeight.w700,
            color: AppTheme.foreground,
          ),
        ),
        actions: [
          Semantics(
            button: true,
            label: 'Sort and filter',
            child: SizedBox(
              width: 44,
              height: 44,
              child: IconButton(
                tooltip: 'Sort and filter',
                onPressed: () =>
                    _openFilterSheet(overview, firstPage?.totalCount),
                icon: const Icon(
                  Icons.tune_rounded,
                  color: AppTheme.foreground,
                ),
              ),
            ),
          ),
          const SizedBox(width: 8),
        ],
      ),
      body: Column(
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 12, 16, 8),
            child: SizedBox(
              height: 46,
              child: TextField(
                controller: _searchController,
                onChanged: _onSearchChanged,
                textInputAction: TextInputAction.search,
                onSubmitted: (value) {
                  _debounce?.cancel();
                  _updateQuery(_query.copyWith(q: value.trim()));
                },
                decoration: InputDecoration(
                  hintText: 'Search authors...',
                  isDense: true,
                  contentPadding: const EdgeInsets.symmetric(
                    horizontal: 14,
                    vertical: 11,
                  ),
                  prefixIcon: const Icon(
                    Icons.search_rounded,
                    size: 19,
                    color: AuthorsPalette.muted,
                  ),
                  suffixIcon: _searchController.text.isEmpty
                      ? null
                      : Semantics(
                          button: true,
                          label: 'Clear search',
                          child: IconButton(
                            tooltip: 'Clear search',
                            onPressed: () {
                              _searchController.clear();
                              _onSearchChanged('');
                            },
                            icon: const Icon(Icons.close_rounded, size: 18),
                          ),
                        ),
                  border: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(14),
                    borderSide: const BorderSide(color: AppTheme.border),
                  ),
                  enabledBorder: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(14),
                    borderSide: const BorderSide(color: AppTheme.border),
                  ),
                  focusedBorder: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(14),
                    borderSide: const BorderSide(
                      color: AuthorsPalette.buttonFill,
                      width: 1.6,
                    ),
                  ),
                ),
              ),
            ),
          ),
          _DirectoryChipBar(
            query: _query,
            countryLabel: _query.country.isEmpty
                ? ''
                : _countryLabelFor(_query.country, overview),
            onClearAll: () {
              _searchController.clear();
              _updateQuery(const AuthorsQuery());
            },
            onOpenFilters: () =>
                _openFilterSheet(overview, firstPage?.totalCount),
            onClearLetter: () => _updateQuery(_query.copyWith(letter: '')),
          ),
          Expanded(
            child: Stack(
              children: [
                RefreshIndicator(
                  onRefresh: _refresh,
                  child: directoryAsync.when(
                    loading: () => const _AuthorsSkeleton(),
                    error: (error, _) => _AuthorsErrorView(
                      error: error,
                      onRetry: () =>
                          ref.invalidate(authorsDirectoryProvider(_query)),
                    ),
                    data: (_) => allAuthors.isEmpty
                        ? _AuthorsEmptyView(
                            query: _query.q,
                            onByEra: () => _openFilterSheet(
                              overview,
                              firstPage?.totalCount,
                            ),
                            onByCountry: () => _openFilterSheet(
                              overview,
                              firstPage?.totalCount,
                            ),
                          )
                        : _buildDirectoryList(
                            authors: allAuthors,
                            overview: overview,
                            rightInset: showRail ? 26 : 0,
                          ),
                  ),
                ),
                if (showRail)
                  Positioned(
                    top: 12,
                    bottom: 12,
                    right: 2,
                    child: _LetterSideRail(
                      letters: overview.letters,
                      selected: _query.letter,
                      onSelect: (letter) => _updateQuery(
                        _query.copyWith(
                          letter: _query.letter == letter ? '' : letter,
                        ),
                      ),
                    ),
                  ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildDirectoryList({
    required List<AuthorSummary> authors,
    required AuthorsOverview? overview,
    required double rightInset,
  }) {
    final showOverviewSections = !_query.hasActiveFilters && overview != null;
    final grouped = _query.sort == 'az' ? groupAuthorsByLetter(authors) : null;

    return ListView(
      controller: _scrollController,
      physics: const AlwaysScrollableScrollPhysics(),
      padding: EdgeInsets.fromLTRB(16, 10, 16 + rightInset, 36),
      children: [
        if (showOverviewSections && overview.featured.isNotEmpty) ...[
          const Text(
            'Popular this month',
            style: TextStyle(
              fontFamily: AppTheme.displayFont,
              fontSize: 17,
              fontWeight: FontWeight.w700,
              color: AppTheme.foreground,
            ),
          ),
          const SizedBox(height: 10),
          SizedBox(
            height: 158,
            child: ListView.separated(
              scrollDirection: Axis.horizontal,
              itemCount: overview.featured.length,
              separatorBuilder: (_, _) => const SizedBox(width: 10),
              itemBuilder: (context, index) {
                final featured = overview.featured[index];
                return _FeaturedAuthorCard(
                  author: featured,
                  onTap: () => context.push('/authors/${featured.routeKey}'),
                );
              },
            ),
          ),
          const SizedBox(height: 18),
        ],
        if (showOverviewSections) ...[
          _TraditionalBannerCard(
            count: overview.traditionalCount,
            onTap: () => context.push('/traditional-tales'),
          ),
          const SizedBox(height: 20),
        ],
        if (grouped != null) ...[
          for (var g = 0; g < grouped.length; g++) ...[
            if (g > 0) const SizedBox(height: 16),
            Padding(
              padding: const EdgeInsets.only(left: 4, bottom: 8),
              child: Text(
                grouped[g].letter,
                style: const TextStyle(
                  fontFamily: AppTheme.displayFont,
                  fontSize: 15,
                  fontWeight: FontWeight.w700,
                  color: AuthorsPalette.buttonFill,
                ),
              ),
            ),
            for (var i = 0; i < grouped[g].authors.length; i++) ...[
              if (i > 0) const SizedBox(height: 8),
              AuthorRow(
                author: grouped[g].authors[i],
                onTap: () =>
                    context.push('/authors/${grouped[g].authors[i].routeKey}'),
              ),
            ],
          ],
        ] else ...[
          for (var i = 0; i < authors.length; i++) ...[
            if (i > 0) const SizedBox(height: 8),
            AuthorRow(
              author: authors[i],
              onTap: () => context.push('/authors/${authors[i].routeKey}'),
            ),
          ],
        ],
        if (_loadingMore)
          const Padding(
            padding: EdgeInsets.symmetric(vertical: 20),
            child: Center(
              child: SizedBox(
                width: 24,
                height: 24,
                child: CircularProgressIndicator(strokeWidth: 2.5),
              ),
            ),
          ),
      ],
    );
  }
}

class _DirectoryChipBar extends StatelessWidget {
  const _DirectoryChipBar({
    required this.query,
    required this.countryLabel,
    required this.onClearAll,
    required this.onOpenFilters,
    required this.onClearLetter,
  });

  final AuthorsQuery query;
  final String countryLabel;
  final VoidCallback onClearAll;
  final VoidCallback onOpenFilters;
  final VoidCallback onClearLetter;

  @override
  Widget build(BuildContext context) {
    final allSelected = !query.hasActiveFilters && query.sort == 'az';

    return SingleChildScrollView(
      scrollDirection: Axis.horizontal,
      padding: const EdgeInsets.fromLTRB(16, 0, 16, 8),
      child: Row(
        children: [
          _FilterPill(label: 'All', selected: allSelected, onTap: onClearAll),
          const SizedBox(width: 8),
          _FilterPill(
            label: query.era.isEmpty ? 'Era' : eraDisplayLabel(query.era),
            selected: query.era.isNotEmpty,
            onTap: onOpenFilters,
          ),
          const SizedBox(width: 8),
          _FilterPill(
            label: query.country.isEmpty ? 'Country' : countryLabel,
            selected: query.country.isNotEmpty,
            onTap: onOpenFilters,
          ),
          if (query.letter.isNotEmpty) ...[
            const SizedBox(width: 8),
            _FilterPill(
              label: 'Letter: ${query.letter}',
              selected: true,
              trailingIcon: Icons.close_rounded,
              onTap: onClearLetter,
            ),
          ],
          const SizedBox(width: 8),
          _FilterPill(
            label: sortDisplayLabel(query.sort),
            selected: query.sort != 'az',
            trailingIcon: Icons.keyboard_arrow_down_rounded,
            onTap: onOpenFilters,
          ),
        ],
      ),
    );
  }
}

class _FilterPill extends StatelessWidget {
  const _FilterPill({
    required this.label,
    required this.selected,
    required this.onTap,
    this.trailingIcon,
  });

  final String label;
  final bool selected;
  final VoidCallback onTap;
  final IconData? trailingIcon;

  @override
  Widget build(BuildContext context) => InkWell(
    onTap: onTap,
    borderRadius: BorderRadius.circular(999),
    child: ConstrainedBox(
      constraints: const BoxConstraints(minHeight: 44),
      child: Center(
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 13, vertical: 8),
          decoration: BoxDecoration(
            color: selected ? AuthorsPalette.highlightBg : Colors.white,
            borderRadius: BorderRadius.circular(999),
            border: Border.all(
              color: selected ? AuthorsPalette.buttonFill : AppTheme.border,
            ),
          ),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Text(
                label,
                style: TextStyle(
                  fontSize: 13,
                  fontWeight: FontWeight.w600,
                  color: selected
                      ? AuthorsPalette.highlightText
                      : AppTheme.foreground,
                ),
              ),
              if (trailingIcon != null) ...[
                const SizedBox(width: 4),
                Icon(
                  trailingIcon,
                  size: 15,
                  color: selected
                      ? AuthorsPalette.highlightText
                      : AuthorsPalette.muted,
                ),
              ],
            ],
          ),
        ),
      ),
    ),
  );
}

class _FeaturedAuthorCard extends StatelessWidget {
  const _FeaturedAuthorCard({required this.author, required this.onTap});

  final AuthorSummary author;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) => SizedBox(
    width: 132,
    child: Material(
      color: Colors.white,
      borderRadius: BorderRadius.circular(16),
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: onTap,
        child: Container(
          padding: const EdgeInsets.all(12),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(16),
            border: Border.all(color: AppTheme.border),
          ),
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              AuthorAvatar(
                name: author.name,
                imageUrl: author.image,
                size: 62,
                showPinkRing: true,
              ),
              const SizedBox(height: 10),
              Text(
                author.name,
                maxLines: 2,
                textAlign: TextAlign.center,
                overflow: TextOverflow.ellipsis,
                style: const TextStyle(
                  fontFamily: AppTheme.displayFont,
                  fontSize: 13,
                  fontWeight: FontWeight.w700,
                  height: 1.2,
                  color: AppTheme.foreground,
                ),
              ),
              const SizedBox(height: 4),
              Text(
                author.storiesCount == 1
                    ? '1 story'
                    : '${author.storiesCount} stories',
                style: const TextStyle(
                  fontSize: 11,
                  color: AuthorsPalette.muted,
                ),
              ),
            ],
          ),
        ),
      ),
    ),
  );
}

class _TraditionalBannerCard extends StatelessWidget {
  const _TraditionalBannerCard({required this.count, required this.onTap});

  final int count;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) => Material(
    color: Colors.transparent,
    borderRadius: BorderRadius.circular(18),
    clipBehavior: Clip.antiAlias,
    child: Ink(
      decoration: const BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: AuthorsPalette.heroGradient,
        ),
      ),
      child: InkWell(
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: Row(
            children: [
              Container(
                width: 44,
                height: 44,
                decoration: BoxDecoration(
                  color: Colors.white.withValues(alpha: 0.14),
                  shape: BoxShape.circle,
                ),
                child: const Icon(
                  Icons.auto_stories_rounded,
                  color: Colors.white,
                  size: 22,
                ),
              ),
              const SizedBox(width: 14),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Text(
                      'Traditional tales',
                      style: TextStyle(
                        fontFamily: AppTheme.displayFont,
                        fontSize: 16,
                        fontWeight: FontWeight.w700,
                        color: Colors.white,
                      ),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      count > 0
                          ? '$count folk tales, fairy tales & legends'
                          : 'Folk tales, fairy tales & legends',
                      style: TextStyle(
                        fontSize: 12,
                        color: Colors.white.withValues(alpha: 0.78),
                      ),
                    ),
                  ],
                ),
              ),
              const Icon(
                Icons.chevron_right_rounded,
                color: Colors.white,
                size: 22,
              ),
            ],
          ),
        ),
      ),
    ),
  );
}

class _LetterSideRail extends StatelessWidget {
  const _LetterSideRail({
    required this.letters,
    required this.selected,
    required this.onSelect,
  });

  final List<String> letters;
  final String selected;
  final ValueChanged<String> onSelect;

  @override
  Widget build(BuildContext context) => Container(
    width: 24,
    padding: const EdgeInsets.symmetric(vertical: 4),
    child: Center(
      child: SingleChildScrollView(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            for (final letter in letters)
              GestureDetector(
                behavior: HitTestBehavior.opaque,
                onTap: () => onSelect(letter),
                child: Padding(
                  padding: const EdgeInsets.symmetric(vertical: 2),
                  child: Text(
                    letter,
                    style: TextStyle(
                      fontSize: 10,
                      fontWeight: selected == letter
                          ? FontWeight.w800
                          : FontWeight.w600,
                      color: selected == letter
                          ? AuthorsPalette.buttonFill
                          : AuthorsPalette.muted,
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

class _AuthorsEmptyView extends StatelessWidget {
  const _AuthorsEmptyView({
    required this.query,
    required this.onByEra,
    required this.onByCountry,
  });

  final String query;
  final VoidCallback onByEra;
  final VoidCallback onByCountry;

  @override
  Widget build(BuildContext context) => ListView(
    physics: const AlwaysScrollableScrollPhysics(),
    padding: const EdgeInsets.fromLTRB(24, 56, 24, 40),
    children: [
      Center(
        child: Container(
          width: 64,
          height: 64,
          decoration: const BoxDecoration(
            color: AuthorsPalette.headerBg,
            shape: BoxShape.circle,
          ),
          child: const Icon(
            Icons.person_search_rounded,
            color: AuthorsPalette.buttonFill,
            size: 30,
          ),
        ),
      ),
      const SizedBox(height: 16),
      const Text(
        'No authors found',
        textAlign: TextAlign.center,
        style: TextStyle(
          fontFamily: AppTheme.displayFont,
          fontSize: 19,
          fontWeight: FontWeight.w700,
          color: AppTheme.foreground,
        ),
      ),
      const SizedBox(height: 8),
      Text(
        query.trim().isNotEmpty
            ? 'No authors matched “${query.trim()}”. Try another name or browse by era or country.'
            : 'No authors match your current filters. Try browsing by era or country.',
        textAlign: TextAlign.center,
        style: const TextStyle(
          fontSize: 14,
          height: 1.45,
          color: AuthorsPalette.muted,
        ),
      ),
      const SizedBox(height: 20),
      Wrap(
        alignment: WrapAlignment.center,
        spacing: 10,
        runSpacing: 8,
        children: [
          ActionChip(
            label: const Text('By era'),
            backgroundColor: Colors.white,
            side: const BorderSide(color: AppTheme.border),
            onPressed: onByEra,
          ),
          ActionChip(
            label: const Text('By country'),
            backgroundColor: Colors.white,
            side: const BorderSide(color: AppTheme.border),
            onPressed: onByCountry,
          ),
        ],
      ),
    ],
  );
}

class _AuthorsErrorView extends StatelessWidget {
  const _AuthorsErrorView({required this.error, required this.onRetry});

  final Object error;
  final VoidCallback onRetry;

  @override
  Widget build(BuildContext context) => ListView(
    physics: const AlwaysScrollableScrollPhysics(),
    padding: const EdgeInsets.fromLTRB(24, 60, 24, 40),
    children: [
      Center(
        child: Container(
          width: 56,
          height: 56,
          decoration: const BoxDecoration(
            color: AuthorsPalette.headerBg,
            shape: BoxShape.circle,
          ),
          child: const Icon(
            Icons.wifi_off_rounded,
            color: AuthorsPalette.buttonFill,
            size: 26,
          ),
        ),
      ),
      const SizedBox(height: 16),
      const Text(
        'Could not load authors',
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
        error is ApiException
            ? (error as ApiException).message
            : 'Please check your connection and try again.',
        textAlign: TextAlign.center,
        style: const TextStyle(fontSize: 14, color: AuthorsPalette.muted),
      ),
      const SizedBox(height: 20),
      Center(
        child: FilledButton.icon(
          onPressed: onRetry,
          style: FilledButton.styleFrom(
            backgroundColor: AuthorsPalette.buttonFill,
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

class _AuthorsSkeleton extends StatelessWidget {
  const _AuthorsSkeleton();

  @override
  Widget build(BuildContext context) => ListView.separated(
    padding: const EdgeInsets.fromLTRB(16, 12, 16, 36),
    itemCount: 6,
    separatorBuilder: (_, _) => const SizedBox(height: 10),
    itemBuilder: (context, index) => Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: AppTheme.border),
      ),
      child: Row(
        children: [
          Container(
            width: 48,
            height: 48,
            decoration: const BoxDecoration(
              color: Color(0xFFECEEF1),
              shape: BoxShape.circle,
            ),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Container(
                  width: 140,
                  height: 15,
                  decoration: BoxDecoration(
                    color: const Color(0xFFECEEF1),
                    borderRadius: BorderRadius.circular(6),
                  ),
                ),
                const SizedBox(height: 6),
                Container(
                  width: 100,
                  height: 12,
                  decoration: BoxDecoration(
                    color: const Color(0xFFF2F3F5),
                    borderRadius: BorderRadius.circular(6),
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    ),
  );
}
