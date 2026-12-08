import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../core/app_theme.dart';
import '../../../core/providers.dart';
import '../data/search_repository.dart';
import 'widgets/search_empty_discovery.dart';
import 'widgets/search_header_field.dart';
import 'widgets/search_logic.dart';
import 'widgets/search_result_tiles.dart';
import 'widgets/search_states.dart';

final searchRepositoryProvider = Provider<SearchRepository>(
  (ref) => SearchRepository(ref.watch(apiClientProvider)),
);

typedef SearchFetcher =
    Future<SearchResults> Function(
      String query, {
      required int titlePage,
      required int authorPage,
      required int chapterPage,
    });

final searchFetcherProvider = Provider<SearchFetcher>(
  (ref) => ref.watch(searchRepositoryProvider).search,
);

class SearchScreen extends ConsumerStatefulWidget {
  const SearchScreen({super.key});

  @override
  ConsumerState<SearchScreen> createState() => _SearchScreenState();
}

class _SearchScreenState extends ConsumerState<SearchScreen>
    with SingleTickerProviderStateMixin {
  final _controller = TextEditingController();
  final _focusNode = FocusNode();
  final _debouncer = SearchDebouncer();
  final _recentStore = const RecentSearchesStore();

  late final TabController _tabController;

  List<String> _recentSearches = const [];
  String _activeQuery = '';
  int _titlePage = 1;
  int _authorPage = 1;
  int _chapterPage = 1;

  int _requestId = 0;
  bool _loading = false;
  Object? _error;
  SearchResults? _results;

  @override
  void initState() {
    super.initState();
    _tabController = TabController(length: 3, vsync: this);
    unawaited(_loadRecentSearches());
  }

  @override
  void dispose() {
    _debouncer.dispose();
    _tabController.dispose();
    _controller.dispose();
    _focusNode.dispose();
    super.dispose();
  }

  Future<void> _loadRecentSearches() async {
    final loaded = await _recentStore.load();
    if (!mounted) return;
    setState(() => _recentSearches = loaded);
  }

  Future<void> _saveRecent(String query) async {
    final updated = await _recentStore.add(query);
    if (!mounted) return;
    setState(() => _recentSearches = updated);
  }

  Future<void> _removeRecent(String query) async {
    final updated = await _recentStore.remove(query);
    if (!mounted) return;
    setState(() => _recentSearches = updated);
  }

  Future<void> _clearRecent() async {
    final updated = await _recentStore.clear();
    if (!mounted) return;
    setState(() => _recentSearches = updated);
  }

  void _onQueryChanged(String value) {
    final trimmed = value.trim();
    setState(() {});

    if (trimmed.isEmpty) {
      _debouncer.cancel();
      _requestId++;
      setState(() {
        _activeQuery = '';
        _results = null;
        _error = null;
        _loading = false;
        _titlePage = _authorPage = _chapterPage = 1;
      });
      return;
    }

    if (trimmed.length < 2) {
      _debouncer.cancel();
      return;
    }

    _debouncer.run(() {
      _executeSearch(trimmed, resetPages: true, saveOnSubmit: false);
    });
  }

  void _onSubmitted(String value) {
    final trimmed = value.trim();
    _debouncer.cancel();
    if (trimmed.isEmpty) return;
    _executeSearch(trimmed, resetPages: true, saveOnSubmit: true);
  }

  void _selectQuery(String query) {
    _controller.text = query;
    _controller.selection = TextSelection.collapsed(offset: query.length);
    _debouncer.cancel();
    _executeSearch(query.trim(), resetPages: true, saveOnSubmit: true);
  }

  void _clearField() {
    _controller.clear();
    _onQueryChanged('');
    _focusNode.requestFocus();
  }

  Future<void> _executeSearch(
    String query, {
    required bool resetPages,
    required bool saveOnSubmit,
  }) async {
    if (resetPages) {
      _titlePage = 1;
      _authorPage = 1;
      _chapterPage = 1;
    }
    final requestId = ++_requestId;
    setState(() {
      _activeQuery = query;
      _loading = true;
      _error = null;
    });

    if (saveOnSubmit) {
      unawaited(_saveRecent(query));
    }

    try {
      final fetched = await ref.read(searchFetcherProvider)(
        query,
        titlePage: _titlePage,
        authorPage: _authorPage,
        chapterPage: _chapterPage,
      );
      if (!mounted || requestId != _requestId) return;
      setState(() {
        _results = fetched;
        _loading = false;
        _error = null;
      });
      final totalLoaded =
          fetched.titles.results.length +
          fetched.authors.results.length +
          fetched.chapters.results.length;
      if (!saveOnSubmit && totalLoaded > 0) {
        unawaited(_saveRecent(query));
      }
    } catch (error) {
      if (!mounted || requestId != _requestId) return;
      setState(() {
        _error = error;
        _loading = false;
      });
    }
  }

  void _changePage({int? titlePage, int? authorPage, int? chapterPage}) {
    if (_activeQuery.isEmpty) return;
    if (titlePage != null) _titlePage = titlePage;
    if (authorPage != null) _authorPage = authorPage;
    if (chapterPage != null) _chapterPage = chapterPage;
    _executeSearch(_activeQuery, resetPages: false, saveOnSubmit: false);
  }

  String _tabLabel(String title, SearchPage<dynamic>? page) {
    if (page == null) return title;
    final count = formatTabCount(
      page.results.length,
      hasMore: page.page < page.pages,
    );
    return '$title $count';
  }

  @override
  Widget build(BuildContext context) {
    final showResultsMode = _activeQuery.isNotEmpty;
    final results = _results;

    return Scaffold(
      backgroundColor: Colors.white,
      body: Column(
        children: [
          SearchHeaderField(
            controller: _controller,
            focusNode: _focusNode,
            hasText: _controller.text.isNotEmpty,
            onBack: () => Navigator.of(context).maybePop(),
            onChanged: _onQueryChanged,
            onSubmitted: _onSubmitted,
            onClear: _clearField,
            bottom: showResultsMode
                ? TabBar(
                    controller: _tabController,
                    labelColor: SearchPalette.buttonFill,
                    unselectedLabelColor: SearchPalette.muted,
                    indicatorColor: SearchPalette.buttonFill,
                    indicatorWeight: 2.5,
                    labelStyle: const TextStyle(
                      fontSize: 13,
                      fontWeight: FontWeight.w700,
                    ),
                    unselectedLabelStyle: const TextStyle(
                      fontSize: 13,
                      fontWeight: FontWeight.w600,
                    ),
                    tabs: [
                      Tab(text: _tabLabel('Titles', results?.titles)),
                      Tab(text: _tabLabel('Authors', results?.authors)),
                      Tab(text: _tabLabel('Chapters', results?.chapters)),
                    ],
                  )
                : null,
          ),
          Expanded(
            child: !showResultsMode
                ? SearchEmptyDiscovery(
                    recentSearches: _recentSearches,
                    onSelectQuery: _selectQuery,
                    onRemoveRecent: _removeRecent,
                    onClearRecent: _clearRecent,
                    onBrowseGenres: () => context.go('/library'),
                    onBrowseCountries: () => context.push('/story-map'),
                    onBrowseQuickReads: () => context.go('/library'),
                  )
                : _buildResultsBody(results),
          ),
        ],
      ),
    );
  }

  Widget _buildResultsBody(SearchResults? results) {
    if (_loading && results == null) {
      return const SearchResultsSkeleton();
    }

    if (_error != null && results == null) {
      return SearchErrorView(
        error: _error!,
        onRetry: () => _executeSearch(
          _activeQuery,
          resetPages: false,
          saveOnSubmit: false,
        ),
      );
    }

    if (results == null) {
      return const SearchResultsSkeleton();
    }

    final allEmpty =
        results.titles.results.isEmpty &&
        results.authors.results.isEmpty &&
        results.chapters.results.isEmpty;

    if (allEmpty) {
      final didYouMean = suggestCorrection(_activeQuery, [
        ..._recentSearches,
        ...popularSearchQueries,
      ]);
      return SearchNoResultsView(
        query: _activeQuery,
        didYouMean: didYouMean,
        onSelectQuery: _selectQuery,
        onBrowseAll: () => context.go('/library'),
      );
    }

    final didYouMean = suggestCorrection(_activeQuery, [
      ..._recentSearches,
      ...popularSearchQueries,
    ]);

    return Stack(
      children: [
        TabBarView(
          controller: _tabController,
          children: [
            _buildTitlesTab(results.titles, didYouMean: didYouMean),
            _buildAuthorsTab(results.authors, didYouMean: didYouMean),
            _buildChaptersTab(results.chapters, didYouMean: didYouMean),
          ],
        ),
        if (_loading)
          const Positioned(
            top: 0,
            left: 0,
            right: 0,
            child: LinearProgressIndicator(
              minHeight: 2.5,
              color: SearchPalette.buttonFill,
              backgroundColor: SearchPalette.highlightBg,
            ),
          ),
      ],
    );
  }

  Widget _buildTitlesTab(
    SearchPage<dynamic> page, {
    required String? didYouMean,
  }) {
    final titlesPage = _results!.titles;
    if (titlesPage.results.isEmpty) {
      return SearchNoResultsView(
        query: _activeQuery,
        didYouMean: didYouMean,
        onSelectQuery: _selectQuery,
        onBrowseAll: () => context.go('/library'),
      );
    }

    final countLabel = formatTabCount(
      titlesPage.results.length,
      hasMore: titlesPage.page < titlesPage.pages,
    );

    return _PagedResultList(
      header: Padding(
        padding: const EdgeInsets.fromLTRB(16, 12, 16, 4),
        child: Row(
          children: [
            Expanded(
              child: Text(
                '$countLabel titles for “$_activeQuery”',
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: const TextStyle(
                  fontSize: 13,
                  fontWeight: FontWeight.w600,
                  color: AppTheme.foreground,
                ),
              ),
            ),
            const SizedBox(width: 8),
            const Text(
              'Best match',
              style: TextStyle(
                fontSize: 12,
                fontWeight: FontWeight.w500,
                color: SearchPalette.muted,
              ),
            ),
          ],
        ),
      ),
      page: titlesPage.page,
      pages: titlesPage.pages,
      onPrevious: () => _changePage(titlePage: _titlePage - 1),
      onNext: () => _changePage(titlePage: _titlePage + 1),
      itemCount: titlesPage.results.length,
      itemBuilder: (context, index) {
        final story = titlesPage.results[index];
        return TitleResultTile(
          story: story,
          query: _activeQuery,
          onTap: () => context.push('/story/${story.slug}'),
        );
      },
    );
  }

  Widget _buildAuthorsTab(
    SearchPage<AuthorResult> authorsPage, {
    required String? didYouMean,
  }) {
    if (authorsPage.results.isEmpty) {
      return SearchNoResultsView(
        query: _activeQuery,
        didYouMean: didYouMean,
        onSelectQuery: _selectQuery,
        onBrowseAll: () => context.go('/library'),
      );
    }

    return _PagedResultList(
      page: authorsPage.page,
      pages: authorsPage.pages,
      onPrevious: () => _changePage(authorPage: _authorPage - 1),
      onNext: () => _changePage(authorPage: _authorPage + 1),
      itemCount: authorsPage.results.length + 1,
      itemBuilder: (context, index) {
        if (index == authorsPage.results.length) {
          return Material(
            color: SearchPalette.headerBg,
            borderRadius: BorderRadius.circular(14),
            clipBehavior: Clip.antiAlias,
            child: InkWell(
              onTap: () => context.push('/authors'),
              child: Container(
                constraints: const BoxConstraints(minHeight: 52),
                padding: const EdgeInsets.symmetric(
                  horizontal: 14,
                  vertical: 12,
                ),
                decoration: BoxDecoration(
                  borderRadius: BorderRadius.circular(14),
                  border: Border.all(color: SearchPalette.headerBorder),
                ),
                child: const Row(
                  children: [
                    Icon(
                      Icons.people_outline_rounded,
                      size: 20,
                      color: SearchPalette.buttonFill,
                    ),
                    SizedBox(width: 10),
                    Expanded(
                      child: Text(
                        'See all authors',
                        style: TextStyle(
                          fontFamily: AppTheme.displayFont,
                          fontSize: 14,
                          fontWeight: FontWeight.w700,
                          color: SearchPalette.buttonFill,
                        ),
                      ),
                    ),
                    Icon(
                      Icons.chevron_right_rounded,
                      size: 20,
                      color: SearchPalette.buttonFill,
                    ),
                  ],
                ),
              ),
            ),
          );
        }
        final author = authorsPage.results[index];
        return AuthorResultTile(
          author: author,
          query: _activeQuery,
          onTap: () => context.push('/authors/${author.id}'),
        );
      },
    );
  }

  Widget _buildChaptersTab(
    SearchPage<ChapterResult> chaptersPage, {
    required String? didYouMean,
  }) {
    if (chaptersPage.results.isEmpty) {
      return SearchNoResultsView(
        query: _activeQuery,
        didYouMean: didYouMean,
        onSelectQuery: _selectQuery,
        onBrowseAll: () => context.go('/library'),
      );
    }

    return _PagedResultList(
      page: chaptersPage.page,
      pages: chaptersPage.pages,
      onPrevious: () => _changePage(chapterPage: _chapterPage - 1),
      onNext: () => _changePage(chapterPage: _chapterPage + 1),
      itemCount: chaptersPage.results.length,
      itemBuilder: (context, index) {
        final chapter = chaptersPage.results[index];
        return ChapterResultTile(
          chapter: chapter,
          query: _activeQuery,
          onTap: () {
            if (chapter.chapterSlug.isNotEmpty) {
              context.push('/read/${chapter.storySlug}/${chapter.chapterSlug}');
            } else {
              context.push('/story/${chapter.storySlug}');
            }
          },
        );
      },
    );
  }
}

