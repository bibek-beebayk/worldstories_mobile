import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/api_error_view.dart';
import '../../../../core/app_theme.dart';
import '../../data/catalogue_repository.dart';
import '../catalogue_screen.dart';
import 'country_picker_sheet.dart';
import 'filter_chip_group.dart';
import 'filter_selection.dart';

const _kApplyButtonFill = Color(0xFFD92F4C);
const _kDisabledButtonFill = Color(0xFFE4E4E7);
const _kSelectedTextColor = Color(0xFFC21F3C);

class CatalogueFilterSheet extends ConsumerStatefulWidget {
  const CatalogueFilterSheet({
    super.key,
    required this.initial,
    required this.baseQuery,
    this.debounceDuration = const Duration(milliseconds: 250),
  });

  final FilterSelection initial;
  final CatalogueQuery baseQuery;
  final Duration debounceDuration;

  @override
  ConsumerState<CatalogueFilterSheet> createState() =>
      _CatalogueFilterSheetState();
}

class _CatalogueFilterSheetState extends ConsumerState<CatalogueFilterSheet> {
  late FilterSelection _draft;
  CatalogueFilters? _facets;
  bool _initialLoading = true;
  Object? _initialError;
  bool _refreshing = false;
  bool _refreshError = false;
  bool _categoriesExpanded = false;
  RemovalSuggestion? _suggestion;
  Timer? _debounceTimer;
  int _requestGen = 0;

  @override
  void initState() {
    super.initState();
    _draft = widget.initial;
    _categoriesExpanded = _draft.categories.isNotEmpty;
    unawaited(_loadFacets(isInitial: true));
  }

  @override
  void dispose() {
    _debounceTimer?.cancel();
    super.dispose();
  }

  void _updateDraft(FilterSelection next) {
    setState(() {
      _draft = next;
      _refreshError = false;
    });
    _debounceTimer?.cancel();
    _debounceTimer = Timer(widget.debounceDuration, () {
      if (mounted) unawaited(_loadFacets(isInitial: false));
    });
  }

  Future<void> _loadFacets({required bool isInitial}) async {
    final gen = ++_requestGen;
    final currentDraft = _draft;
    final repo = ref.read(catalogueRepositoryProvider);

    if (isInitial) {
      setState(() {
        _initialLoading = true;
        _initialError = null;
        _refreshError = false;
      });
    } else {
      setState(() {
        _refreshing = true;
        _refreshError = false;
      });
    }

    try {
      final result = await repo.fetchFacets(
        currentDraft.applyTo(widget.baseQuery),
      );
      if (!mounted || gen != _requestGen) return;

      RemovalSuggestion? suggestion;
      if (result.total == 0 && currentDraft.activeGroups.isNotEmpty) {
        suggestion = await _findRemovalSuggestion(repo, currentDraft, gen);
        if (!mounted || gen != _requestGen) return;
      }

      setState(() {
        _facets = result;
        _suggestion = suggestion;
        _initialLoading = false;
        _refreshing = false;
        _refreshError = false;
      });
    } catch (error) {
      if (!mounted || gen != _requestGen) return;
      if (isInitial && _facets == null) {
        setState(() {
          _initialLoading = false;
          _initialError = error;
        });
      } else {
        setState(() {
          _refreshing = false;
          _refreshError = true;
        });
      }
    }
  }

  Future<RemovalSuggestion?> _findRemovalSuggestion(
    CatalogueRepository repo,
    FilterSelection draft,
    int gen,
  ) async {
    final groups = draft.activeGroups;
    final results = await Future.wait(
      groups.map((group) async {
        try {
          final cleared = draft.clearGroup(group).applyTo(widget.baseQuery);
          final facets = await repo.fetchFacets(cleared);
          return MapEntry(group, facets.total);
        } catch (_) {
          return MapEntry(group, 0);
        }
      }),
    );
    if (!mounted || gen != _requestGen) return null;
    return pickRemovalSuggestion(Map.fromEntries(results));
  }

  String _countryLabel(CatalogueFilters facets) {
    if (_draft.country == 'all') return 'Any country';
    for (final opt in facets.countries) {
      if (opt.value == _draft.country) return opt.label;
    }
    return _draft.country.toUpperCase();
  }

