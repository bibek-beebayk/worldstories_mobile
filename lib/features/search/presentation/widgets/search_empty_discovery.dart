import 'package:flutter/material.dart';

import '../../../../core/app_theme.dart';
import '../../../../core/format_icons.dart';
import 'search_logic.dart';

class SearchEmptyDiscovery extends StatelessWidget {
  const SearchEmptyDiscovery({
    required this.recentSearches,
    required this.onSelectQuery,
    required this.onRemoveRecent,
    required this.onClearRecent,
    required this.onBrowseGenres,
    required this.onBrowseCountries,
    required this.onBrowseQuickReads,
    super.key,
  });

  final List<String> recentSearches;
  final ValueChanged<String> onSelectQuery;
  final ValueChanged<String> onRemoveRecent;
  final VoidCallback onClearRecent;
  final VoidCallback onBrowseGenres;
  final VoidCallback onBrowseCountries;
  final VoidCallback onBrowseQuickReads;

  @override
  Widget build(BuildContext context) => ListView(
    padding: const EdgeInsets.fromLTRB(16, 16, 16, 36),
    children: [
      if (recentSearches.isNotEmpty) ...[
        Row(
          children: [
            const Expanded(
              child: Text(
                'Recent searches',
                style: TextStyle(
                  fontFamily: AppTheme.displayFont,
                  fontSize: 16,
                  fontWeight: FontWeight.w700,
                  color: AppTheme.foreground,
                ),
              ),
            ),
            TextButton(
              onPressed: onClearRecent,
              style: TextButton.styleFrom(
                foregroundColor: SearchPalette.buttonFill,
                minimumSize: const Size(44, 44),
              ),
              child: const Text(
                'Clear all',
                style: TextStyle(fontSize: 13, fontWeight: FontWeight.w600),
              ),
            ),
          ],
        ),
        const SizedBox(height: 4),
        for (final recent in recentSearches)
          _RecentSearchRow(
            query: recent,
            onTap: () => onSelectQuery(recent),
            onRemove: () => onRemoveRecent(recent),
          ),
        const SizedBox(height: 22),
      ],
      const Text(
        'Popular right now',
        style: TextStyle(
          fontFamily: AppTheme.displayFont,
          fontSize: 16,
          fontWeight: FontWeight.w700,
          color: AppTheme.foreground,
        ),
      ),
      const SizedBox(height: 10),
      Wrap(
        spacing: 8,
        runSpacing: 8,
        children: [
          for (final popular in popularSearchQueries)
            _QueryChip(label: popular, onTap: () => onSelectQuery(popular)),
        ],
      ),
      const SizedBox(height: 26),
      const Text(
        'Browse by',
        style: TextStyle(
          fontFamily: AppTheme.displayFont,
          fontSize: 16,
          fontWeight: FontWeight.w700,
          color: AppTheme.foreground,
        ),
      ),
      const SizedBox(height: 10),
      Row(
        children: [
          Expanded(
            child: _BrowseTile(
              icon: Icons.category_outlined,
              label: 'Genres',
              accent: SearchPalette.buttonFill,
              onTap: onBrowseGenres,
            ),
          ),
          const SizedBox(width: 10),
          Expanded(
            child: _BrowseTile(
              icon: Icons.public_rounded,
              label: 'Countries',
              accent: FormatColors.readAlong,
              onTap: onBrowseCountries,
            ),
          ),
          const SizedBox(width: 10),
          Expanded(
            child: _BrowseTile(
              icon: FormatIcons.quickRead,
              label: 'Quick reads',
              accent: SearchPalette.ratingGold,
              onTap: onBrowseQuickReads,
            ),
          ),
        ],
      ),
    ],
  );
}

class _RecentSearchRow extends StatelessWidget {
  const _RecentSearchRow({
    required this.query,
    required this.onTap,
    required this.onRemove,
  });

  final String query;
  final VoidCallback onTap;
  final VoidCallback onRemove;

  @override
  Widget build(BuildContext context) => InkWell(
    onTap: onTap,
    borderRadius: BorderRadius.circular(10),
    child: ConstrainedBox(
      constraints: const BoxConstraints(minHeight: 48),
      child: Row(
        children: [
          const SizedBox(width: 4),
          const Icon(
            Icons.history_rounded,
            size: 19,
            color: SearchPalette.muted,
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Text(
              query,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: const TextStyle(fontSize: 15, color: AppTheme.foreground),
            ),
          ),
          Semantics(
            button: true,
            label: 'Remove $query from recent searches',
            child: SizedBox(
              width: 44,
              height: 44,
              child: IconButton(
                tooltip: 'Remove',
                onPressed: onRemove,
                icon: const Icon(
                  Icons.close_rounded,
                  size: 18,
                  color: SearchPalette.muted,
                ),
              ),
            ),
          ),
        ],
      ),
    ),
  );
}

class _QueryChip extends StatelessWidget {
  const _QueryChip({required this.label, required this.onTap});

  final String label;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) => Semantics(
    button: true,
    label: 'Search $label',
    child: InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(999),
      child: ConstrainedBox(
        constraints: const BoxConstraints(minHeight: 44),
        child: Center(
          widthFactor: 1,
          child: Container(
            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 9),
            decoration: BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.circular(999),
              border: Border.all(color: AppTheme.border),
            ),
            child: Text(
              label,
              style: const TextStyle(
                fontSize: 13,
                fontWeight: FontWeight.w600,
                color: AppTheme.foreground,
              ),
            ),
          ),
        ),
      ),
    ),
  );
}

class _BrowseTile extends StatelessWidget {
  const _BrowseTile({
    required this.icon,
    required this.label,
    required this.accent,
    required this.onTap,
  });

  final IconData icon;
  final String label;
  final Color accent;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) => Semantics(
    button: true,
    label: 'Browse $label',
    child: Material(
      color: Colors.white,
      borderRadius: BorderRadius.circular(14),
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: onTap,
        child: Container(
          constraints: const BoxConstraints(minHeight: 82),
          padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 14),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(14),
            border: Border.all(color: AppTheme.border),
          ),
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Icon(icon, size: 22, color: accent),
              const SizedBox(height: 8),
              Text(
                label,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: const TextStyle(
                  fontSize: 13,
                  fontWeight: FontWeight.w600,
                  color: AppTheme.foreground,
                ),
              ),
            ],
          ),
        ),
      ),
    ),
  );
}
