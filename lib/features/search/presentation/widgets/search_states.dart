import 'package:flutter/material.dart';

import '../../../../core/api_exception.dart';
import '../../../../core/app_theme.dart';
import 'search_logic.dart';

class SearchResultsSkeleton extends StatelessWidget {
  const SearchResultsSkeleton({super.key});

  @override
  Widget build(BuildContext context) => ListView.separated(
    padding: const EdgeInsets.fromLTRB(16, 14, 16, 28),
    itemCount: 5,
    separatorBuilder: (_, _) => const SizedBox(height: 10),
    itemBuilder: (context, index) => Container(
      padding: const EdgeInsets.all(10),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: AppTheme.border),
      ),
      child: const Row(
        children: [
          _SkeletonBox(width: 56, height: 78, radius: 8),
          SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                _SkeletonBox(width: double.infinity, height: 15),
                SizedBox(height: 8),
                _SkeletonBox(width: 110, height: 12),
                SizedBox(height: 10),
                _SkeletonBox(width: 64, height: 12),
              ],
            ),
          ),
        ],
      ),
    ),
  );
}

class SearchErrorView extends StatelessWidget {
  const SearchErrorView({
    required this.error,
    required this.onRetry,
    super.key,
  });

  final Object error;
  final VoidCallback onRetry;

  @override
  Widget build(BuildContext context) {
    final message = error is ApiException
        ? (error as ApiException).message
        : 'We could not complete your search right now. Please try again.';

    return ListView(
      padding: const EdgeInsets.fromLTRB(24, 60, 24, 32),
      children: [
        Center(
          child: Container(
            width: 56,
            height: 56,
            decoration: const BoxDecoration(
              color: SearchPalette.headerBg,
              shape: BoxShape.circle,
            ),
            child: const Icon(
              Icons.wifi_off_rounded,
              color: SearchPalette.buttonFill,
              size: 26,
            ),
          ),
        ),
        const SizedBox(height: 16),
        const Text(
          'Search failed',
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
          message,
          textAlign: TextAlign.center,
          style: const TextStyle(
            fontSize: 14,
            height: 1.45,
            color: SearchPalette.muted,
          ),
        ),
        const SizedBox(height: 20),
        Center(
          child: FilledButton.icon(
            onPressed: onRetry,
            style: FilledButton.styleFrom(
              backgroundColor: SearchPalette.buttonFill,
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
}

class SearchNoResultsView extends StatelessWidget {
  const SearchNoResultsView({
    required this.query,
    required this.didYouMean,
    required this.onSelectQuery,
    required this.onBrowseAll,
    super.key,
  });

  final String query;
  final String? didYouMean;
  final ValueChanged<String> onSelectQuery;
  final VoidCallback onBrowseAll;

  @override
  Widget build(BuildContext context) => ListView(
    padding: const EdgeInsets.fromLTRB(24, 44, 24, 36),
    children: [
      Center(
        child: Container(
          width: 64,
          height: 64,
          decoration: const BoxDecoration(
            color: SearchPalette.headerBg,
            shape: BoxShape.circle,
          ),
          child: const Icon(
            Icons.search_off_rounded,
            color: SearchPalette.buttonFill,
            size: 30,
          ),
        ),
      ),
      const SizedBox(height: 16),
      Text(
        'No results for “$query”',
        textAlign: TextAlign.center,
        style: const TextStyle(
          fontFamily: AppTheme.displayFont,
          fontSize: 19,
          fontWeight: FontWeight.w700,
          color: AppTheme.foreground,
        ),
      ),
      const SizedBox(height: 8),
      const Text(
        'Check the spelling or try a shorter word.',
        textAlign: TextAlign.center,
        style: TextStyle(
          fontSize: 14,
          height: 1.45,
          color: SearchPalette.muted,
        ),
      ),
      if (didYouMean != null) ...[
        const SizedBox(height: 18),
        Center(
          child: Wrap(
            crossAxisAlignment: WrapCrossAlignment.center,
            spacing: 8,
            children: [
              const Text(
                'Did you mean',
                style: TextStyle(fontSize: 13, color: SearchPalette.muted),
              ),
              ActionChip(
                label: Text(
                  didYouMean!,
                  style: const TextStyle(
                    fontWeight: FontWeight.w700,
                    color: SearchPalette.buttonFill,
                  ),
                ),
                backgroundColor: SearchPalette.highlightBg,
                side: const BorderSide(color: SearchPalette.headerBorder),
                onPressed: () => onSelectQuery(didYouMean!),
              ),
            ],
          ),
        ),
      ],
      const SizedBox(height: 22),
      const Text(
        'Try instead',
        textAlign: TextAlign.center,
        style: TextStyle(
          fontFamily: AppTheme.displayFont,
          fontSize: 14,
          fontWeight: FontWeight.w700,
          color: AppTheme.foreground,
        ),
      ),
      const SizedBox(height: 10),
      Wrap(
        alignment: WrapAlignment.center,
        spacing: 8,
        runSpacing: 8,
        children: [
          for (final popular in popularSearchQueries)
            ActionChip(
              label: Text(popular),
              backgroundColor: Colors.white,
              side: const BorderSide(color: AppTheme.border),
              onPressed: () => onSelectQuery(popular),
            ),
        ],
      ),
      const SizedBox(height: 26),
      SizedBox(
        width: double.infinity,
        child: FilledButton(
          onPressed: onBrowseAll,
          style: FilledButton.styleFrom(
            backgroundColor: SearchPalette.buttonFill,
            foregroundColor: Colors.white,
            minimumSize: const Size.fromHeight(48),
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(14),
            ),
          ),
          child: const Text(
            'Browse all stories',
            style: TextStyle(fontSize: 14, fontWeight: FontWeight.w700),
          ),
        ),
      ),
    ],
  );
}

class _SkeletonBox extends StatelessWidget {
  const _SkeletonBox({this.width, required this.height, this.radius = 8});

  final double? width;
  final double height;
  final double radius;

  @override
  Widget build(BuildContext context) => Container(
    width: width,
    height: height,
    decoration: BoxDecoration(
      color: const Color(0xFFECEEF1),
      borderRadius: BorderRadius.circular(radius),
    ),
  );
}
