import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../core/api_exception.dart';
import '../../../core/app_theme.dart';
import '../data/authors_repository.dart';
import 'authors_providers.dart';
import 'widgets/author_avatar.dart';
import 'widgets/author_row.dart';

enum _AuthorFormatFilter {
  all('All'),
  read('Read'),
  listen('Listen'),
  watch('Watch');

  const _AuthorFormatFilter(this.label);
  final String label;
}

class AuthorProfileScreen extends ConsumerStatefulWidget {
  const AuthorProfileScreen({required this.slugOrId, super.key});

  final String slugOrId;

  @override
  ConsumerState<AuthorProfileScreen> createState() =>
      _AuthorProfileScreenState();
}

class _AuthorProfileScreenState extends ConsumerState<AuthorProfileScreen> {
  bool _bioExpanded = false;
  _AuthorFormatFilter _formatFilter = _AuthorFormatFilter.all;

  List<AuthorStory> _filteredStories(List<AuthorStory> stories) =>
      switch (_formatFilter) {
        _AuthorFormatFilter.all => stories,
        _AuthorFormatFilter.read =>
          stories.where((s) => s.hasReadableText).toList(),
        _AuthorFormatFilter.listen => stories.where((s) => s.hasAudio).toList(),
        _AuthorFormatFilter.watch => stories.where((s) => s.hasVideo).toList(),
      };

