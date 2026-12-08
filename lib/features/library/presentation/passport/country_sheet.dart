import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../../core/api_exception.dart';
import '../../../../core/app_theme.dart';
import '../../../../shared/widgets/story_cover.dart';
import '../../../home/data/home_repository.dart';
import '../../data/gamification_repository.dart';
import 'passport_logic.dart';
import 'passport_providers.dart';
import 'stamp_badge.dart';

Future<void> showCountrySheet(
  BuildContext context, {
  required PassportCountry country,
}) => showModalBottomSheet<void>(
  context: context,
  isScrollControlled: true,
  backgroundColor: Colors.white,
  shape: const RoundedRectangleBorder(
    borderRadius: BorderRadius.vertical(top: Radius.circular(26)),
  ),
  builder: (context) => CountrySheet(country: country),
);

class CountrySheet extends ConsumerWidget {
  const CountrySheet({required this.country, super.key});

  final PassportCountry country;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final detailAsync = ref.watch(passportCountryProvider(country.code));
    final state = stampStateFor(country);
    final code = countryBadgeCode(country);
    final progress = country.storiesAvailable > 0
        ? (country.storiesCompleted / country.storiesAvailable).clamp(0.0, 1.0)
        : 0.0;
    final barColor = switch (state) {
      StampState.notStarted => AppTheme.muted,
      StampState.stamped => PassportPalette.buttonFill,
      StampState.completed => PassportPalette.gold,
    };

    return DraggableScrollableSheet(
      initialChildSize: 0.75,
      minChildSize: 0.45,
      maxChildSize: 0.92,
      expand: false,
      builder: (context, scrollController) => SafeArea(
        top: false,
        child: Column(
          children: [
            const SizedBox(height: 10),
            Container(
              width: 40,
              height: 4,
              decoration: BoxDecoration(
                color: AppTheme.border,
                borderRadius: BorderRadius.circular(99),
              ),
            ),
            Expanded(
              child: ListView(
                controller: scrollController,
                padding: const EdgeInsets.fromLTRB(20, 16, 20, 28),
                children: [
                  Row(
                    children: [
                      StampBadge(state: state, code: code, size: 56),
                      const SizedBox(width: 14),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              country.name,
                              style: const TextStyle(
                                fontFamily: AppTheme.displayFont,
                                fontSize: 22,
                                fontWeight: FontWeight.w700,
                                color: AppTheme.foreground,
                              ),
                            ),
                            const SizedBox(height: 3),
                            Text(
                              '${country.storiesCompleted} of ${country.storiesAvailable} stories completed',
                              style: const TextStyle(
                                fontSize: 13,
                                color: PassportPalette.muted,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 14),
                  ClipRRect(
                    borderRadius: BorderRadius.circular(99),
                    child: LinearProgressIndicator(
                      value: progress,
                      minHeight: 6,
                      backgroundColor: AppTheme.muted,
                      valueColor: AlwaysStoppedAnimation<Color>(barColor),
                    ),
                  ),
                  const SizedBox(height: 18),
                  detailAsync.when(
                    loading: () => const _CountrySheetSkeleton(),
                    error: (error, _) => _CountrySheetError(
                      error: error,
                      onRetry: () =>
                          ref.invalidate(passportCountryProvider(country.code)),
                    ),
                    data: (detail) =>
                        _CountrySheetBody(country: country, detail: detail),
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

class _CountrySheetBody extends StatelessWidget {
  const _CountrySheetBody({required this.country, required this.detail});

  final PassportCountry country;
  final PassportCountryDetail detail;

  void _openStory(BuildContext context, StorySummary story) {
    if (story.slug.isEmpty) return;
    Navigator.of(context).pop();
    context.push('/story/${story.slug}');
  }

  @override
  Widget build(BuildContext context) {
    final nextStory = detail.continueExploring.isNotEmpty
        ? detail.continueExploring.first
        : null;
    final hasAnyStory =
        detail.completed.isNotEmpty || detail.continueExploring.isNotEmpty;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        SizedBox(
          width: double.infinity,
          child: FilledButton(
            onPressed: nextStory != null
                ? () => _openStory(context, nextStory)
                : () {
                    Navigator.of(context).pop();
                    context.go('/library');
                  },
            style: FilledButton.styleFrom(
              backgroundColor: PassportPalette.buttonFill,
              foregroundColor: Colors.white,
              minimumSize: const Size.fromHeight(48),
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(14),
              ),
            ),
            child: Text(
              nextStory != null
                  ? 'Read next: ${nextStory.title}'
                  : 'Browse ${country.name} stories',
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: const TextStyle(fontSize: 14, fontWeight: FontWeight.w700),
            ),
          ),
        ),
        if (hasAnyStory) ...[
          const SizedBox(height: 22),
          const Text(
            'Your stories',
            style: TextStyle(
              fontFamily: AppTheme.displayFont,
              fontSize: 16,
              fontWeight: FontWeight.w700,
              color: AppTheme.foreground,
            ),
          ),
          const SizedBox(height: 10),
          for (final story in detail.completed) ...[
            _CountryStoryRow(
              story: story,
              finished: true,
              onTap: () => _openStory(context, story),
            ),
            const SizedBox(height: 8),
          ],
          for (final story in detail.continueExploring) ...[
            _CountryStoryRow(
              story: story,
              finished: false,
              onTap: () => _openStory(context, story),
            ),
            const SizedBox(height: 8),
          ],
        ],
      ],
    );
  }
}

class _CountryStoryRow extends StatelessWidget {
  const _CountryStoryRow({
    required this.story,
    required this.finished,
    required this.onTap,
  });

  final StorySummary story;
  final bool finished;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) => Material(
    color: Colors.white,
    borderRadius: BorderRadius.circular(14),
    clipBehavior: Clip.antiAlias,
    child: InkWell(
      onTap: story.slug.isEmpty ? null : onTap,
      child: Container(
        constraints: const BoxConstraints(minHeight: 72),
        padding: const EdgeInsets.all(10),
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(14),
          border: Border.all(color: PassportPalette.cardBorder),
        ),
        child: Row(
          children: [
            StoryCover(
              title: story.title,
              imageUrl: story.coverImage,
              width: 44,
              height: 60,
              borderRadius: 7,
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    story.title,
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(
                      fontSize: 14,
                      fontWeight: FontWeight.w600,
                      height: 1.2,
                      color: AppTheme.foreground,
                    ),
                  ),
                  if (story.author != null && story.author!.isNotEmpty) ...[
                    const SizedBox(height: 3),
                    Text(
                      story.author!,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(
                        fontSize: 12,
                        color: PassportPalette.muted,
                      ),
                    ),
                  ],
                ],
              ),
            ),
            const SizedBox(width: 10),
            if (finished)
              Container(
                width: 28,
                height: 28,
                decoration: const BoxDecoration(
                  color: PassportPalette.completedGreen,
                  shape: BoxShape.circle,
                ),
                child: const Icon(
                  Icons.check_rounded,
                  color: Colors.white,
                  size: 16,
                ),
              )
            else
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 4),
                decoration: BoxDecoration(
                  color: AppTheme.muted,
                  borderRadius: BorderRadius.circular(999),
                ),
                child: const Text(
                  'Not started',
                  style: TextStyle(
                    fontSize: 11,
                    fontWeight: FontWeight.w600,
                    color: PassportPalette.muted,
                  ),
                ),
              ),
          ],
        ),
      ),
    ),
  );
}

class _CountrySheetSkeleton extends StatelessWidget {
  const _CountrySheetSkeleton();

