import 'package:flutter/material.dart';

import '../../data/gamification_repository.dart';

abstract final class PassportPalette {
  static const headerBg = Color(0xFFFFF1F3);
  static const headerBorder = Color(0x38ED405A);
  static const buttonFill = Color(0xFFD92F4C);
  static const muted = Color(0xFF5B6270);
  static const cardBorder = Color(0xFFECECEF);

  static const ringAccent = Color(0xFFFF7A8E);
  static const stampPinkFill = Color(0xFFFDE3E7);
  static const stampPinkText = Color(0xFF9F1239);
  static const dashedGrey = Color(0xFFC9CCD3);

  static const gold = Color(0xFFB45309);
  static const goldFill = Color(0xFFFEF3C7);
  static const completedGreen = Color(0xFF15803D);

  static const heroGradient = <Color>[
    Color(0xFF1A212D),
    Color(0xFF1D283A),
    Color(0xFF35202D),
  ];
}

enum PassportFilter {
  all('All'),
  explored('Explored'),
  almostThere('Almost there'),
  notStarted('Not started');

  const PassportFilter(this.label);
  final String label;
}

enum PassportSort {
  mostCompleted('Most completed'),
  mostStories('Most stories'),
  aToZ('A to Z');

  const PassportSort(this.label);
  final String label;
}

enum StampState { notStarted, stamped, completed }

final class PassportRank {
  const PassportRank({
    required this.name,
    required this.nextRankName,
    required this.countriesNeeded,
  });

  final String name;
  final String? nextRankName;
  final int countriesNeeded;

  String get hintText {
    if (nextRankName == null || countriesNeeded <= 0) {
      return 'Top rank reached';
    }
    final noun = countriesNeeded == 1 ? 'country' : 'countries';
    return '$countriesNeeded more $noun to reach $nextRankName';
  }
}

/// Computes the reader's passport rank and how many more countries are needed
/// for the next rank tier:
/// 0 Newcomer, 1–4 Wanderer, 5–11 Explorer, 12–19 Globetrotter, 20+ World Reader.
PassportRank rankFor(int explored) {
  final count = explored < 0 ? 0 : explored;
  if (count == 0) {
    return const PassportRank(
      name: 'Newcomer',
      nextRankName: 'Wanderer',
      countriesNeeded: 1,
    );
  }
  if (count <= 4) {
    return PassportRank(
      name: 'Wanderer',
      nextRankName: 'Explorer',
      countriesNeeded: 5 - count,
    );
  }
  if (count <= 11) {
    return PassportRank(
      name: 'Explorer',
      nextRankName: 'Globetrotter',
      countriesNeeded: 12 - count,
    );
  }
  if (count <= 19) {
    return PassportRank(
      name: 'Globetrotter',
      nextRankName: 'World Reader',
      countriesNeeded: 20 - count,
    );
  }
  return const PassportRank(
    name: 'World Reader',
    nextRankName: null,
    countriesNeeded: 0,
  );
}

bool isCountryCompleted(PassportCountry country) =>
    country.storiesAvailable > 0 &&
    country.storiesCompleted >= country.storiesAvailable;

bool isCountryAlmostThere(PassportCountry country) {
  if (country.storiesAvailable <= 0) return false;
  if (isCountryCompleted(country)) return false;
  if (!country.explored && country.storiesCompleted <= 0) return false;
  return (country.storiesCompleted / country.storiesAvailable) >= 0.7;
}

StampState stampStateFor(PassportCountry country) {
  if (isCountryCompleted(country)) return StampState.completed;
  if (country.storiesCompleted > 0 || country.explored) {
    return StampState.stamped;
  }
  return StampState.notStarted;
}

int completedCountriesCount(List<PassportCountry> countries) =>
    countries.where(isCountryCompleted).length;

