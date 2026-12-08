import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:worldstories_mobile/core/api_exception.dart';
import 'package:worldstories_mobile/core/app_theme.dart';
import 'package:worldstories_mobile/features/home/data/home_repository.dart';
import 'package:worldstories_mobile/features/library/data/gamification_repository.dart';
import 'package:worldstories_mobile/features/library/data/library_repository.dart';
import 'package:worldstories_mobile/features/library/presentation/library_screen.dart';
import 'package:worldstories_mobile/features/library/presentation/stats_screen.dart';

LibraryItem _item({
  required String title,
  required String slug,
  String? author,
  Map<String, dynamic> raw = const {},
}) => LibraryItem(
  story: StorySummary(title: title, slug: slug, author: author),
  raw: raw,
);

LibraryPage _page(List<LibraryItem> items) =>
    LibraryPage(items: items, page: 1, pages: 1);

Widget _buildTestApp({
  required Future<LibraryPage> Function(String endpoint) fetchPage,
  List<StorySummary> recommendations = const [],
  ReadingStreak? streak = const ReadingStreak(
    currentStreak: 5,
    longestStreak: 12,
  ),
  WeeklyRecap? weekly = const WeeklyRecap(
    storiesCompleted: 2,
    minutesRead: 85,
    countriesExplored: 3,
    journeysCompleted: 0,
    currentStreak: 5,
    favouriteGenre: 'Folklore',
    hasActivity: true,
  ),
}) => ProviderScope(
  retry: (_, _) => null,
  overrides: [
    libraryPageProvider.overrideWith((ref, endpoint) => fetchPage(endpoint)),
    recommendationsProvider.overrideWith((ref) async => recommendations),
    readingStreakProvider.overrideWith((ref) async {
      if (streak == null) throw const RequestException('No streak');
      return streak;
    }),
    weeklyRecapProvider.overrideWith((ref) async {
      if (weekly == null) throw const RequestException('No weekly');
      return weekly;
    }),
  ],
  child: MaterialApp(theme: AppTheme.light, home: const LibraryScreen()),
);

void main() {
  testWidgets('In progress shows hero card and Keep going item cards', (
    tester,
  ) async {
    await tester.pumpWidget(
      _buildTestApp(
        fetchPage: (endpoint) async {
          switch (endpoint) {
            case 'continue-reading':
              return _page([
                _item(
                  title: 'The Midnight Silk',
                  slug: 'midnight-silk',
                  author: 'A. Sharma',
                  raw: {
                    'overall_progress': 0.42,
                    'remaining_minutes': 77,
                    'chapter_title': 'Chapter 4',
                    'updated_at': '2026-12-08T10:00:00Z',
                  },
                ),
              ]);
            case 'continue-listening':
              return _page([
                _item(
                  title: 'Voices of the Steppe',
                  slug: 'voices-of-the-steppe',
                  author: 'B. Tseren',
                  raw: {
                    'overall_progress': 0.65,
                    'remaining_minutes': 45,
                    'audio_title': 'Part 2',
                    'updated_at': '2026-12-07T08:00:00Z',
                  },
                ),
              ]);
            default:
              return _page(const []);
          }
        },
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text('My Library'), findsOneWidget);
    expect(find.text('5-day streak'), findsOneWidget);
    expect(find.text('1 h 25 m this week'), findsOneWidget);
    expect(find.text('Passport'), findsOneWidget);

    expect(find.text('Pick up where you left off'), findsOneWidget);
    expect(find.text('The Midnight Silk'), findsWidgets);
    expect(find.text('42% read'), findsOneWidget);
    expect(find.text('1 h 17 m left'), findsOneWidget);
    expect(find.text('Continue reading'), findsOneWidget);

    expect(find.text('Keep going'), findsOneWidget);
    expect(find.text('Voices of the Steppe'), findsWidgets);
    expect(find.text('45 m left'), findsOneWidget);
  });

  testWidgets('Switching to Finished shows check badges on completed stories', (
    tester,
  ) async {
    await tester.pumpWidget(
      _buildTestApp(
        fetchPage: (endpoint) async {
          if (endpoint == 'completed-reading') {
            return _page([
              _item(title: 'The Crane Wife', slug: 'crane-wife'),
              _item(title: 'Anansi and the Sky', slug: 'anansi-sky'),
            ]);
          }
          return _page(const []);
        },
      ),
    );
    await tester.pumpAndSettle();

    await tester.tap(find.text('Finished'));
    await tester.pumpAndSettle();

    expect(find.text('The Crane Wife'), findsWidgets);
    expect(find.text('Anansi and the Sky'), findsWidgets);
    expect(find.byIcon(Icons.check_rounded), findsNWidgets(2));
  });

  testWidgets('Empty state appears when all in-progress lists are empty', (
    tester,
  ) async {
    await tester.pumpWidget(
      _buildTestApp(
        fetchPage: (_) async => _page(const []),
        streak: null,
        weekly: null,
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text('Nothing in progress yet'), findsOneWidget);
    expect(find.text('Browse stories'), findsOneWidget);
    expect(find.textContaining('streak'), findsNothing);
    expect(find.textContaining('this week'), findsNothing);
    expect(find.text('Passport'), findsOneWidget);
  });

  testWidgets('Error shows Retry button that refetches', (tester) async {
    var attempts = 0;
    var shouldFail = true;

    await tester.pumpWidget(
      _buildTestApp(
        fetchPage: (endpoint) async {
          if (endpoint == 'continue-reading') {
            attempts++;
          }
          if (shouldFail) {
            throw const RequestException('Network unavailable');
          }
          if (endpoint == 'continue-reading') {
            return _page([
              _item(
                title: 'Recovered Tale',
                slug: 'recovered-tale',
                raw: {'overall_progress': 0.5, 'remaining_minutes': 30},
              ),
            ]);
          }
          return _page(const []);
        },
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text('Something went wrong'), findsOneWidget);
    expect(find.text('Retry'), findsOneWidget);
    expect(attempts, 1);

    shouldFail = false;
    await tester.tap(find.text('Retry'));
    await tester.pumpAndSettle();

    expect(attempts, 2);
    expect(find.text('Pick up where you left off'), findsOneWidget);
    expect(find.text('Recovered Tale'), findsWidgets);
  });
}
