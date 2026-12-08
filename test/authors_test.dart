import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:worldstories_mobile/core/app_theme.dart';
import 'package:worldstories_mobile/features/authors/data/authors_repository.dart';
import 'package:worldstories_mobile/features/authors/presentation/authors_providers.dart';
import 'package:worldstories_mobile/features/authors/presentation/authors_screen.dart';

void main() {
  group('Author models defensive parsing', () {
    test('parses full AuthorDetail and AuthorsPage payload', () {
      final detail = AuthorDetail.fromJson({
        'id': 42,
        'slug': 'edgar-allan-poe',
        'name': 'Edgar Allan Poe',
        'sort_name': 'Poe, Edgar Allan',
        'bio': 'Master of macabre tales.',
        'image': 'https://example.com/poe.jpg',
        'years_label': '1809–1849',
        'country': 'US',
        'country_label': 'United States',
        'era': '1800s',
        'known_for': 'Gothic fiction',
        'is_traditional': false,
        'stories_count': 12,
        'formats': {'audio': true, 'video': false, 'read_along': true},
        'stories': [
          {
            'title': 'The Raven',
            'slug': 'the-raven',
            'rating': 4.8,
            'has_audio': true,
            'has_video': true,
            'has_read_along': true,
            'reading_time_minutes': 9,
          },
        ],
      });

      expect(detail.author.id, 42);
      expect(detail.author.slug, 'edgar-allan-poe');
      expect(detail.author.name, 'Edgar Allan Poe');
      expect(detail.author.sortName, 'Poe, Edgar Allan');
      expect(detail.author.countryLabel, 'United States');
      expect(detail.author.storiesCount, 12);
      expect(detail.author.hasAudio, isTrue);
      expect(detail.author.hasVideo, isFalse);
      expect(detail.author.hasReadAlong, isTrue);
      expect(detail.stories.length, 1);
      expect(detail.audiobooksCount, 1);
      expect(detail.videosCount, 1);

      final page = AuthorsPage.fromJson({
        'count': 50,
        'next': 'https://api.example.com/authors/?page=2',
        'previous': null,
        'results': [
          {'id': 1, 'slug': 'mary-shelley', 'name': 'Mary Shelley'},
        ],
      }, requestedPage: 1);
      expect(page.totalCount, 50);
      expect(page.hasNext, isTrue);
      expect(page.pages, 3);
      expect(page.results.single.name, 'Mary Shelley');
    });

    test('parses empty/missing keys without throwing', () {
      final summary = AuthorSummary.fromJson(const {});
      expect(summary.id, 0);
      expect(summary.name, 'Unknown author');
      expect(summary.storiesCount, 0);
      expect(summary.hasAudio, isFalse);

      final detail = AuthorDetail.fromJson(const {});
      expect(detail.stories, isEmpty);
      expect(detail.audiobooksCount, 0);

      final page = AuthorsPage.fromJson(const {});
      expect(page.results, isEmpty);
      expect(page.pages, 1);
      expect(page.hasNext, isFalse);
    });

    test('parses AuthorsOverview with full and empty payloads', () {
      final overview = AuthorsOverview.fromJson({
        'featured': [
          {
            'id': 7,
            'slug': 'jane-austen',
            'name': 'Jane Austen',
            'stories_count': 6,
          },
        ],
        'letters': ['A', 'B', 'P'],
        'countries': [
          {'country': 'GB', 'label': 'United Kingdom', 'count': 18},
        ],
        'eras': [
          {'era': '1800s', 'count': 24},
        ],
        'traditional_count': 41,
      });

      expect(overview.featured.length, 1);
      expect(overview.letters, ['A', 'B', 'P']);
      expect(overview.countries.single.label, 'United Kingdom');
      expect(overview.eras.single.label, '1800s');
      expect(overview.traditionalCount, 41);

      final empty = AuthorsOverview.fromJson(const {});
      expect(empty.featured, isEmpty);
      expect(empty.letters, isEmpty);
      expect(empty.traditionalCount, 0);
    });
  });

  group('AuthorsQuery equality', () {
    test('equal queries have equal == and hashCode', () {
      const a = AuthorsQuery(
        q: 'poe',
        letter: 'P',
        country: 'US',
        era: '1800s',
        sort: 'titles',
        page: 2,
      );
      const b = AuthorsQuery(
        q: 'poe',
        letter: 'P',
        country: 'US',
        era: '1800s',
        sort: 'titles',
        page: 2,
      );
      final c = a.copyWith(page: 3);

      expect(a, equals(b));
      expect(a.hashCode, equals(b.hashCode));
      expect(a == c, isFalse);
      expect(a.toParameters(), {
        'q': 'poe',
        'letter': 'P',
        'country': 'US',
        'era': '1800s',
        'sort': 'titles',
        'page': 2,
      });
    });
  });

  group('Letter grouping and initials', () {
    test('groups authors by sortName or name initial', () {
      const authors = [
        AuthorSummary(
          id: 1,
          slug: 'austen',
          name: 'Jane Austen',
          sortName: 'Austen, Jane',
        ),
        AuthorSummary(id: 2, slug: 'aesop', name: 'Aesop'),
        AuthorSummary(
          id: 3,
          slug: 'poe',
          name: 'Edgar Allan Poe',
          sortName: 'Poe, Edgar Allan',
        ),
      ];

      final groups = groupAuthorsByLetter(authors);
      expect(groups.map((g) => g.letter).toList(), ['A', 'P']);
      expect(groups[0].authors.length, 2);
      expect(groups[1].authors.single.slug, 'poe');
    });

    test('generates initials cleanly', () {
      expect(authorAvatarInitials('Edgar Allan Poe'), 'EP');
      expect(authorAvatarInitials('Aesop'), 'AE');
      expect(authorAvatarInitials('   '), '?');
    });
  });

  group('AuthorsScreen widget state', () {
    testWidgets('empty directory shows No authors found with filter chips', (
      tester,
    ) async {
      await tester.pumpWidget(
        ProviderScope(
          retry: (_, _) => null,
          overrides: [
            authorsOverviewProvider.overrideWith(
              (ref) async => const AuthorsOverview(
                featured: [],
                letters: [],
                countries: [],
                eras: [],
                traditionalCount: 0,
              ),
            ),
            authorsDirectoryProvider.overrideWith(
              (ref, query) async => const AuthorsPage(
                results: [],
                page: 1,
                pages: 1,
                totalCount: 0,
              ),
            ),
          ],
          child: MaterialApp(
            theme: AppTheme.light,
            home: const AuthorsScreen(),
          ),
        ),
      );
      await tester.pumpAndSettle();

      expect(find.text('Authors'), findsOneWidget);
      expect(find.text('No authors found'), findsOneWidget);
      expect(find.text('By era'), findsOneWidget);
      expect(find.text('By country'), findsOneWidget);
    });
  });
}
