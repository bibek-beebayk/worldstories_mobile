import 'package:flutter/material.dart';

import '../../../../core/app_theme.dart';
import '../../data/catalogue_repository.dart';
import 'filter_selection.dart';

const _kSelectedTextColor = Color(0xFFC21F3C);

/// Active filter summary bar shown below the library mode chips when one or
/// more filters are active. Does not count search text or library mode.
class ActiveFilterBar extends StatelessWidget {
  const ActiveFilterBar({
    super.key,
    required this.selection,
    required this.filters,
    required this.totalCount,
    required this.onRemoveGenre,
    required this.onRemoveCategory,
    required this.onClearLanguage,
    required this.onClearCountry,
    required this.onClearStoryType,
    required this.onClearStatus,
    required this.onClearAll,
  });

  final FilterSelection selection;
  final CatalogueFilters? filters;
  final int totalCount;
  final ValueChanged<int> onRemoveGenre;
  final ValueChanged<int> onRemoveCategory;
  final VoidCallback onClearLanguage;
  final VoidCallback onClearCountry;
  final VoidCallback onClearStoryType;
  final VoidCallback onClearStatus;
  final VoidCallback onClearAll;

  String _lookup(List<FilterOption>? options, String value, String fallback) {
    if (options != null) {
      for (final opt in options) {
        if (opt.value == value) return opt.label;
      }
    }
    return fallback;
  }

  @override
  Widget build(BuildContext context) {
    if (selection.isEmpty) return const SizedBox.shrink();

    final chips = <Widget>[
      if (selection.language != 'all')
        _RemovableChip(
          label: _lookup(
            filters?.languages,
            selection.language,
            selection.language.toUpperCase(),
          ),
          onRemove: onClearLanguage,
        ),
      if (selection.country != 'all')
        _RemovableChip(
          label: _lookup(
            filters?.countries,
            selection.country,
            selection.country.toUpperCase(),
          ),
          onRemove: onClearCountry,
        ),
      if (selection.storyType != 'all')
        _RemovableChip(
          label: _lookup(
            filters?.storyTypes,
            selection.storyType,
            'Type ${selection.storyType}',
          ),
          onRemove: onClearStoryType,
        ),
      if (selection.status != 'all')
        _RemovableChip(
          label: selection.status == 'completed' ? 'Completed' : 'Ongoing',
          onRemove: onClearStatus,
        ),
      for (final id in selection.genres)
        _RemovableChip(
          label: _lookup(filters?.genres, '$id', 'Genre #$id'),
          onRemove: () => onRemoveGenre(id),
        ),
      for (final id in selection.categories)
        _RemovableChip(
          label: _lookup(filters?.categories, '$id', 'Category #$id'),
          onRemove: () => onRemoveCategory(id),
        ),
    ];

    return Padding(
      padding: const EdgeInsets.only(top: 4),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          SizedBox(
            height: 44,
            child: ListView.separated(
              padding: const EdgeInsets.symmetric(horizontal: 12),
              scrollDirection: Axis.horizontal,
              itemCount: chips.length,
              separatorBuilder: (_, _) => const SizedBox(width: 8),
              itemBuilder: (_, index) => chips[index],
            ),
          ),
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 2, 12, 2),
            child: Row(
              children: [
                Text(
                  '$totalCount ${totalCount == 1 ? 'story' : 'stories'}',
                  style: Theme.of(context).textTheme.bodySmall?.copyWith(
                    fontWeight: FontWeight.w600,
                    fontFeatures: const [FontFeature.tabularFigures()],
                  ),
                ),
                const Spacer(),
                TextButton(
                  style: TextButton.styleFrom(
                    minimumSize: const Size(44, 36),
                    padding: const EdgeInsets.symmetric(horizontal: 8),
                    visualDensity: VisualDensity.compact,
                  ),
                  onPressed: onClearAll,
                  child: const Text('Clear all'),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _RemovableChip extends StatelessWidget {
  const _RemovableChip({required this.label, required this.onRemove});

  final String label;
  final VoidCallback onRemove;

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Container(
        height: 34,
        padding: const EdgeInsets.only(left: 12, right: 4),
        decoration: BoxDecoration(
          color: AppTheme.primary.withValues(alpha: 0.12),
          borderRadius: BorderRadius.circular(999),
          border: Border.all(
            color: AppTheme.primary.withValues(alpha: 0.5),
            width: 1.2,
          ),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Text(
              label,
              style: const TextStyle(
                fontSize: 12.5,
                fontWeight: FontWeight.w600,
                color: _kSelectedTextColor,
              ),
            ),
            Semantics(
              button: true,
              label: 'Remove $label',
              child: InkWell(
                borderRadius: BorderRadius.circular(999),
                onTap: onRemove,
                child: const Padding(
                  padding: EdgeInsets.all(6),
                  child: Icon(
                    Icons.close_rounded,
                    size: 16,
                    color: _kSelectedTextColor,
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
