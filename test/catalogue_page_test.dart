import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:worldstories_mobile/core/app_theme.dart';
import 'package:worldstories_mobile/features/catalogue/data/catalogue_repository.dart';
import 'package:worldstories_mobile/features/catalogue/presentation/catalogue_screen.dart';
import 'package:worldstories_mobile/features/catalogue/presentation/filters/catalogue_filter_sheet.dart';
import 'package:worldstories_mobile/features/catalogue/presentation/filters/filter_selection.dart';

class _FakeCatalogueRepository implements CatalogueRepository {
  _FakeCatalogueRepository(this._onFetchFacets);

  final Future<CatalogueFilters> Function(CatalogueQuery query) _onFetchFacets;

  @override
  Future<CataloguePage> fetch(CatalogueQuery query) =>
      throw UnimplementedError();

  @override
  Future<CatalogueFilters> fetchFacets(CatalogueQuery query) =>
      _onFetchFacets(query);

  @override
  Future<CatalogueFilters> fetchFilters() =>
      _onFetchFacets(const CatalogueQuery());
}

void main() {
  test('parses custom nested catalogue pagination', () {
    final result = CataloguePage.fromJson({
      'pagination': {'count': 13, 'page': 2, 'pages': 2, 'size': 12},
      'results': [
        {'title': 'A story', 'slug': 'a-story'},
      ],
    });
    expect(result.page, 2);
    expect(result.pages, 2);
    expect(result.count, 13);
    expect(result.stories.single.slug, 'a-story');
  });

  test('only emits enabled catalogue filters', () {
    final params = const CatalogueQuery(
      search: 'raven',
      hasAudio: true,
      genreIds: {2, 4},
      categoryIds: {7},
      language: 'en',
      country: 'US',
      storyType: '3',
      status: 'completed',
    ).toParameters();
    expect(params['q'], 'raven');
    expect(params['has_audio'], isTrue);
    expect(params['genres'], '2,4');
    expect(params['categories'], '7');
    expect(params['country'], 'US');
    expect(params['story_type'], '3');
    expect(params['status'], 'completed');
    expect(params, isNot(contains('has_video')));
  });

  test('emits selected mood slugs', () {
    const query = CatalogueQuery(moodSlugs: {'cozy', 'hopeful'});

    expect(
      query.toParameters()['moods'],
      anyOf('cozy,hopeful', 'hopeful,cozy'),
    );
  });

  test(
    'builds filter options with counts, statuses, and total from facets',
    () {
      final filters = CatalogueFilters.fromFacets({
        'total': 42,
        'genres': [
          {'id': 3, 'slug': 'gothic', 'name': 'Gothic', 'count': 4},
        ],
        'categories': [
          {'id': 7, 'slug': 'novel', 'name': 'Novel', 'count': 9},
        ],
        'languages': [
          {'value': 'en', 'count': 40},
          {'value': 'xx', 'count': 1},
        ],
        'countries': [
          {'value': 'GB', 'label': 'United Kingdom', 'count': 12},
        ],
        'types': [
          {'id': 2, 'name': 'Short story', 'count': 20},
        ],
        'statuses': [
          {'value': 'completed', 'label': 'Completed', 'count': 30},
          {'value': 'ongoing', 'label': 'Ongoing', 'count': 12},
        ],
      });
      expect(filters.total, 42);
      expect(filters.genres.single.value, '3');
      expect(filters.genres.single.label, 'Gothic');
      expect(filters.genres.single.count, 4);
      expect(filters.categories.single.value, '7');
      expect(filters.categories.single.count, 9);
      expect(filters.languages.first.label, 'English');
      expect(filters.languages.first.count, 40);
      expect(filters.languages.last.label, 'XX');
      expect(filters.languages.last.count, 1);
      expect(filters.countries.single.value, 'GB');
      expect(filters.countries.single.label, 'United Kingdom');
      expect(filters.countries.single.count, 12);
      expect(filters.storyTypes.single.value, '2');
      expect(filters.storyTypes.single.count, 20);
      expect(filters.statuses.length, 2);
      expect(filters.statuses.first.value, 'completed');
      expect(filters.statuses.first.count, 30);
    },
  );

  test(
    'missing facet lists give empty options and zero total instead of throwing',
    () {
      final filters = CatalogueFilters.fromFacets({});
      expect(filters.total, 0);
      expect(filters.genres, isEmpty);
      expect(filters.categories, isEmpty);
      expect(filters.languages, isEmpty);
      expect(filters.countries, isEmpty);
      expect(filters.storyTypes, isEmpty);
      expect(filters.statuses, isEmpty);
    },
  );

  group('FilterSelection', () {
    test(
      'activeCount, isEmpty, copyWith, and applyTo preserve base mode/search',
      () {
        expect(FilterSelection.empty.isEmpty, isTrue);
        expect(FilterSelection.empty.activeCount, 0);

        final sel = FilterSelection.empty.copyWith(
          genres: {1, 2},
          categories: {5},
          language: 'en',
          country: 'NP',
          storyType: '3',
          status: 'completed',
        );
        expect(sel.isEmpty, isFalse);
        expect(sel.activeCount, 7);

        const base = CatalogueQuery(
          search: 'moon',
          hasAudio: true,
          moodSlugs: {'cozy'},
          sort: 'rating',
        );
        final applied = sel.applyTo(base);
        expect(applied.search, 'moon');
        expect(applied.hasAudio, isTrue);
        expect(applied.moodSlugs, {'cozy'});
        expect(applied.sort, 'rating');
        expect(applied.genreIds, {1, 2});
        expect(applied.categoryIds, {5});
        expect(applied.language, 'en');
        expect(applied.country, 'NP');
        expect(applied.storyType, '3');
        expect(applied.status, 'completed');
      },
    );
  });

  group('pickRemovalSuggestion', () {
    test('picks the filter group with the largest positive total', () {
      final result = pickRemovalSuggestion({
        FilterGroup.language: 0,
        FilterGroup.country: 5,
        FilterGroup.genres: 14,
        FilterGroup.status: 3,
      });
      expect(result, isNotNull);
      expect(result!.group, FilterGroup.genres);
      expect(result.total, 14);
    });

    test('returns null when every candidate yields zero', () {
      expect(
        pickRemovalSuggestion({
          FilterGroup.language: 0,
          FilterGroup.country: 0,
        }),
        isNull,
      );
      expect(pickRemovalSuggestion({}), isNull);
    });
  });

  testWidgets(
    'CatalogueFilterSheet shows live counts, disables on 0, and resets badge',
    (tester) async {
      final repo = _FakeCatalogueRepository((query) async {
        final isZero = query.language == 'ne' && query.storyType == '2';
        final total = isZero
            ? 0
            : query.language == 'ne'
            ? 5
            : 24;
        return CatalogueFilters(
          total: total,
          languages: const [
            FilterOption(value: 'en', label: 'English', count: 19),
            FilterOption(value: 'ne', label: 'Nepali', count: 5),
          ],
          countries: const [
            FilterOption(value: 'NP', label: 'Nepal', count: 5),
          ],
          storyTypes: const [
            FilterOption(value: '2', label: 'Short story', count: 10),
          ],
          statuses: const [
            FilterOption(value: 'completed', label: 'Completed', count: 18),
            FilterOption(value: 'ongoing', label: 'Ongoing', count: 6),
          ],
          genres: const [FilterOption(value: '3', label: 'Mystery', count: 8)],
          categories: const [
            FilterOption(value: '7', label: 'Classic', count: 4),
          ],
        );
      });

      await tester.pumpWidget(
        ProviderScope(
          overrides: [catalogueRepositoryProvider.overrideWithValue(repo)],
          child: MaterialApp(
            theme: AppTheme.light,
            home: const Scaffold(
              body: CatalogueFilterSheet(
                initial: FilterSelection.empty,
                baseQuery: CatalogueQuery(),
                debounceDuration: Duration(milliseconds: 250),
              ),
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();

      // Initial chips with counts and live button total.
      expect(find.text('Nepali (5)'), findsOneWidget);
      expect(find.text('Show 24 stories'), findsOneWidget);

      // Tap Nepali -> updates button after 250ms debounce.
      await tester.tap(find.text('Nepali (5)'));
      await tester.pump(const Duration(milliseconds: 260));
      await tester.pumpAndSettle();
      expect(find.text('Show 5 stories'), findsOneWidget);

      // Tap Short story -> zero total disables button and shows empty-state text.
      await tester.tap(find.text('Short story (10)'));
      await tester.pump(const Duration(milliseconds: 260));
      await tester.pumpAndSettle();
      expect(find.text('No stories match'), findsOneWidget);
      final button = tester.widget<FilledButton>(find.byType(FilledButton));
      expect(button.onPressed, isNull);

      // Tap Reset -> clears active filters and restores count.
      await tester.tap(find.text('Reset'));
      await tester.pump(const Duration(milliseconds: 260));
      await tester.pumpAndSettle();
      expect(find.text('Show 24 stories'), findsOneWidget);
    },
  );
}