  @override
  Widget build(BuildContext context) {
    final sheetHeight = MediaQuery.sizeOf(context).height * 0.85;

    if (_initialLoading && _facets == null) {
      return const SizedBox(
        height: 300,
        child: Center(child: CircularProgressIndicator()),
      );
    }

    if (_initialError != null && _facets == null) {
      return SizedBox(
        height: 260,
        child: ApiErrorView(
          error: _initialError!,
          onRetry: () => unawaited(_loadFacets(isInitial: true)),
        ),
      );
    }

    final facets = _facets!;
    final total = facets.total;
    final isEmptyTotal = total == 0;

    return SizedBox(
      height: sheetHeight,
      child: Column(
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(20, 0, 12, 12),
            child: Row(
              children: [
                Text(
                  'Filters',
                  style: Theme.of(context).textTheme.headlineSmall?.copyWith(
                    fontFamily: AppTheme.displayFont,
                    fontSize: 22,
                    fontWeight: FontWeight.w700,
                  ),
                ),
                if (_draft.activeCount > 0) ...[
                  const SizedBox(width: 8),
                  _CountBadge(count: _draft.activeCount),
                ],
                const Spacer(),
                TextButton(
                  onPressed: _draft.isEmpty
                      ? null
                      : () => _updateDraft(FilterSelection.empty),
                  style: TextButton.styleFrom(
                    foregroundColor: AppTheme.primary,
                    disabledForegroundColor: AppTheme.mutedForeground
                        .withValues(alpha: 0.45),
                  ),
                  child: const Text('Reset'),
                ),
              ],
            ),
          ),
          const Divider(height: 1),
          Expanded(
            child: Stack(
              children: [
                ListView(
                  padding: const EdgeInsets.fromLTRB(20, 16, 20, 28),
                  children: [
                    // a) Language
                    const _SectionTitle(title: 'Language'),
                    const SizedBox(height: 8),
                    SingleSelectFilterChipGroup(
                      options: facets.languages,
                      selectedValue: _draft.language,
                      onSelected: (value) =>
                          _updateDraft(_draft.copyWith(language: value)),
                    ),
                    const SizedBox(height: 20),

                    // b) Country
                    const _SectionTitle(title: 'Country'),
                    const SizedBox(height: 8),
                    _CountrySelectorRow(
                      label: _countryLabel(facets),
                      selected: _draft.country != 'all',
                      onTap: () async {
                        final picked = await showCountryPickerSheet(
                          context: context,
                          countries: facets.countries,
                          selectedCountry: _draft.country,
                        );
                        if (picked != null && picked != _draft.country) {
                          _updateDraft(_draft.copyWith(country: picked));
                        }
                      },
                    ),
                    const SizedBox(height: 20),

                    // c) Story type
                    const _SectionTitle(title: 'Story type'),
                    const SizedBox(height: 8),
                    SingleSelectFilterChipGroup(
                      options: facets.storyTypes,
                      selectedValue: _draft.storyType,
                      onSelected: (value) =>
                          _updateDraft(_draft.copyWith(storyType: value)),
                    ),
                    const SizedBox(height: 20),

                    // d) Status
                    const _SectionTitle(title: 'Status'),
                    const SizedBox(height: 8),
                    StatusSegmentedControl(
                      selectedValue: _draft.status,
                      statusOptions: facets.statuses,
                      onSelected: (value) =>
                          _updateDraft(_draft.copyWith(status: value)),
                    ),
                    const SizedBox(height: 20),

                    // e) Genres
                    Row(
                      children: [
                        const _SectionTitle(title: 'Genres'),
                        if (_draft.genres.isNotEmpty) ...[
                          const SizedBox(width: 8),
                          _CountBadge(count: _draft.genres.length),
                        ],
                      ],
                    ),
                    const SizedBox(height: 8),
                    MultiSelectFilterChipGroup(
                      options: facets.genres,
                      selectedIds: _draft.genres,
                      collapsedLimit: 8,
                      itemPluralLabel: 'genres',
                      onToggle: (id) {
                        final next = {..._draft.genres};
                        if (!next.remove(id)) next.add(id);
                        _updateDraft(_draft.copyWith(genres: next));
                      },
                    ),
                    const SizedBox(height: 16),

                    // f) Categories (collapsible)
                    _CollapsibleCategoriesSection(
                      options: facets.categories,
                      selectedIds: _draft.categories,
                      expanded: _categoriesExpanded,
                      onToggleExpanded: () => setState(
                        () => _categoriesExpanded = !_categoriesExpanded,
                      ),
                      onToggleId: (id) {
                        final next = {..._draft.categories};
                        if (!next.remove(id)) next.add(id);
                        _updateDraft(_draft.copyWith(categories: next));
                      },
                    ),

                    // Empty state card when total == 0
                    if (isEmptyTotal) ...[
                      const SizedBox(height: 20),
                      _EmptyMatchCard(
                        suggestion: _suggestion,
                        onApplySuggestion: (group) =>
                            _updateDraft(_draft.clearGroup(group)),
                      ),
                    ],
                  ],
                ),
                // Short gradient fade above the sticky footer.
                Positioned(
                  left: 0,
                  right: 0,
                  bottom: 0,
                  height: 20,
                  child: IgnorePointer(
                    child: DecoratedBox(
                      decoration: BoxDecoration(
                        gradient: LinearGradient(
                          begin: Alignment.topCenter,
                          end: Alignment.bottomCenter,
                          colors: [
                            Colors.white.withValues(alpha: 0),
                            Colors.white,
                          ],
                        ),
                      ),
                    ),
                  ),
                ),
              ],
            ),
          ),
          // Sticky footer
          Container(
            color: Colors.white,
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                if (_refreshing)
                  const LinearProgressIndicator(
                    minHeight: 2,
                    color: AppTheme.primary,
                    backgroundColor: AppTheme.border,
                  )
                else
                  const Divider(height: 1),
                if (_refreshError)
                  Padding(
                    padding: const EdgeInsets.fromLTRB(20, 8, 12, 0),
                    child: Row(
                      children: [
                        Icon(
                          Icons.info_outline,
                          size: 16,
                          color: AppTheme.mutedForeground,
                        ),
                        const SizedBox(width: 6),
                        Expanded(
                          child: Text(
                            "Couldn't update counts",
                            style: Theme.of(context).textTheme.bodySmall,
                          ),
                        ),
                        TextButton(
                          style: TextButton.styleFrom(
                            minimumSize: const Size(44, 36),
                            visualDensity: VisualDensity.compact,
                          ),
                          onPressed: () =>
                              unawaited(_loadFacets(isInitial: false)),
                          child: const Text('Retry'),
                        ),
                      ],
                    ),
                  ),
                SafeArea(
                  top: false,
                  child: Padding(
                    padding: const EdgeInsets.fromLTRB(20, 12, 20, 16),
                    child: SizedBox(
                      width: double.infinity,
                      height: 52,
                      child: FilledButton(
                        style: FilledButton.styleFrom(
                          backgroundColor: _kApplyButtonFill,
                          foregroundColor: Colors.white,
                          disabledBackgroundColor: _kDisabledButtonFill,
                          disabledForegroundColor: AppTheme.mutedForeground,
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(14),
                          ),
                          textStyle: const TextStyle(
                            fontSize: 16,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                        onPressed: isEmptyTotal
                            ? null
                            : () => Navigator.of(context).pop(_draft),
                        child: Text(
                          isEmptyTotal
                              ? 'No stories match'
                              : total == 1
                              ? 'Show 1 story'
                              : 'Show $total stories',
                        ),
                      ),
                    ),
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _SectionTitle extends StatelessWidget {
  const _SectionTitle({required this.title});

  final String title;

  @override
  Widget build(BuildContext context) =>
      Text(title, style: Theme.of(context).textTheme.titleMedium);
}

class _CountBadge extends StatelessWidget {
  const _CountBadge({required this.count});

  final int count;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
      decoration: BoxDecoration(
        color: AppTheme.primary,
        borderRadius: BorderRadius.circular(999),
      ),
      child: Text(
        '$count',
        style: const TextStyle(
          color: Colors.white,
          fontSize: 12,
          fontWeight: FontWeight.w700,
          fontFeatures: [FontFeature.tabularFigures()],
        ),
      ),
    );
  }
}

class _CountrySelectorRow extends StatelessWidget {
  const _CountrySelectorRow({
    required this.label,
    required this.selected,
    required this.onTap,
  });

  final String label;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Semantics(
      button: true,
      label: 'Country: $label',
      child: Material(
        color: selected
            ? AppTheme.primary.withValues(alpha: 0.14)
            : Colors.white,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(12),
          side: BorderSide(
            color: selected ? AppTheme.primary : AppTheme.border,
            width: 1.5,
          ),
        ),
        child: InkWell(
          borderRadius: BorderRadius.circular(12),
          onTap: onTap,
          child: ConstrainedBox(
            constraints: const BoxConstraints(minHeight: 48),
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
              child: Row(
                children: [
                  Icon(
                    Icons.public_outlined,
                    size: 20,
                    color: selected
                        ? _kSelectedTextColor
                        : AppTheme.mutedForeground,
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: Text(
                      label,
                      style: TextStyle(
                        fontSize: 14,
                        fontWeight: selected
                            ? FontWeight.w600
                            : FontWeight.w500,
                        color: selected
                            ? _kSelectedTextColor
                            : AppTheme.foreground,
                      ),
                    ),
                  ),
                  Icon(
                    Icons.chevron_right,
                    size: 20,
                    color: selected
                        ? _kSelectedTextColor
                        : AppTheme.mutedForeground,
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _CollapsibleCategoriesSection extends StatelessWidget {
  const _CollapsibleCategoriesSection({
    required this.options,
    required this.selectedIds,
    required this.expanded,
    required this.onToggleExpanded,
    required this.onToggleId,
  });

  final List<FilterOption> options;
  final Set<int> selectedIds;
  final bool expanded;
  final VoidCallback onToggleExpanded;
  final ValueChanged<int> onToggleId;

  @override
  Widget build(BuildContext context) {
    final summary = selectedIds.isEmpty
        ? 'Any'
        : '${selectedIds.length} selected';

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Semantics(
          button: true,
          label: 'Categories, $summary',
          child: InkWell(
            borderRadius: BorderRadius.circular(12),
            onTap: onToggleExpanded,
            child: ConstrainedBox(
              constraints: const BoxConstraints(minHeight: 48),
              child: Padding(
                padding: const EdgeInsets.symmetric(vertical: 8),
                child: Row(
                  children: [
                    const _SectionTitle(title: 'Categories'),
                    const Spacer(),
                    Text(
                      summary,
                      style: Theme.of(context).textTheme.bodySmall?.copyWith(
                        color: selectedIds.isNotEmpty
                            ? _kSelectedTextColor
                            : AppTheme.mutedForeground,
                        fontWeight: selectedIds.isNotEmpty
                            ? FontWeight.w600
                            : FontWeight.w500,
                      ),
                    ),
                    const SizedBox(width: 4),
                    Icon(
                      expanded
                          ? Icons.keyboard_arrow_up
                          : Icons.keyboard_arrow_down,
                      size: 20,
                      color: AppTheme.mutedForeground,
                    ),
                  ],
                ),
              ),
            ),
          ),
        ),
        if (expanded) ...[
          const SizedBox(height: 8),
          MultiSelectFilterChipGroup(
            options: options,
            selectedIds: selectedIds,
            onToggle: onToggleId,
          ),
        ],
      ],
    );
  }
}

class _EmptyMatchCard extends StatelessWidget {
  const _EmptyMatchCard({
    required this.suggestion,
    required this.onApplySuggestion,
  });

  final RemovalSuggestion? suggestion;
  final ValueChanged<FilterGroup> onApplySuggestion;

  @override
  Widget build(BuildContext context) {
    final sug = suggestion;
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: AppTheme.muted,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: AppTheme.border),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              const Icon(
                Icons.filter_alt_off_outlined,
                size: 20,
                color: AppTheme.mutedForeground,
              ),
              const SizedBox(width: 8),
              Expanded(
                child: Text(
                  'No stories match these filters',
                  style: Theme.of(context).textTheme.titleSmall,
                ),
              ),
            ],
          ),
          if (sug != null) ...[
            const SizedBox(height: 8),
            Text(
              'Removing ${sug.group.label} would show '
              '${sug.total} ${sug.total == 1 ? 'story' : 'stories'}',
              style: Theme.of(
                context,
              ).textTheme.bodySmall?.copyWith(color: AppTheme.mutedForeground),
            ),
            const SizedBox(height: 12),
            OutlinedButton(
              style: OutlinedButton.styleFrom(
                minimumSize: const Size(44, 44),
                foregroundColor: AppTheme.foreground,
                side: const BorderSide(color: AppTheme.border),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(10),
                ),
              ),
              onPressed: () => onApplySuggestion(sug.group),
              child: Text('Remove ${sug.group.label}'),
            ),
          ],
        ],
      ),
    );
  }
}
