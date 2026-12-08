import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'package:worldstories_mobile/core/app_theme.dart';
import 'package:worldstories_mobile/features/home/data/home_repository.dart';
import 'package:worldstories_mobile/features/search/data/search_repository.dart';
import 'package:worldstories_mobile/features/search/presentation/search_screen.dart';
import 'package:worldstories_mobile/features/search/presentation/widgets/search_logic.dart';

SearchResults _emptyResults() => const SearchResults(
  titles: SearchPage(results: [], page: 1, pages: 1),
  authors: SearchPage(results: [], page: 1, pages: 1),
  chapters: SearchPage(results: [], page: 1, pages: 1),
);

SearchResults _singleTitleResult(String title) => SearchResults(
  titles: SearchPage(
    results: [StorySummary(title: title, slug: 'story-slug', author: 'Author')],
    page: 1,
    pages: 1,
  ),
  authors: const SearchPage(results: [], page: 1, pages: 1),
  chapters: const SearchPage(results: [], page: 1, pages: 1),
);

void main() {
  setUp(() {
    SharedPreferences.setMockInitialValues({});
  });

  group('buildHighlightedText', () {
    bool isHighlighted(TextSpan span) =>
        span.style?.backgroundColor == SearchPalette.highlightBg &&
        span.style?.color == SearchPalette.highlightText;

    test('highlights match at start', () {
      final spans = buildHighlightedText('Dracula Returns', 'Dracula');
      expect(spans.map((s) => s.text).toList(), ['Dracula', ' Returns']);
      expect(isHighlighted(spans[0]), isTrue);
      expect(isHighlighted(spans[1]), isFalse);
    });

    test('highlights match in middle', () {
      final spans = buildHighlightedText('The Count Dracula Story', 'Dracula');
      expect(spans.map((s) => s.text).toList(), [
        'The Count ',
        'Dracula',
        ' Story',
      ]);
      expect(isHighlighted(spans[0]), isFalse);
      expect(isHighlighted(spans[1]), isTrue);
      expect(isHighlighted(spans[2]), isFalse);
    });

    test('highlights multiple query words', () {
      final spans = buildHighlightedText(
        'Sherlock Holmes in London',
        'london sherlock',
      );
      expect(spans.map((s) => s.text).toList(), [
        'Sherlock',
        ' Holmes in ',
        'London',
      ]);
      expect(isHighlighted(spans[0]), isTrue);
      expect(isHighlighted(spans[1]), isFalse);
      expect(isHighlighted(spans[2]), isTrue);
    });

    test('returns single unhighlighted span when no match', () {
      final spans = buildHighlightedText('A Christmas Carol', 'dracula');
      expect(spans.length, 1);
      expect(spans.first.text, 'A Christmas Carol');
      expect(isHighlighted(spans.first), isFalse);
    });

    test('matches case-insensitively', () {
      final spans = buildHighlightedText('GOTHIC Tales', 'gothic');
      expect(spans.map((s) => s.text).toList(), ['GOTHIC', ' Tales']);
      expect(isHighlighted(spans[0]), isTrue);
    });
  });

  group('RecentSearchesStore', () {
    test(
      'adds, de-duplicates case-insensitively, caps at 8, and clears',
      () async {
        const store = RecentSearchesStore();

        for (var i = 1; i <= 10; i++) {
          await store.add('Query $i');
        }
        var list = await store.load();
        expect(list.length, 8);
        expect(list.first, 'Query 10');
        expect(list.last, 'Query 3');

        list = await store.add('query 5');
        expect(list.length, 8);
        expect(list.first, 'query 5');
        expect(list.where((item) => item.toLowerCase() == 'query 5').length, 1);

        list = await store.clear();
        expect(list, isEmpty);
        expect(await store.load(), isEmpty);
      },
    );
  });

  group('SearchScreen widget behaviour', () {
    testWidgets('debounces rapid typing and searches once after 350ms', (
      tester,
    ) async {
      final calledQueries = <String>[];

      await tester.pumpWidget(
        ProviderScope(
          overrides: [
            searchFetcherProvider.overrideWithValue((
              query, {
              required int titlePage,
              required int authorPage,
              required int chapterPage,
            }) async {
              calledQueries.add(query);
              return _singleTitleResult('Dracula');
            }),
          ],
          child: MaterialApp(theme: AppTheme.light, home: const SearchScreen()),
        ),
      );
      await tester.pumpAndSettle();

      final field = find.byType(TextField);
      await tester.enterText(field, 'Dr');
      await tester.pump(const Duration(milliseconds: 100));
      await tester.enterText(field, 'Drac');
      await tester.pump(const Duration(milliseconds: 100));
      await tester.enterText(field, 'Dracula');
      await tester.pump(const Duration(milliseconds: 200));

      expect(calledQueries, isEmpty);

      await tester.pump(const Duration(milliseconds: 200));
      await tester.pumpAndSettle();

      expect(calledQueries, ['Dracula']);
      expect(find.text('Titles 1'), findsOneWidget);
      expect(find.text('1 titles for “Dracula”'), findsOneWidget);
    });

    testWidgets('no-results state shows Did you mean, Try instead, and CTA', (
      tester,
    ) async {
      await tester.pumpWidget(
        ProviderScope(
          overrides: [
            searchFetcherProvider.overrideWithValue(
              (
                query, {
                required int titlePage,
                required int authorPage,
                required int chapterPage,
              }) async => _emptyResults(),
            ),
          ],
          child: MaterialApp(theme: AppTheme.light, home: const SearchScreen()),
        ),
      );
      await tester.pumpAndSettle();

      await tester.enterText(find.byType(TextField), 'Dracla');
      await tester.testTextInput.receiveAction(TextInputAction.search);
      await tester.pumpAndSettle();

      expect(find.text('No results for “Dracla”'), findsOneWidget);
      expect(
        find.text('Check the spelling or try a shorter word.'),
        findsOneWidget,
      );
      expect(find.text('Did you mean'), findsOneWidget);
      expect(find.text('Dracula'), findsWidgets);
      expect(find.text('Try instead'), findsOneWidget);
      expect(find.text('Browse all stories'), findsOneWidget);
    });
  });
}
