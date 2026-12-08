import 'package:flutter/material.dart';

import '../../../../core/api_exception.dart';
import '../../../../core/app_theme.dart';
import 'library_models.dart';

class LibraryErrorView extends StatelessWidget {
  const LibraryErrorView({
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
        : 'We could not load this section right now. Please try again.';

    return ListView(
      physics: const AlwaysScrollableScrollPhysics(),
      padding: const EdgeInsets.fromLTRB(
        24,
        56,
        24,
        LibraryPalette.bottomNavClearance,
      ),
      children: [
        Center(
          child: Container(
            width: 56,
            height: 56,
            decoration: const BoxDecoration(
              color: LibraryPalette.headerBg,
              shape: BoxShape.circle,
            ),
            child: const Icon(
              Icons.wifi_off_rounded,
              color: LibraryPalette.buttonFill,
              size: 26,
            ),
          ),
        ),
        const SizedBox(height: 16),
        const Text(
          'Something went wrong',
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
            color: LibraryPalette.muted,
          ),
        ),
        const SizedBox(height: 20),
        Center(
          child: FilledButton.icon(
            onPressed: onRetry,
            style: FilledButton.styleFrom(
              backgroundColor: LibraryPalette.buttonFill,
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

class LibraryEmptyState extends StatelessWidget {
  const LibraryEmptyState({
    required this.icon,
    required this.title,
    required this.message,
    this.actionLabel,
    this.onAction,
    super.key,
  });

  final IconData icon;
  final String title;
  final String message;
  final String? actionLabel;
  final VoidCallback? onAction;

  @override
  Widget build(BuildContext context) => ListView(
    physics: const AlwaysScrollableScrollPhysics(),
    padding: const EdgeInsets.fromLTRB(
      28,
      56,
      28,
      LibraryPalette.bottomNavClearance,
    ),
    children: [
      Center(
        child: Container(
          width: 64,
          height: 64,
          decoration: const BoxDecoration(
            color: LibraryPalette.headerBg,
            shape: BoxShape.circle,
          ),
          child: Icon(icon, color: LibraryPalette.buttonFill, size: 30),
        ),
      ),
      const SizedBox(height: 18),
      Text(
        title,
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
        message,
        textAlign: TextAlign.center,
        style: const TextStyle(
          fontSize: 14,
          height: 1.45,
          color: LibraryPalette.muted,
        ),
      ),
      if (actionLabel != null && onAction != null) ...[
        const SizedBox(height: 22),
        Center(
          child: FilledButton(
            onPressed: onAction,
            style: FilledButton.styleFrom(
              backgroundColor: LibraryPalette.buttonFill,
              foregroundColor: Colors.white,
              minimumSize: const Size(160, 44),
              padding: const EdgeInsets.symmetric(horizontal: 22),
              shape: const StadiumBorder(),
            ),
            child: Text(
              actionLabel!,
              style: const TextStyle(fontWeight: FontWeight.w600),
            ),
          ),
        ),
      ],
    ],
  );
}

class LibrarySubChipBar<T> extends StatelessWidget {
  const LibrarySubChipBar({
    required this.items,
    required this.selected,
    required this.labelBuilder,
    required this.onSelected,
    super.key,
  });

  final List<T> items;
  final T selected;
  final String Function(T value) labelBuilder;
  final ValueChanged<T> onSelected;

  @override
  Widget build(BuildContext context) => SingleChildScrollView(
    scrollDirection: Axis.horizontal,
    padding: const EdgeInsets.symmetric(horizontal: 16),
    child: Row(
      children: [
        for (var i = 0; i < items.length; i++) ...[
          if (i > 0) const SizedBox(width: 8),
          _SubChip(
            label: labelBuilder(items[i]),
            selected: items[i] == selected,
            onTap: () => onSelected(items[i]),
          ),
        ],
      ],
    ),
  );
}

class _SubChip extends StatelessWidget {
  const _SubChip({
    required this.label,
    required this.selected,
    required this.onTap,
  });

  final String label;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) => Semantics(
    button: true,
    selected: selected,
    label: label,
    child: InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(22),
      child: ConstrainedBox(
        constraints: const BoxConstraints(minHeight: 44, minWidth: 44),
        child: Center(
          child: Container(
            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
            decoration: BoxDecoration(
              color: selected ? AppTheme.foreground : Colors.white,
              borderRadius: BorderRadius.circular(999),
              border: Border.all(
                color: selected ? AppTheme.foreground : AppTheme.border,
              ),
            ),
            child: Text(
              label,
              style: TextStyle(
                fontSize: 13,
                fontWeight: FontWeight.w600,
                color: selected ? Colors.white : LibraryPalette.muted,
              ),
            ),
          ),
        ),
      ),
    ),
  );
}

class _SkeletonBox extends StatelessWidget {
  const _SkeletonBox({
    this.width,
    required this.height,
    this.radius = 8,
    this.color = const Color(0xFFECEEF1),
  });

  final double? width;
  final double height;
  final double radius;
  final Color color;

  @override
  Widget build(BuildContext context) => Container(
    width: width,
    height: height,
    decoration: BoxDecoration(
      color: color,
      borderRadius: BorderRadius.circular(radius),
    ),
  );
}

class InProgressSkeleton extends StatelessWidget {
  const InProgressSkeleton({super.key});

  @override
  Widget build(BuildContext context) => ListView(
    physics: const AlwaysScrollableScrollPhysics(),
    padding: const EdgeInsets.fromLTRB(
      16,
      12,
      16,
      LibraryPalette.bottomNavClearance,
    ),
    children: [
      Container(
        padding: const EdgeInsets.all(16),
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(16),
          gradient: const LinearGradient(
            colors: LibraryPalette.heroGradient,
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
          ),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            _SkeletonBox(
              width: 160,
              height: 12,
              color: Colors.white.withValues(alpha: 0.16),
            ),
            const SizedBox(height: 14),
            Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                _SkeletonBox(
                  width: 96,
                  height: 128,
                  radius: 10,
                  color: Colors.white.withValues(alpha: 0.14),
                ),
                const SizedBox(width: 14),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      _SkeletonBox(
                        width: double.infinity,
                        height: 18,
                        color: Colors.white.withValues(alpha: 0.18),
                      ),
                      const SizedBox(height: 8),
                      _SkeletonBox(
                        width: 120,
                        height: 13,
                        color: Colors.white.withValues(alpha: 0.14),
                      ),
                      const SizedBox(height: 24),
                      _SkeletonBox(
                        width: double.infinity,
                        height: 6,
                        radius: 99,
                        color: Colors.white.withValues(alpha: 0.14),
                      ),
                      const SizedBox(height: 8),
                      _SkeletonBox(
                        width: 110,
                        height: 12,
                        color: Colors.white.withValues(alpha: 0.12),
                      ),
                    ],
                  ),
                ),
              ],
            ),
            const SizedBox(height: 16),
            _SkeletonBox(
              width: double.infinity,
              height: 44,
              radius: 99,
              color: Colors.white.withValues(alpha: 0.18),
            ),
          ],
        ),
      ),
      const SizedBox(height: 22),
      const _SkeletonBox(width: 110, height: 18),
      const SizedBox(height: 12),
      for (var i = 0; i < 3; i++) ...[
        Container(
          padding: const EdgeInsets.all(12),
          decoration: BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.circular(14),
            border: Border.all(color: AppTheme.border),
          ),
          child: const Row(
            children: [
              _SkeletonBox(width: 62, height: 84, radius: 8),
              SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    _SkeletonBox(width: double.infinity, height: 15),
                    SizedBox(height: 8),
                    _SkeletonBox(width: 100, height: 12),
                    SizedBox(height: 12),
                    _SkeletonBox(width: double.infinity, height: 4, radius: 99),
                    SizedBox(height: 8),
                    _SkeletonBox(width: 84, height: 11),
                  ],
                ),
              ),
              SizedBox(width: 12),
              _SkeletonBox(width: 44, height: 44, radius: 22),
            ],
          ),
        ),
        const SizedBox(height: 10),
      ],
    ],
  );
}

