import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../core/app_theme.dart';
import '../../../core/modal_sheet_page.dart';
import '../../../core/providers.dart';
import '../../../shared/widgets/cached_app_image.dart';
import '../../../shared/widgets/hero_glow.dart';
import '../../analytics/application/analytics_service.dart';
import '../../analytics/data/analytics_repository.dart';
import '../../auth/application/auth_controller.dart';
import '../../engagement/presentation/favorite_button.dart';
import '../../engagement/presentation/reactions_row.dart';
import '../../player/data/audio_progress_repository.dart';
import '../../reader/data/reading_progress_repository.dart';
import '../../reader/presentation/chapter_reader_screen.dart';
import '../data/story_detail_repository.dart';
import '../domain/story_detail_mode.dart';
import 'widgets/story_mode_panel.dart';
import '../../../core/api_error_view.dart';

final storyDetailRepositoryProvider = Provider<StoryDetailRepository>(
  (ref) => StoryDetailRepository(ref.watch(apiClientProvider)),
);
final storyDetailProvider = FutureProvider.family<StoryDetail, String>(
  (ref, slug) => ref.watch(storyDetailRepositoryProvider).fetch(slug),
);

class StoryDetailScreen extends ConsumerStatefulWidget {
  const StoryDetailScreen({super.key, required this.slug, this.initialMode});
  final String slug;
  final StoryDetailMode? initialMode;

  @override
  ConsumerState<StoryDetailScreen> createState() => _StoryDetailScreenState();
}

class _StoryDetailScreenState extends ConsumerState<StoryDetailScreen> {
  final _modePanelKey = GlobalKey();
  StoryDetailMode? _currentMode;
  ReadingProgress? _readingProgress;
  AudioProgress? _audioProgress;
  String? _progressLoadedForSlug;

  String get slug => widget.slug;

  @override
  void initState() {
    super.initState();
    unawaited(_loadProgress());
  }

