import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../core/api_exception.dart';
import '../../../core/app_theme.dart';
import '../data/authors_repository.dart';
import 'authors_providers.dart';
import 'widgets/author_row.dart';

class TraditionalTalesScreen extends ConsumerStatefulWidget {
  const TraditionalTalesScreen({super.key});

  @override
  ConsumerState<TraditionalTalesScreen> createState() =>
      _TraditionalTalesScreenState();
}

class _TraditionalTalesScreenState
    extends ConsumerState<TraditionalTalesScreen> {
  final _scrollController = ScrollController();
  final List<AuthorStory> _extraStories = [];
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
    _scrollController
      ..removeListener(_onScroll)
      ..dispose();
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
    try {
      final page = await ref.read(traditionalTalesProvider(nextPage).future);
      if (!mounted) return;
      setState(() {
        _extraStories.addAll(page.results);
        _loadedPage = nextPage;
        _hasMore = page.hasNext;
        _loadingMore = false;
      });
    } catch (_) {
      if (!mounted) return;
      setState(() => _loadingMore = false);
    }
  }

  Future<void> _refresh() async {
    setState(() {
      _extraStories.clear();
      _loadedPage = 1;
      _loadingMore = false;
    });
    ref.invalidate(traditionalTalesProvider(1));
    await ref
        .read(traditionalTalesProvider(1).future)
        .then<void>((_) {})
        .catchError((_) {});
  }

  @override
  Widget build(BuildContext context) {
    final firstPageAsync = ref.watch(traditionalTalesProvider(1));
    final firstPage = firstPageAsync.asData?.value;
    if (firstPage != null && _loadedPage == 1) {
      _hasMore = firstPage.hasNext;
    }

    final stories = <AuthorStory>[...?firstPage?.results, ..._extraStories];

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
          'Traditional tales',
          style: TextStyle(
            fontFamily: AppTheme.displayFont,
            fontSize: 20,
            fontWeight: FontWeight.w700,
            color: AppTheme.foreground,
          ),
        ),
      ),
      body: RefreshIndicator(
        onRefresh: _refresh,
        child: ListView(
          controller: _scrollController,
          physics: const AlwaysScrollableScrollPhysics(),
          padding: const EdgeInsets.fromLTRB(16, 16, 16, 36),
          children: [
            Container(
              padding: const EdgeInsets.all(14),
              decoration: BoxDecoration(
                color: const Color(0xFFFFF7ED),
                borderRadius: BorderRadius.circular(14),
                border: Border.all(color: const Color(0xFFFED7AA)),
              ),
              child: const Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Icon(
                    Icons.auto_stories_outlined,
                    size: 20,
                    color: Color(0xFF9A3412),
                  ),
                  SizedBox(width: 10),
                  Expanded(
                    child: Text(
                      'Folk tales, fairy tales and legends passed down by many tellers, so no single author is credited.',
                      style: TextStyle(
                        fontSize: 13,
                        height: 1.45,
                        color: Color(0xFF9A3412),
                      ),
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 18),
            firstPageAsync.when(
              loading: () => Column(
                children: [
                  for (var i = 0; i < 4; i++) ...[
                    Container(
                      height: 96,
                      decoration: BoxDecoration(
                        color: const Color(0xFFF3F4F6),
                        borderRadius: BorderRadius.circular(14),
                      ),
                    ),
                    const SizedBox(height: 10),
                  ],
                ],
              ),
              error: (error, _) => Padding(
                padding: const EdgeInsets.symmetric(vertical: 32),
                child: Column(
                  children: [
                    Text(
                      error is ApiException
                          ? error.message
                          : 'Could not load traditional tales.',
                      textAlign: TextAlign.center,
                      style: const TextStyle(
                        fontSize: 14,
                        color: AuthorsPalette.muted,
                      ),
                    ),
                    const SizedBox(height: 14),
                    FilledButton.icon(
                      onPressed: () =>
                          ref.invalidate(traditionalTalesProvider(1)),
                      style: FilledButton.styleFrom(
                        backgroundColor: AuthorsPalette.buttonFill,
                        foregroundColor: Colors.white,
                        minimumSize: const Size(128, 44),
                        shape: const StadiumBorder(),
                      ),
                      icon: const Icon(Icons.refresh_rounded, size: 18),
                      label: const Text('Retry'),
                    ),
                  ],
                ),
              ),
              data: (_) => stories.isEmpty
                  ? const Padding(
                      padding: EdgeInsets.symmetric(vertical: 32),
                      child: Text(
                        'No traditional tales available right now.',
                        textAlign: TextAlign.center,
                        style: TextStyle(
                          fontSize: 14,
                          color: AuthorsPalette.muted,
                        ),
                      ),
                    )
                  : Column(
                      children: [
                        for (var i = 0; i < stories.length; i++) ...[
                          if (i > 0) const SizedBox(height: 10),
                          AuthorStoryRow(
                            item: stories[i],
                            onTap: () =>
                                context.push('/story/${stories[i].story.slug}'),
                          ),
                        ],
                        if (_loadingMore)
                          const Padding(
                            padding: EdgeInsets.symmetric(vertical: 20),
                            child: Center(
                              child: SizedBox(
                                width: 24,
                                height: 24,
                                child: CircularProgressIndicator(
                                  strokeWidth: 2.5,
                                ),
                              ),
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
}