  @override
  Widget build(BuildContext context) => Column(
    crossAxisAlignment: CrossAxisAlignment.start,
    children: [
      Container(
        height: 48,
        decoration: BoxDecoration(
          color: const Color(0xFFECEEF1),
          borderRadius: BorderRadius.circular(14),
        ),
      ),
      const SizedBox(height: 22),
      Container(
        width: 110,
        height: 16,
        decoration: BoxDecoration(
          color: const Color(0xFFECEEF1),
          borderRadius: BorderRadius.circular(6),
        ),
      ),
      const SizedBox(height: 12),
      for (var i = 0; i < 3; i++) ...[
        Container(
          height: 76,
          decoration: BoxDecoration(
            color: const Color(0xFFF4F5F7),
            borderRadius: BorderRadius.circular(14),
          ),
        ),
        const SizedBox(height: 8),
      ],
    ],
  );
}

class _CountrySheetError extends StatelessWidget {
  const _CountrySheetError({required this.error, required this.onRetry});

  final Object error;
  final VoidCallback onRetry;

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.symmetric(vertical: 20),
    child: Column(
      children: [
        Text(
          error is ApiException
              ? (error as ApiException).message
              : 'Could not load stories for this country.',
          textAlign: TextAlign.center,
          style: const TextStyle(fontSize: 14, color: PassportPalette.muted),
        ),
        const SizedBox(height: 14),
        FilledButton.icon(
          onPressed: onRetry,
          style: FilledButton.styleFrom(
            backgroundColor: PassportPalette.buttonFill,
            foregroundColor: Colors.white,
            minimumSize: const Size(120, 44),
            shape: const StadiumBorder(),
          ),
          icon: const Icon(Icons.refresh_rounded, size: 18),
          label: const Text('Retry'),
        ),
      ],
    ),
  );
}