  @override
  Widget build(BuildContext context) {
    final detailAsync = ref.watch(authorDetailProvider(widget.slugOrId));
    final detail = detailAsync.asData?.value;
    final firstStory = detail != null && detail.stories.isNotEmpty
        ? detail.stories.first
        : null;

    return Scaffold(
      backgroundColor: Colors.white,
      bottomNavigationBar: firstStory == null
          ? null
          : SafeArea(
              top: false,
              child: Container(
                padding: const EdgeInsets.fromLTRB(16, 10, 16, 12),
                decoration: const BoxDecoration(
                  color: Colors.white,
                  border: Border(top: BorderSide(color: AppTheme.border)),
                ),
                child: FilledButton(
                  onPressed: () =>
                      context.push('/story/${firstStory.story.slug}'),
                  style: FilledButton.styleFrom(
                    backgroundColor: AuthorsPalette.buttonFill,
                    foregroundColor: Colors.white,
                    minimumSize: const Size.fromHeight(48),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(14),
                    ),
                  ),
                  child: Text(
                    'Start with ${firstStory.story.title}',
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(
                      fontSize: 14,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                ),
              ),
            ),
      body: detailAsync.when(
        loading: () => const _ProfileSkeleton(),
        error: (error, _) => _ProfileErrorView(
          error: error,
          onBack: () => Navigator.of(context).maybePop(),
          onRetry: () => ref.invalidate(authorDetailProvider(widget.slugOrId)),
        ),
        data: (loaded) => RefreshIndicator(
          onRefresh: () =>
              ref.refresh(authorDetailProvider(widget.slugOrId).future),
          child: _buildProfile(context, loaded),
        ),
      ),
    );
  }

  Widget _buildProfile(BuildContext context, AuthorDetail detail) {
    final author = detail.author;
    final subtitleParts = <String>[
      if (author.yearsLabel.isNotEmpty) author.yearsLabel,
      if (author.countryLabel.isNotEmpty) author.countryLabel,
    ];
    final eraLabel = author.era.isEmpty ? '' : eraDisplayLabel(author.era);
    final visibleStories = _filteredStories(detail.stories);

    return ListView(
      physics: const AlwaysScrollableScrollPhysics(),
      padding: const EdgeInsets.only(bottom: 36),
      children: [
        Container(
          decoration: const BoxDecoration(
            gradient: LinearGradient(
              begin: Alignment.topCenter,
              end: Alignment.bottomCenter,
              colors: [AuthorsPalette.headerBg, Colors.white],
            ),
          ),
          child: SafeArea(
            bottom: false,
            child: Padding(
              padding: const EdgeInsets.fromLTRB(8, 8, 16, 16),
              child: Column(
                children: [
                  Row(
                    children: [
                      Semantics(
                        button: true,
                        label: 'Back',
                        child: SizedBox(
                          width: 44,
                          height: 44,
                          child: IconButton(
                            tooltip: 'Back',
                            onPressed: () => Navigator.of(context).maybePop(),
                            icon: const Icon(
                              Icons.arrow_back_rounded,
                              color: AppTheme.foreground,
                            ),
                          ),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 4),
                  AuthorAvatar(
                    name: author.name,
                    imageUrl: author.image,
                    size: 96,
                    showPinkRing: true,
                  ),
                  const SizedBox(height: 14),
                  Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 16),
                    child: Text(
                      author.name,
                      textAlign: TextAlign.center,
                      style: const TextStyle(
                        fontFamily: AppTheme.displayFont,
                        fontSize: 26,
                        fontWeight: FontWeight.w700,
                        height: 1.15,
                        color: AppTheme.foreground,
                      ),
                    ),
                  ),
                  if (subtitleParts.isNotEmpty) ...[
                    const SizedBox(height: 6),
                    Text(
                      subtitleParts.join(' · '),
                      textAlign: TextAlign.center,
                      style: const TextStyle(
                        fontSize: 13,
                        color: AuthorsPalette.muted,
                      ),
                    ),
                  ],
                  if (eraLabel.isNotEmpty || author.knownFor.isNotEmpty) ...[
                    const SizedBox(height: 12),
                    Padding(
                      padding: const EdgeInsets.symmetric(horizontal: 16),
                      child: Wrap(
                        alignment: WrapAlignment.center,
                        spacing: 8,
                        runSpacing: 6,
                        children: [
                          if (eraLabel.isNotEmpty) _MetaChip(label: eraLabel),
                          if (author.knownFor.isNotEmpty)
                            _MetaChip(label: author.knownFor),
                        ],
                      ),
                    ),
                  ],
                ],
              ),
            ),
          ),
        ),
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 16),
          child: Container(
            padding: const EdgeInsets.symmetric(vertical: 14, horizontal: 12),
            decoration: BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.circular(16),
              border: Border.all(color: AppTheme.border),
            ),
            child: Row(
              children: [
                Expanded(
                  child: _StatColumn(
                    value: '${detail.stories.length}',
                    label: 'Stories',
                  ),
                ),
                Container(width: 1, height: 32, color: AppTheme.border),
                Expanded(
                  child: _StatColumn(
                    value: '${detail.audiobooksCount}',
                    label: 'Audiobooks',
                  ),
                ),
                Container(width: 1, height: 32, color: AppTheme.border),
                Expanded(
                  child: _StatColumn(
                    value: '${detail.videosCount}',
                    label: 'Videos',
                  ),
                ),
              ],
            ),
          ),
        ),
        if (author.bio.isNotEmpty) ...[
          const SizedBox(height: 22),
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text(
                  'About',
                  style: TextStyle(
                    fontFamily: AppTheme.displayFont,
                    fontSize: 17,
                    fontWeight: FontWeight.w700,
                    color: AppTheme.foreground,
                  ),
                ),
                const SizedBox(height: 8),
                Text(
                  author.bio,
                  maxLines: _bioExpanded ? null : 4,
                  overflow: _bioExpanded
                      ? TextOverflow.visible
                      : TextOverflow.ellipsis,
                  style: const TextStyle(
                    fontSize: 14,
                    height: 1.5,
                    color: AppTheme.foreground,
                  ),
                ),
                if (author.bio.length > 160)
                  TextButton(
                    onPressed: () =>
                        setState(() => _bioExpanded = !_bioExpanded),
                    style: TextButton.styleFrom(
                      foregroundColor: AuthorsPalette.buttonFill,
                      padding: EdgeInsets.zero,
                      minimumSize: const Size(44, 44),
                    ),
                    child: Text(
                      _bioExpanded ? 'Show less' : 'Read more',
                      style: const TextStyle(fontWeight: FontWeight.w700),
                    ),
                  ),
              ],
            ),
          ),
        ],
        const SizedBox(height: 22),
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 16),
          child: Row(
            children: [
              const Text(
                'Stories',
                style: TextStyle(
                  fontFamily: AppTheme.displayFont,
                  fontSize: 17,
                  fontWeight: FontWeight.w700,
                  color: AppTheme.foreground,
                ),
              ),
              const SizedBox(width: 8),
              Text(
                '${visibleStories.length}',
                style: const TextStyle(
                  fontSize: 13,
                  fontWeight: FontWeight.w600,
                  color: AuthorsPalette.muted,
                ),
              ),
            ],
          ),
        ),
        if (detail.stories.isNotEmpty) ...[
          const SizedBox(height: 10),
          SingleChildScrollView(
            scrollDirection: Axis.horizontal,
            padding: const EdgeInsets.symmetric(horizontal: 16),
            child: Row(
              children: [
                for (var i = 0; i < _AuthorFormatFilter.values.length; i++) ...[
                  if (i > 0) const SizedBox(width: 8),
                  _FormatChip(
                    label: _AuthorFormatFilter.values[i].label,
                    selected: _formatFilter == _AuthorFormatFilter.values[i],
                    onTap: () => setState(
                      () => _formatFilter = _AuthorFormatFilter.values[i],
                    ),
                  ),
                ],
              ],
            ),
          ),
        ],
        const SizedBox(height: 12),
        if (visibleStories.isEmpty)
          const Padding(
            padding: EdgeInsets.symmetric(horizontal: 16, vertical: 24),
            child: Text(
              'No stories available in this format.',
              textAlign: TextAlign.center,
              style: TextStyle(fontSize: 14, color: AuthorsPalette.muted),
            ),
          )
        else
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 16),
            child: Column(
              children: [
                for (var i = 0; i < visibleStories.length; i++) ...[
                  if (i > 0) const SizedBox(height: 10),
                  AuthorStoryRow(
                    item: visibleStories[i],
                    onTap: () =>
                        context.push('/story/${visibleStories[i].story.slug}'),
                  ),
                ],
              ],
            ),
          ),
      ],
    );
  }
}

