import 'package:flutter/material.dart';

import '../../../../core/app_theme.dart';
import '../../data/catalogue_repository.dart';

const _kSelectedTextColor = Color(0xFFC21F3C);

/// Styled filter chip: 40 px height, pill radius, 1.5 px border, leading check
/// icon when selected, 44x44 minimum touch target, and dimmed non-selectable
/// state when count == 0 (unless already selected so it can be cleared).
class CatalogueFilterPill extends StatelessWidget {
  const CatalogueFilterPill({
    super.key,
    required this.label,
    this.count,
    required this.selected,
    required this.onTap,
  });

  final String label;
  final int? count;
  final bool selected;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final disabled = count == 0 && !selected;
    final effectiveTap = disabled ? null : onTap;
    final displayText = count != null ? '$label ($count)' : label;

    return Semantics(
      button: true,
      selected: selected,
      enabled: !disabled,
      label: count != null ? '$label, $count stories' : label,
      child: Opacity(
        opacity: disabled ? 0.45 : 1.0,
        child: Material(
          color: Colors.transparent,
          child: InkWell(
            onTap: effectiveTap,
            borderRadius: BorderRadius.circular(999),
            child: ConstrainedBox(
              constraints: const BoxConstraints(minWidth: 44, minHeight: 44),
              child: Center(
                widthFactor: 1,
                child: Container(
                  height: 40,
                  padding: EdgeInsets.symmetric(horizontal: selected ? 12 : 14),
                  decoration: BoxDecoration(
                    color: selected
                        ? AppTheme.primary.withValues(alpha: 0.14)
                        : Colors.white,
                    borderRadius: BorderRadius.circular(999),
                    border: Border.all(
                      color: selected ? AppTheme.primary : AppTheme.border,
                      width: 1.5,
                    ),
                  ),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      if (selected) ...[
                        const Icon(
                          Icons.check_rounded,
                          size: 16,
                          color: _kSelectedTextColor,
                        ),
                        const SizedBox(width: 6),
                      ],
                      Text(
                        displayText,
                        style: TextStyle(
                          fontSize: 13.5,
                          fontWeight: selected
                              ? FontWeight.w600
                              : FontWeight.w500,
                          color: selected
                              ? _kSelectedTextColor
                              : AppTheme.foreground,
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

/// Single-select chip group with an "Any" chip first.
class SingleSelectFilterChipGroup extends StatelessWidget {
  const SingleSelectFilterChipGroup({
    super.key,
    required this.options,
    required this.selectedValue,
    required this.onSelected,
    this.anyLabel = 'Any',
  });

  final List<FilterOption> options;
  final String selectedValue;
  final ValueChanged<String> onSelected;
  final String anyLabel;

  @override
  Widget build(BuildContext context) {
    return Wrap(
      spacing: 8,
      runSpacing: 4,
      children: [
        CatalogueFilterPill(
          label: anyLabel,
          selected: selectedValue == 'all',
          onTap: () => onSelected('all'),
        ),
        for (final option in options)
          CatalogueFilterPill(
            label: option.label,
            count: option.count,
            selected: selectedValue == option.value,
            onTap: () => onSelected(
              selectedValue == option.value ? 'all' : option.value,
            ),
          ),
      ],
    );
  }
}

/// Multi-select chip group with optional top-N collapse (keeping selected
/// options always visible).
class MultiSelectFilterChipGroup extends StatefulWidget {
  const MultiSelectFilterChipGroup({
    super.key,
    required this.options,
    required this.selectedIds,
    required this.onToggle,
    this.collapsedLimit,
    this.itemPluralLabel = 'items',
  });

  final List<FilterOption> options;
  final Set<int> selectedIds;
  final ValueChanged<int> onToggle;
  final int? collapsedLimit;
  final String itemPluralLabel;

  @override
  State<MultiSelectFilterChipGroup> createState() =>
      _MultiSelectFilterChipGroupState();
}

class _MultiSelectFilterChipGroupState
    extends State<MultiSelectFilterChipGroup> {
  bool _expanded = false;

  @override
  Widget build(BuildContext context) {
    final sorted = [...widget.options]
      ..sort((a, b) {
        final countCmp = (b.count ?? -1).compareTo(a.count ?? -1);
        if (countCmp != 0) return countCmp;
        return a.label.toLowerCase().compareTo(b.label.toLowerCase());
      });

    final limit = widget.collapsedLimit;
    final canCollapse = limit != null && sorted.length > limit;

    List<FilterOption> visible;
    if (!canCollapse || _expanded) {
      visible = sorted;
    } else {
      final top = sorted.take(limit).toList();
      final topValues = {for (final o in top) o.value};
      final extraSelected = sorted.where((o) {
        final id = int.tryParse(o.value);
        return id != null &&
            widget.selectedIds.contains(id) &&
            !topValues.contains(o.value);
      });
      visible = [...top, ...extraSelected];
    }

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Wrap(
          spacing: 8,
          runSpacing: 4,
          children: [
            for (final option in visible)
              if (int.tryParse(option.value) case final id?)
                CatalogueFilterPill(
                  label: option.label,
                  count: option.count,
                  selected: widget.selectedIds.contains(id),
                  onTap: () => widget.onToggle(id),
                ),
          ],
        ),
        if (canCollapse)
          Padding(
            padding: const EdgeInsets.only(top: 4),
            child: TextButton(
              style: TextButton.styleFrom(
                minimumSize: const Size(44, 44),
                padding: const EdgeInsets.symmetric(horizontal: 6),
              ),
              onPressed: () => setState(() => _expanded = !_expanded),
              child: Text(
                _expanded
                    ? 'Show fewer'
                    : 'Show all ${sorted.length} ${widget.itemPluralLabel}',
              ),
            ),
          ),
      ],
    );
  }
}

/// 3-segment status control: Any / Completed / Ongoing.
class StatusSegmentedControl extends StatelessWidget {
  const StatusSegmentedControl({
    super.key,
    required this.selectedValue,
    required this.statusOptions,
    required this.onSelected,
  });

  final String selectedValue;
  final List<FilterOption> statusOptions;
  final ValueChanged<String> onSelected;

  @override
  Widget build(BuildContext context) {
    final completed = statusOptions.cast<FilterOption?>().firstWhere(
      (o) => o?.value == 'completed',
      orElse: () => const FilterOption(value: 'completed', label: 'Completed'),
    )!;
    final ongoing = statusOptions.cast<FilterOption?>().firstWhere(
      (o) => o?.value == 'ongoing',
      orElse: () => const FilterOption(value: 'ongoing', label: 'Ongoing'),
    )!;

    final segments = [
      const FilterOption(value: 'all', label: 'Any'),
      completed,
      ongoing,
    ];

    return Container(
      padding: const EdgeInsets.all(3),
      decoration: BoxDecoration(
        color: AppTheme.muted,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: AppTheme.border),
      ),
      child: Row(
        children: [
          for (final segment in segments)
            Expanded(
              child: _SegmentTile(
                option: segment,
                selected: selectedValue == segment.value,
                onTap: () => onSelected(segment.value),
              ),
            ),
        ],
      ),
    );
  }
}

class _SegmentTile extends StatelessWidget {
  const _SegmentTile({
    required this.option,
    required this.selected,
    required this.onTap,
  });

  final FilterOption option;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final disabled = option.count == 0 && !selected && option.value != 'all';
    final tooltip = option.count != null
        ? '${option.label}: ${option.count} stories'
        : option.label;

    return Tooltip(
      message: tooltip,
      child: Semantics(
        button: true,
        selected: selected,
        enabled: !disabled,
        label: tooltip,
        child: Opacity(
          opacity: disabled ? 0.45 : 1.0,
          child: Material(
            color: selected ? Colors.white : Colors.transparent,
            borderRadius: BorderRadius.circular(9),
            elevation: selected ? 1 : 0,
            child: InkWell(
              borderRadius: BorderRadius.circular(9),
              onTap: disabled ? null : onTap,
              child: Container(
                constraints: const BoxConstraints(minHeight: 40),
                alignment: Alignment.center,
                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 8),
                decoration: BoxDecoration(
                  borderRadius: BorderRadius.circular(9),
                  border: selected
                      ? Border.all(color: AppTheme.primary, width: 1.5)
                      : null,
                ),
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.center,
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    if (selected) ...[
                      const Icon(
                        Icons.check_rounded,
                        size: 14,
                        color: _kSelectedTextColor,
                      ),
                      const SizedBox(width: 4),
                    ],
                    Flexible(
                      child: Text(
                        option.label,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(
                          fontSize: 13,
                          fontWeight: selected
                              ? FontWeight.w600
                              : FontWeight.w500,
                          color: selected
                              ? _kSelectedTextColor
                              : AppTheme.foreground,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
