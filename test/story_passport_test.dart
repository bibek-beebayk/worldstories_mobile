import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'package:worldstories_mobile/core/api_exception.dart';
import 'package:worldstories_mobile/core/app_theme.dart';
import 'package:worldstories_mobile/features/library/data/gamification_repository.dart';
import 'package:worldstories_mobile/features/library/presentation/passport/passport_logic.dart';
import 'package:worldstories_mobile/features/library/presentation/passport_screen.dart';

PassportCountry _country({
  required String code,
  required String name,
  required int completed,
  required int available,
  bool? explored,
}) => PassportCountry(
  code: code,
  name: name,
  storiesAvailable: available,
  storiesCompleted: completed,
  explored: explored ?? completed > 0,
);

void main() {
  setUp(() {
    SharedPreferences.setMockInitialValues({});
  });

  group('rankFor boundaries', () {
    test('maps 0, 1, 4, 5, 11, 12, 19, 20 to exact ranks and targets', () {
      final r0 = rankFor(0);
      expect(r0.name, 'Newcomer');
      expect(r0.nextRankName, 'Wanderer');
      expect(r0.countriesNeeded, 1);

      final r1 = rankFor(1);
      expect(r1.name, 'Wanderer');
      expect(r1.nextRankName, 'Explorer');
      expect(r1.countriesNeeded, 4);

      final r4 = rankFor(4);
      expect(r4.name, 'Wanderer');
      expect(r4.nextRankName, 'Explorer');
      expect(r4.countriesNeeded, 1);

      final r5 = rankFor(5);
      expect(r5.name, 'Explorer');
      expect(r5.nextRankName, 'Globetrotter');
      expect(r5.countriesNeeded, 7);

      final r11 = rankFor(11);
      expect(r11.name, 'Explorer');
      expect(r11.nextRankName, 'Globetrotter');
      expect(r11.countriesNeeded, 1);

      final r12 = rankFor(12);
      expect(r12.name, 'Globetrotter');
      expect(r12.nextRankName, 'World Reader');
      expect(r12.countriesNeeded, 8);

      final r19 = rankFor(19);
      expect(r19.name, 'Globetrotter');
      expect(r19.nextRankName, 'World Reader');
      expect(r19.countriesNeeded, 1);

      final r20 = rankFor(20);
      expect(r20.name, 'World Reader');
      expect(r20.nextRankName, isNull);
      expect(r20.countriesNeeded, 0);
    });
  });

  group('Almost there filter', () {
    test('excludes 69%, includes 70%, and excludes complete countries', () {
      final countries = [
        _country(code: 'FR', name: 'France', completed: 69, available: 100),
        _country(code: 'DE', name: 'Germany', completed: 70, available: 100),
        _country(code: 'JP', name: 'Japan', completed: 100, available: 100),
        _country(code: 'NP', name: 'Nepal', completed: 0, available: 10),
      ];

      final result = filterAndSortCountries(
        countries,
        filter: PassportFilter.almostThere,
        sort: PassportSort.mostCompleted,
      );

      expect(result.map((c) => c.code).toList(), ['DE']);
    });
  });

  group('Sorting', () {
    test('sorts by most completed descending', () {
      final countries = [
        _country(code: 'NP', name: 'Nepal', completed: 2, available: 10),
        _country(code: 'IN', name: 'India', completed: 9, available: 20),
        _country(code: 'DE', name: 'Germany', completed: 5, available: 8),
      ];

      final result = filterAndSortCountries(
        countries,
        filter: PassportFilter.all,
        sort: PassportSort.mostCompleted,
      );

      expect(result.map((c) => c.code).toList(), ['IN', 'DE', 'NP']);
    });
  });

  group('Milestones', () {
    test('computes earned flags for countries, completion, and stories', () {
      final partial = computeMilestones(
        PassportSummary(
          countriesExplored: 10,
          countriesAvailable: 22,
          storiesCompleted: 25,
          countries: [
            _country(code: 'JP', name: 'Japan', completed: 8, available: 8),
            _country(code: 'FR', name: 'France', completed: 4, available: 10),
          ],
        ),
      );

      final byId = {for (final m in partial) m.id: m.earned};
      expect(byId['countries_5'], isTrue);
      expect(byId['countries_10'], isTrue);
      expect(byId['countries_20'], isFalse);
      expect(byId['first_country_completed'], isTrue);
      expect(byId['stories_25'], isTrue);
      expect(byId['stories_50'], isFalse);

      final empty = computeMilestones(
        PassportSummary(
          countriesExplored: 0,
          countriesAvailable: 22,
          storiesCompleted: 0,
          countries: [
            _country(code: 'FR', name: 'France', completed: 0, available: 10),
          ],
        ),
      );
      expect(empty.every((m) => !m.earned), isTrue);
    });
  });

  group('PassportScreen widget states', () {
    testWidgets('empty state shows empty hero and Countries to explore list', (
      tester,
    ) async {
      await tester.pumpWidget(
        ProviderScope(
          retry: (_, _) => null,
          overrides: [
            passportProvider.overrideWith(
              (ref) async => PassportSummary(
                countriesExplored: 0,
                countriesAvailable: 22,
                storiesCompleted: 0,
                countries: [
                  _country(
                    code: 'JP',
                    name: 'Japan',
                    completed: 0,
                    available: 12,
                  ),
                  _country(
                    code: 'NP',
                    name: 'Nepal',
                    completed: 0,
                    available: 8,
                  ),
                ],
              ),
            ),
          ],
          child: MaterialApp(
            theme: AppTheme.light,
            home: const PassportScreen(),
          ),
        ),
      );
      await tester.pumpAndSettle();

      expect(find.text('Story Passport'), findsOneWidget);
      expect(find.text('Your passport is empty'), findsOneWidget);
      expect(
        find.text('Finish a story to earn your first country stamp.'),
        findsOneWidget,
      );
      expect(find.text('Browse stories'), findsOneWidget);
      expect(find.text('Countries to explore'), findsOneWidget);
      expect(find.text('Japan'), findsOneWidget);
      expect(find.text('0/12 stories'), findsOneWidget);
    });

    testWidgets('error state shows Retry button that refetches passport', (
      tester,
    ) async {
      var attempts = 0;
      var shouldFail = true;

      await tester.pumpWidget(
        ProviderScope(
          retry: (_, _) => null,
          overrides: [
            passportProvider.overrideWith((ref) async {
              attempts++;
              if (shouldFail) {
                throw const RequestException('Offline');
              }
              return PassportSummary(
                countriesExplored: 5,
                countriesAvailable: 22,
                storiesCompleted: 14,
                countries: [
                  _country(
                    code: 'DE',
                    name: 'Germany',
                    completed: 6,
                    available: 21,
                  ),
                ],
              );
            }),
          ],
          child: MaterialApp(
            theme: AppTheme.light,
            home: const PassportScreen(),
          ),
        ),
      );
      await tester.pumpAndSettle();

      expect(find.text('Could not load Story Passport'), findsOneWidget);
      expect(find.text('Retry'), findsOneWidget);
      expect(attempts, 1);

      shouldFail = false;
      await tester.tap(find.text('Retry'));
      await tester.pumpAndSettle();

      expect(attempts, 2);
      expect(find.text('Explorer'), findsOneWidget);
      expect(find.text('Germany'), findsOneWidget);
    });
  });
}