  @override
  void didUpdateWidget(covariant StoryDetailScreen oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.slug != widget.slug ||
        oldWidget.initialMode != widget.initialMode) {
      _currentMode = null;
      if (oldWidget.slug != widget.slug) {
        _readingProgress = null;
        _audioProgress = null;
        _progressLoadedForSlug = null;
        unawaited(_loadProgress());
      }
    }
  }

  Future<void> _loadProgress() async {
    if (_progressLoadedForSlug == slug) return;
    _progressLoadedForSlug = slug;
    final signedIn = ref.read(authControllerProvider).value != null;
    if (!signedIn) return;
    final targetSlug = slug;

    ReadingProgress? reading;
    AudioProgress? audio;
    await Future.wait([
      ref
          .read(readingProgressRepositoryProvider)
          .fetch(targetSlug)
          .then((value) => reading = value)
          .catchError((_) => null),
      ref
          .read(audioProgressRepositoryProvider)
          .fetch(targetSlug)
          .then((value) => audio = value)
          .catchError((_) => null),
    ]);
    if (!mounted || slug != targetSlug) return;
    setState(() {
      _readingProgress = reading;
      _audioProgress = audio;
    });
  }

  void _switchMode(StoryDetailMode mode) {
    setState(() => _currentMode = mode);
    WidgetsBinding.instance.addPostFrameCallback((_) {
      final ctx = _modePanelKey.currentContext;
      if (ctx != null && ctx.mounted) {
        Scrollable.ensureVisible(
          ctx,
          duration: const Duration(milliseconds: 260),
          curve: Curves.easeOutCubic,
          alignment: 0.08,
        );
      }
    });
  }

  @override
  Widget build(BuildContext context) {
    ref.listen(storyDetailProvider(slug), (previous, next) {
      next.whenData(
        (story) => ref
            .read(analyticsServiceProvider)
            .track(AnalyticsEventType.visit, storySlug: story.slug),
      );
    });
    return Scaffold(
      primary: false,
      backgroundColor: Colors.transparent,
      body: ref
          .watch(storyDetailProvider(slug))
          .when(
            loading: () => const _WithSheetHandle(
              child: Column(children: [_CoverHero(loading: true)]),
            ),
            error: (error, _) => _WithSheetHandle(
              child: Column(
                children: [
                  const _CoverHero(),
                  Expanded(child: ApiErrorView(error: error)),
                ],
              ),
            ),
            data: (story) => _WithSheetHandle(
              child: RefreshIndicator(
                onRefresh: () => ref.refresh(storyDetailProvider(slug).future),
                child: ListView(
                  padding: const EdgeInsets.only(bottom: 40),
                  children: [
                    _CoverHero(story: story),
                    Padding(
                      padding: const EdgeInsets.fromLTRB(16, 24, 16, 0),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Wrap(
                            spacing: 8,
                            children: [
                              if (story.storyType.isNotEmpty)
                                Chip(label: Text(story.storyType)),
                              if (story.language.isNotEmpty)
                                Chip(label: Text(story.language.toUpperCase())),
                            ],
                          ),
                          Text(
                            story.title,
                            style: Theme.of(context).textTheme.headlineMedium,
                          ),
                          if (story.author != null)
                            Padding(
                              padding: const EdgeInsets.only(top: 6),
                              child: story.authorDetails?.routeKey != null
                                  ? InkWell(
                                      borderRadius: BorderRadius.circular(6),
                                      onTap: () => context.push(
                                        '/authors/${story.authorDetails!.routeKey}',
                                      ),
                                      child: Padding(
                                        padding: const EdgeInsets.symmetric(
                                          vertical: 2,
                                        ),
                                        child: Text(
                                          'by ${story.author}',
                                          style: Theme.of(context)
                                              .textTheme
                                              .titleMedium
                                              ?.copyWith(
                                                color: AppTheme.primary,
                                                decoration:
                                                    TextDecoration.underline,
                                              ),
                                        ),
                                      ),
                                    )
                                  : Text(
                                      'by ${story.author}',
                                      style: Theme.of(
                                        context,
                                      ).textTheme.titleMedium,
                                    ),
                            ),
                          const SizedBox(height: 12),
                          Wrap(
                            spacing: 18,
                            children: [
                              Text('★ ${story.rating.toStringAsFixed(1)}'),
                              Text('${story.views} views'),
                              if (story.publishedLabel != null)
                                Text(story.publishedLabel!),
                            ],
                          ),
                          const SizedBox(height: 8),
                          Row(
                            children: [
                              FavoriteButton(
                                storySlug: story.slug,
                                initialIsFavorite: story.isFavorite,
                                initialFavoritesCount: story.favoritesCount,
                              ),
                              const SizedBox(width: 8),
                              TextButton.icon(
                                onPressed: () => context.push(
                                  '/story/${story.slug}/reviews',
                                ),
                                icon: const Icon(Icons.rate_review_outlined),
                                label: Text('${story.reviewsCount}'),
                              ),
                            ],
                          ),
                          const SizedBox(height: 8),
                          ReactionsRow(storySlug: story.slug),
                          const SizedBox(height: 20),
                          Builder(
                            builder: (context) {
                              final activeMode = resolveStoryMode(
                                story,
                                _currentMode ?? widget.initialMode,
                              );
                              return Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  KeyedSubtree(
                                    key: _modePanelKey,
                                    child: AnimatedSwitcher(
                                      duration: const Duration(
                                        milliseconds: 180,
                                      ),
                                      child: KeyedSubtree(
                                        key: ValueKey(activeMode),
                                        child: StoryModeSection(
                                          story: story,
                                          mode: activeMode,
                                          readingProgress: _readingProgress,
                                          audioProgress: _audioProgress,
                                        ),
                                      ),
                                    ),
                                  ),
                                  AlsoAvailableSection(
                                    story: story,
                                    currentMode: activeMode,
                                    onSelectMode: _switchMode,
                                  ),
                                ],
                              );
                            },
                          ),
                          if (story.about.isNotEmpty) ...[
                            const SizedBox(height: 24),
                            Text(
                              'Description',
                              style: Theme.of(context).textTheme.titleLarge,
                            ),
                            const SizedBox(height: 8),
                            Text(
                              story.about,
                              textAlign: TextAlign.justify,
                              style: const TextStyle(height: 1.5),
                            ),
                          ],
                          if (story.authorDetails != null)
                            _AuthorSection(author: story.authorDetails!),
                          if (story.tags.isNotEmpty)
                            _LabelSection(title: 'Tags', values: story.tags),
                          if (story.themes.isNotEmpty)
                            _LabelSection(
                              title: 'Themes',
                              values: story.themes,
                            ),
                        ],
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

/// Overlays a drag handle on the sheet's top edge, over the cover hero. The
/// strip sits outside the scroll view, so dragging it dismisses the sheet.
class _WithSheetHandle extends StatelessWidget {
  const _WithSheetHandle({required this.child});

  final Widget child;

  @override
  Widget build(BuildContext context) => Stack(
    children: [
      Positioned.fill(child: child),
      Positioned(
        top: 0,
        left: 0,
        right: 0,
        height: 28,
        child: Center(
          child: Container(
            width: 32,
            height: 4,
            decoration: BoxDecoration(
              color: Colors.white54,
              borderRadius: BorderRadius.circular(2),
            ),
          ),
        ),
      ),
    ],
  );
}

/// The cover on the dark hero backdrop. Without a [story] it keeps the same
/// backdrop and size, with an empty cover slot (and a spinner while
/// [loading]), so the sheet's top looks the same in every state. Dragging
/// down on it closes the sheet.
class _CoverHero extends StatelessWidget {
  const _CoverHero({this.story, this.loading = false});

  final StoryDetail? story;
  final bool loading;

  @override
  Widget build(BuildContext context) => SheetDismissDragArea(
    child: Container(
      width: double.infinity,
      clipBehavior: Clip.hardEdge,
      decoration: const BoxDecoration(
        gradient: LinearGradient(
          colors: [
            AppTheme.heroDark,
            AppTheme.heroGradientEnd,
            Color(0xFF35202D),
          ],
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
        ),
      ),
      child: Stack(
        alignment: Alignment.center,
        children: [
          const Positioned(
            right: -90,
            top: -105,
            child: HeroGlow(size: 280, opacity: 0.14),
          ),
          const Positioned(
            left: -115,
            bottom: -155,
            child: HeroGlow(size: 310, opacity: 0.08),
          ),
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 36, 16, 32),
            child: ConstrainedBox(
              constraints: const BoxConstraints(
                maxWidth: _coverMaxWidth,
                maxHeight: 360,
              ),
              child: DecoratedBox(
                decoration: BoxDecoration(
                  borderRadius: BorderRadius.circular(6),
                  boxShadow: const [
                    BoxShadow(
                      color: Color(0x66000000),
                      blurRadius: 24,
                      offset: Offset(0, 12),
                    ),
                  ],
                ),
                // Eases the jump from the 3:4 loading slot to the cover's
                // own aspect ratio once the image arrives.
                child: AnimatedSize(
                  duration: const Duration(milliseconds: 250),
                  curve: Curves.easeOutCubic,
                  child: ClipRRect(
                    borderRadius: BorderRadius.circular(6),
                    child: story == null
                        ? _CoverSlot(
                            child: ColoredBox(
                              color: const Color(0x14FFFFFF),
                              child: loading
                                  ? const Center(
                                      child: CircularProgressIndicator(
                                        color: Colors.white70,
                                      ),
                                    )
                                  : null,
                            ),
                          )
                        : _Cover(story: story!),
                  ),
                ),
              ),
            ),
          ),
        ],
      ),
    ),
  );
}

class _AuthorSection extends StatelessWidget {
  const _AuthorSection({required this.author});

  final StoryAuthor author;

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.only(top: 28),
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const Divider(),
        const SizedBox(height: 16),
        Text('About the Author', style: Theme.of(context).textTheme.titleLarge),
        const SizedBox(height: 12),
        InkWell(
          borderRadius: BorderRadius.circular(10),
          onTap: author.routeKey == null
              ? null
              : () => context.push('/authors/${author.routeKey}'),
          child: Padding(
            padding: const EdgeInsets.symmetric(vertical: 4),
            child: Row(
              children: [
                _AuthorAvatar(author: author),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        author.name,
                        style: Theme.of(context).textTheme.titleMedium,
                      ),
                      Text(
                        '${author.storiesCount} ${author.storiesCount == 1 ? 'story' : 'stories'}',
                        style: Theme.of(context).textTheme.bodySmall,
                      ),
                    ],
                  ),
                ),
                if (author.routeKey != null)
                  const Icon(Icons.chevron_right_rounded),
              ],
            ),
          ),
        ),
        const SizedBox(height: 12),
        Text(
          author.bio.isEmpty ? 'No author bio available.' : author.bio,
          textAlign: TextAlign.justify,
          style: Theme.of(context).textTheme.bodyMedium?.copyWith(height: 1.5),
        ),
      ],
    ),
  );
}