/// Returns a two-letter uppercase country code, preferring the ISO code from
/// the API and falling back to the first two letters of the country name.
String countryBadgeCode(PassportCountry country) {
  final rawCode = country.code.trim().toUpperCase();
  if (rawCode.length == 2 && RegExp(r'^[A-Z]{2}$').hasMatch(rawCode)) {
    return rawCode;
  }
  final letters = country.name
      .replaceAll(RegExp(r'[^A-Za-z]'), '')
      .toUpperCase();
  if (letters.length >= 2) return letters.substring(0, 2);
  if (letters.isNotEmpty) return letters;
  return rawCode.isNotEmpty
      ? rawCode.substring(0, rawCode.length.clamp(0, 2))
      : '--';
}

List<PassportCountry> filterAndSortCountries(
  List<PassportCountry> countries, {
  required PassportFilter filter,
  required PassportSort sort,
  String query = '',
}) {
  final trimmed = query.trim().toLowerCase();

  final filtered = [
    for (final country in countries)
      if (_matchesFilter(country, filter) &&
          (trimmed.isEmpty || country.name.toLowerCase().contains(trimmed)))
        country,
  ];

  filtered.sort((a, b) {
    switch (sort) {
      case PassportSort.mostCompleted:
        final cmp = b.storiesCompleted.compareTo(a.storiesCompleted);
        if (cmp != 0) return cmp;
        final availCmp = b.storiesAvailable.compareTo(a.storiesAvailable);
        if (availCmp != 0) return availCmp;
        return a.name.toLowerCase().compareTo(b.name.toLowerCase());
      case PassportSort.mostStories:
        final cmp = b.storiesAvailable.compareTo(a.storiesAvailable);
        if (cmp != 0) return cmp;
        final doneCmp = b.storiesCompleted.compareTo(a.storiesCompleted);
        if (doneCmp != 0) return doneCmp;
        return a.name.toLowerCase().compareTo(b.name.toLowerCase());
      case PassportSort.aToZ:
        return a.name.toLowerCase().compareTo(b.name.toLowerCase());
    }
  });

  return filtered;
}

bool _matchesFilter(PassportCountry country, PassportFilter filter) =>
    switch (filter) {
      PassportFilter.all => true,
      PassportFilter.explored =>
        country.storiesCompleted > 0 || country.explored,
      PassportFilter.almostThere => isCountryAlmostThere(country),
      PassportFilter.notStarted =>
        country.storiesCompleted == 0 && !country.explored,
    };

final class PassportMilestone {
  const PassportMilestone({
    required this.id,
    required this.label,
    required this.badgeText,
    required this.earned,
    this.isCheckBadge = false,
  });

  final String id;
  final String label;
  final String badgeText;
  final bool earned;
  final bool isCheckBadge;
}

List<PassportMilestone> computeMilestones(PassportSummary summary) {
  final countriesCompleted = completedCountriesCount(summary.countries);
  return [
    PassportMilestone(
      id: 'countries_5',
      label: '5 countries explored',
      badgeText: '5',
      earned: summary.countriesExplored >= 5,
    ),
    PassportMilestone(
      id: 'countries_10',
      label: '10 countries explored',
      badgeText: '10',
      earned: summary.countriesExplored >= 10,
    ),
    PassportMilestone(
      id: 'countries_20',
      label: '20 countries explored',
      badgeText: '20',
      earned: summary.countriesExplored >= 20,
    ),
    PassportMilestone(
      id: 'first_country_completed',
      label: 'First country completed',
      badgeText: '1',
      earned: countriesCompleted >= 1,
      isCheckBadge: true,
    ),
    PassportMilestone(
      id: 'stories_25',
      label: '25 stories finished',
      badgeText: '25',
      earned: summary.storiesCompleted >= 25,
    ),
    PassportMilestone(
      id: 'stories_50',
      label: '50 stories finished',
      badgeText: '50',
      earned: summary.storiesCompleted >= 50,
    ),
  ];
}