class CompletedGridSkeleton extends StatelessWidget {
  const CompletedGridSkeleton({super.key});

  @override
  Widget build(BuildContext context) => GridView.builder(
    physics: const AlwaysScrollableScrollPhysics(),
    padding: const EdgeInsets.fromLTRB(
      16,
      12,
      16,
      LibraryPalette.bottomNavClearance,
    ),
    gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
      crossAxisCount: 3,
      crossAxisSpacing: 12,
      mainAxisSpacing: 16,
      childAspectRatio: 0.56,
    ),
    itemCount: 6,
    itemBuilder: (context, index) => const Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        AspectRatio(
          aspectRatio: 3 / 4,
          child: _SkeletonBox(height: double.infinity, radius: 10),
        ),
        SizedBox(height: 8),
        _SkeletonBox(width: double.infinity, height: 12),
        SizedBox(height: 4),
        _SkeletonBox(width: 64, height: 11),
      ],
    ),
  );
}

class HistoryListSkeleton extends StatelessWidget {
  const HistoryListSkeleton({super.key});

  @override
  Widget build(BuildContext context) => ListView.separated(
    physics: const AlwaysScrollableScrollPhysics(),
    padding: const EdgeInsets.fromLTRB(
      16,
      12,
      16,
      LibraryPalette.bottomNavClearance,
    ),
    itemCount: 6,
    separatorBuilder: (_, _) => const SizedBox(height: 10),
    itemBuilder: (context, index) => const Row(
      children: [
        _SkeletonBox(width: 40, height: 54, radius: 6),
        SizedBox(width: 12),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              _SkeletonBox(width: double.infinity, height: 14),
              SizedBox(height: 6),
              _SkeletonBox(width: 90, height: 12),
            ],
          ),
        ),
      ],
    ),
  );
}