class _AuthorAvatar extends StatelessWidget {
  const _AuthorAvatar({required this.author});

  final StoryAuthor author;

  @override
  Widget build(BuildContext context) {
    final fallback = ColoredBox(
      color: AppTheme.primary.withValues(alpha: 0.14),
      child: Center(
        child: Text(
          author.name.trim().isEmpty
              ? '?'
              : author.name.trim()[0].toUpperCase(),
          style: const TextStyle(
            color: AppTheme.primary,
            fontSize: 20,
            fontWeight: FontWeight.w700,
          ),
        ),
      ),
    );
    final image = author.image;
    return SizedBox.square(
      dimension: 48,
      child: ClipOval(
        child: image == null || image.trim().isEmpty
            ? fallback
            : CachedAppImage(
                imageUrl: image,
                fit: BoxFit.cover,
                decodeWidth: 144,
                diskCacheWidth: 288,
                placeholder: (_) => fallback,
                error: (_) => fallback,
              ),
      ),
    );
  }
}

class _Cover extends StatelessWidget {
  const _Cover({required this.story});
  final StoryDetail story;
  @override
  Widget build(BuildContext context) {
    final fallback = Container(
      padding: const EdgeInsets.all(20),
      decoration: const BoxDecoration(
        gradient: LinearGradient(
          colors: [
            AppTheme.heroDark,
            AppTheme.heroGradientEnd,
            Color(0xFF4A2030),
          ],
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text(
            'WORLDSTORIES',
            style: TextStyle(
              color: AppTheme.primary,
              fontWeight: FontWeight.w800,
              letterSpacing: 1,
            ),
          ),
          const Spacer(),
          Text(
            story.title,
            style: const TextStyle(
              color: Colors.white,
              fontSize: 24,
              fontWeight: FontWeight.w700,
            ),
          ),
          if (story.author != null) ...[
            const SizedBox(height: 10),
            Text(story.author!, style: const TextStyle(color: Colors.white70)),
          ],
        ],
      ),
    );
    if (story.coverImage == null || story.coverImage!.isEmpty) {
      return _CoverSlot(child: fallback);
    }
    // No fixed size: the image lays out at its own aspect ratio, scaled down
    // to fit the hero's max width and height.
    return CachedAppImage(
      imageUrl: story.coverImage!,
      fit: BoxFit.contain,
      decodeWidth: 900,
      diskCacheWidth: 900,
      placeholder: (_) => const _CoverSlot(child: BookPageOpeningLoader()),
      error: (_) => _CoverSlot(child: fallback),
    );
  }
}

const _coverMaxWidth = 230.0;

/// A 3:4 cover-sized box for content with no aspect ratio of its own: the
/// loading placeholder and the generated fallback cover.
class _CoverSlot extends StatelessWidget {
  const _CoverSlot({required this.child});

  final Widget child;

  @override
  Widget build(BuildContext context) => SizedBox(
    width: _coverMaxWidth,
    child: AspectRatio(aspectRatio: 3 / 4, child: child),
  );
}

class _LabelSection extends StatelessWidget {
  const _LabelSection({required this.title, required this.values});
  final String title;
  final List<String> values;
  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.only(top: 12),
    child: ExpansionTile(
      initiallyExpanded: false,
      tilePadding: EdgeInsets.zero,
      childrenPadding: const EdgeInsets.only(bottom: 8),
      shape: const Border(),
      collapsedShape: const Border(),
      title: Text(title, style: Theme.of(context).textTheme.titleMedium),
      children: [
        Align(
          alignment: Alignment.centerLeft,
          child: Wrap(
            spacing: 6,
            runSpacing: 6,
            children: values.map((value) => Chip(label: Text(value))).toList(),
          ),
        ),
      ],
    ),
  );
}