class _PagedResultList extends StatelessWidget {
  const _PagedResultList({
    required this.itemCount,
    required this.itemBuilder,
    required this.page,
    required this.pages,
    required this.onPrevious,
    required this.onNext,
    this.header,
  });

  final Widget? header;
  final int itemCount;
  final IndexedWidgetBuilder itemBuilder;
  final int page;
  final int pages;
  final VoidCallback onPrevious;
  final VoidCallback onNext;

  @override
  Widget build(BuildContext context) => Column(
    children: [
      ?header,
      Expanded(
        child: ListView.separated(
          padding: const EdgeInsets.fromLTRB(16, 10, 16, 20),
          itemCount: itemCount,
          separatorBuilder: (_, _) => const SizedBox(height: 10),
          itemBuilder: itemBuilder,
        ),
      ),
      if (pages > 1)
        SafeArea(
          top: false,
          child: Container(
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
            decoration: const BoxDecoration(
              color: Colors.white,
              border: Border(top: BorderSide(color: AppTheme.border)),
            ),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                IconButton(
                  onPressed: page > 1 ? onPrevious : null,
                  icon: const Icon(Icons.chevron_left_rounded),
                  tooltip: 'Previous page',
                ),
                Text(
                  'Page $page of $pages',
                  style: const TextStyle(
                    fontSize: 13,
                    fontWeight: FontWeight.w600,
                    color: AppTheme.foreground,
                  ),
                ),
                IconButton(
                  onPressed: page < pages ? onNext : null,
                  icon: const Icon(Icons.chevron_right_rounded),
                  tooltip: 'Next page',
                ),
              ],
            ),
          ),
        ),
    ],
  );
}