class FavoritesGridSkeleton extends StatelessWidget {
  const FavoritesGridSkeleton({super.key});

  @override
  Widget build(BuildContext context) => GridView.builder(
    physics: const AlwaysScrollableScrollPhysics(),
    padding: const EdgeInsets.fromLTRB(
      16,
      12,
      16,
      LibraryPalette.bottomNavClearance,
    ),
    gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
      crossAxisCount: 2,
      crossAxisSpacing: 14,
      mainAxisSpacing: 18,
      childAspectRatio: 0.55,
    ),
    itemCount: 4,
    itemBuilder: (context, index) => const Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        AspectRatio(
          aspectRatio: 3 / 4,
          child: _SkeletonBox(height: double.infinity, radius: 12),
        ),
        SizedBox(height: 8),
        _SkeletonBox(width: double.infinity, height: 14),
        SizedBox(height: 6),
        _SkeletonBox(width: 96, height: 12),
      ],
    ),
  );
}

class ReviewsListSkeleton extends StatelessWidget {
  const ReviewsListSkeleton({super.key});

  @override
  Widget build(BuildContext context) => ListView.separated(
    physics: const AlwaysScrollableScrollPhysics(),
    padding: const EdgeInsets.fromLTRB(
      16,
      12,
      16,
      LibraryPalette.bottomNavClearance,
    ),
    itemCount: 4,
    separatorBuilder: (_, _) => const SizedBox(height: 12),
    itemBuilder: (context, index) => Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: AppTheme.border),
      ),
      child: const Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          _SkeletonBox(width: 52, height: 70, radius: 8),
          SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                _SkeletonBox(width: double.infinity, height: 15),
                SizedBox(height: 8),
                _SkeletonBox(width: 96, height: 14),
                SizedBox(height: 8),
                _SkeletonBox(width: double.infinity, height: 12),
              ],
            ),
          ),
        ],
      ),
    ),
  );
}

class ForYouSkeleton extends StatelessWidget {
  const ForYouSkeleton({super.key});

  @override
  Widget build(BuildContext context) => ListView(
    physics: const AlwaysScrollableScrollPhysics(),
    padding: const EdgeInsets.fromLTRB(
      16,
      16,
      16,
      LibraryPalette.bottomNavClearance,
    ),
    children: [
      const _SkeletonBox(width: 210, height: 18),
      const SizedBox(height: 14),
      SizedBox(
        height: 204,
        child: ListView.separated(
          scrollDirection: Axis.horizontal,
          itemCount: 4,
          separatorBuilder: (_, _) => const SizedBox(width: 12),
          itemBuilder: (context, index) => const SizedBox(
            width: 112,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                _SkeletonBox(width: 112, height: 150, radius: 10),
                SizedBox(height: 8),
                _SkeletonBox(width: 96, height: 12),
                SizedBox(height: 4),
                _SkeletonBox(width: 68, height: 11),
              ],
            ),
          ),
        ),
      ),
    ],
  );
}
