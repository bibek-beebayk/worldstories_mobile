import '../../data/catalogue_repository.dart';

/// Filter groups that can be individually cleared to recover from a 0-result
/// combination in the filter sheet.
enum FilterGroup {
  language('language'),
  country('country'),
  storyType('story type'),
  status('status'),
  genres('genres'),
  categories('categories');

  const FilterGroup(this.label);

  final String label;
}

/// Active filter selection edited inside the filter sheet and applied to the
/// library query. Does not include library mode or search text.
final class FilterSelection {
  const FilterSelection({
    this.genres = const {},
    this.categories = const {},
    this.language = 'all',
    this.country = 'all',
    this.storyType = 'all',
    this.status = 'all',
  });

  static const empty = FilterSelection();

  final Set<int> genres;
  final Set<int> categories;
  final String language;
  final String country;
  final String storyType;
  final String status;

  int get activeCount =>
      genres.length +
      categories.length +
      (language != 'all' ? 1 : 0) +
      (country != 'all' ? 1 : 0) +
      (storyType != 'all' ? 1 : 0) +
      (status != 'all' ? 1 : 0);

  bool get isEmpty => activeCount == 0;

  List<FilterGroup> get activeGroups => [
    if (language != 'all') FilterGroup.language,
    if (country != 'all') FilterGroup.country,
    if (storyType != 'all') FilterGroup.storyType,
    if (status != 'all') FilterGroup.status,
    if (genres.isNotEmpty) FilterGroup.genres,
    if (categories.isNotEmpty) FilterGroup.categories,
  ];

  FilterSelection copyWith({
    Set<int>? genres,
    Set<int>? categories,
    String? language,
    String? country,
    String? storyType,
    String? status,
  }) => FilterSelection(
    genres: genres ?? this.genres,
    categories: categories ?? this.categories,
    language: language ?? this.language,
    country: country ?? this.country,
    storyType: storyType ?? this.storyType,
    status: status ?? this.status,
  );

  FilterSelection clearGroup(FilterGroup group) => switch (group) {
    FilterGroup.language => copyWith(language: 'all'),
    FilterGroup.country => copyWith(country: 'all'),
    FilterGroup.storyType => copyWith(storyType: 'all'),
    FilterGroup.status => copyWith(status: 'all'),
    FilterGroup.genres => copyWith(genres: const {}),
    FilterGroup.categories => copyWith(categories: const {}),
  };

  CatalogueQuery applyTo(CatalogueQuery base) => base.copyWith(
    genreIds: {...genres},
    categoryIds: {...categories},
    language: language,
    country: country,
    storyType: storyType,
    status: status,
  );
}

final class RemovalSuggestion {
  const RemovalSuggestion({required this.group, required this.total});

  final FilterGroup group;
  final int total;
}

/// Given a map of `filter group -> matching story count if that group were
/// removed`, picks the group that yields the largest positive total. Returns
/// `null` when every candidate yields 0 or fewer stories.
RemovalSuggestion? pickRemovalSuggestion(Map<FilterGroup, int> totals) {
  RemovalSuggestion? best;
  for (final entry in totals.entries) {
    if (entry.value <= 0) continue;
    if (best == null || entry.value > best.total) {
      best = RemovalSuggestion(group: entry.key, total: entry.value);
    }
  }
  return best;
}