class _MetaChip extends StatelessWidget {
  const _MetaChip({required this.label});

  final String label;

  @override
  Widget build(BuildContext context) => Container(
    padding: const EdgeInsets.symmetric(horizontal: 11, vertical: 6),
    decoration: BoxDecoration(
      color: AuthorsPalette.highlightBg,
      borderRadius: BorderRadius.circular(999),
    ),
    child: Text(
      label,
      style: const TextStyle(
        fontSize: 12,
        fontWeight: FontWeight.w600,
        color: AuthorsPalette.highlightText,
      ),
    ),
  );
}

class _StatColumn extends StatelessWidget {
  const _StatColumn({required this.value, required this.label});

  final String value;
  final String label;

  @override
  Widget build(BuildContext context) => Column(
    children: [
      Text(
        value,
        style: const TextStyle(
          fontFamily: AppTheme.displayFont,
          fontSize: 20,
          fontWeight: FontWeight.w700,
          color: AppTheme.foreground,
        ),
      ),
      const SizedBox(height: 2),
      Text(
        label,
        style: const TextStyle(fontSize: 12, color: AuthorsPalette.muted),
      ),
    ],
  );
}

class _FormatChip extends StatelessWidget {
  const _FormatChip({
    required this.label,
    required this.selected,
    required this.onTap,
  });

  final String label;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) => InkWell(
    onTap: onTap,
    borderRadius: BorderRadius.circular(999),
    child: ConstrainedBox(
      constraints: const BoxConstraints(minHeight: 44),
      child: Center(
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
          decoration: BoxDecoration(
            color: selected ? AuthorsPalette.buttonFill : Colors.white,
            borderRadius: BorderRadius.circular(999),
            border: Border.all(
              color: selected ? AuthorsPalette.buttonFill : AppTheme.border,
            ),
          ),
          child: Text(
            label,
            style: TextStyle(
              fontSize: 13,
              fontWeight: FontWeight.w600,
              color: selected ? Colors.white : AppTheme.foreground,
            ),
          ),
        ),
      ),
    ),
  );
}

class _ProfileErrorView extends StatelessWidget {
  const _ProfileErrorView({
    required this.error,
    required this.onBack,
    required this.onRetry,
  });

  final Object error;
  final VoidCallback onBack;
  final VoidCallback onRetry;

  @override
  Widget build(BuildContext context) {
    final isNotFound =
        error is ApiException && (error as ApiException).statusCode == 404;

    return SafeArea(
      child: Padding(
        padding: const EdgeInsets.all(24),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Container(
              width: 60,
              height: 60,
              decoration: const BoxDecoration(
                color: AuthorsPalette.headerBg,
                shape: BoxShape.circle,
              ),
              child: Icon(
                isNotFound ? Icons.person_off_outlined : Icons.wifi_off_rounded,
                color: AuthorsPalette.buttonFill,
                size: 28,
              ),
            ),
            const SizedBox(height: 16),
            Text(
              isNotFound
                  ? 'This author is not available'
                  : 'Could not load author',
              textAlign: TextAlign.center,
              style: const TextStyle(
                fontFamily: AppTheme.displayFont,
                fontSize: 19,
                fontWeight: FontWeight.w700,
                color: AppTheme.foreground,
              ),
            ),
            const SizedBox(height: 8),
            Text(
              isNotFound
                  ? 'They may have been removed or have no published stories.'
                  : (error is ApiException
                        ? (error as ApiException).message
                        : 'Please try again.'),
              textAlign: TextAlign.center,
              style: const TextStyle(fontSize: 14, color: AuthorsPalette.muted),
            ),
            const SizedBox(height: 22),
            if (isNotFound)
              FilledButton(
                onPressed: onBack,
                style: FilledButton.styleFrom(
                  backgroundColor: AuthorsPalette.buttonFill,
                  foregroundColor: Colors.white,
                  minimumSize: const Size(140, 44),
                  shape: const StadiumBorder(),
                ),
                child: const Text('Go back'),
              )
            else
              FilledButton.icon(
                onPressed: onRetry,
                style: FilledButton.styleFrom(
                  backgroundColor: AuthorsPalette.buttonFill,
                  foregroundColor: Colors.white,
                  minimumSize: const Size(140, 44),
                  shape: const StadiumBorder(),
                ),
                icon: const Icon(Icons.refresh_rounded, size: 18),
                label: const Text('Retry'),
              ),
          ],
        ),
      ),
    );
  }
}

class _ProfileSkeleton extends StatelessWidget {
  const _ProfileSkeleton();

  @override
  Widget build(BuildContext context) => SafeArea(
    child: ListView(
      padding: const EdgeInsets.fromLTRB(16, 48, 16, 36),
      children: [
        Center(
          child: Container(
            width: 96,
            height: 96,
            decoration: const BoxDecoration(
              color: Color(0xFFECEEF1),
              shape: BoxShape.circle,
            ),
          ),
        ),
        const SizedBox(height: 16),
        Center(
          child: Container(
            width: 180,
            height: 24,
            decoration: BoxDecoration(
              color: const Color(0xFFECEEF1),
              borderRadius: BorderRadius.circular(8),
            ),
          ),
        ),
        const SizedBox(height: 20),
        Container(
          height: 70,
          decoration: BoxDecoration(
            color: const Color(0xFFF3F4F6),
            borderRadius: BorderRadius.circular(16),
          ),
        ),
        const SizedBox(height: 20),
        for (var i = 0; i < 3; i++) ...[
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
  );
}
