import 'package:flutter/material.dart';

import '../../../../core/format_icons.dart';
import '../../data/library_repository.dart';

enum LibrarySection {
  inProgress('In progress'),
  finished('Finished'),
  favorites('Favorites'),
  forYou('For You');

  const LibrarySection(this.label);
  final String label;
}

enum InProgressFilter {
  all('All'),
  reading('Reading'),
  listening('Listening'),
  watching('Watching');

  const InProgressFilter(this.label);
  final String label;
}

enum FinishedTab {
  completed('Completed'),
  history('History');

  const FinishedTab(this.label);
  final String label;
}

enum FavoritesTab {
  favorites('Favorites'),
  reviews('Reviews');

  const FavoritesTab(this.label);
  final String label;
}

enum InProgressKind {
  reading(
    label: 'Reading',
    progressVerb: 'read',
    ctaLabel: 'Continue reading',
    icon: FormatIcons.read,
    color: LibraryPalette.readColor,
  ),
  listening(
    label: 'Listening',
    progressVerb: 'listened',
    ctaLabel: 'Continue listening',
    icon: FormatIcons.listen,
    color: LibraryPalette.listenColor,
  ),
  watching(
    label: 'Watching',
    progressVerb: 'watched',
    ctaLabel: 'Continue watching',
    icon: FormatIcons.watch,
    color: LibraryPalette.watchColor,
  );

  const InProgressKind({
    required this.label,
    required this.progressVerb,
    required this.ctaLabel,
    required this.icon,
    required this.color,
  });

  final String label;
  final String progressVerb;
  final String ctaLabel;
  final IconData icon;
  final Color color;
}

final class InProgressEntry {
  const InProgressEntry({required this.item, required this.kind});

  final LibraryItem item;
  final InProgressKind kind;

  String? get detail {
    switch (kind) {
      case InProgressKind.reading:
        return item.chapterTitle ?? item.edition;
      case InProgressKind.listening:
        return item.audioTitle ?? item.edition;
      case InProgressKind.watching:
        return item.videoTitle ?? item.edition;
    }
  }
}

abstract final class LibraryPalette {
  static const headerBg = Color(0xFFFFF1F3);
  static const headerBorder = Color(0x38ED405A);
  static const buttonFill = Color(0xFFD92F4C);
  static const muted = Color(0xFF5B6270);
  static const completedGreen = Color(0xFF15803D);

  static const readColor = Color(0xFFD92F4C);
  static const listenColor = Color(0xFF7C3AED);
  static const watchColor = Color(0xFFC2410C);
  static const readAlongColor = Color(0xFF0F766E);

  static const heroGradient = <Color>[
    Color(0xFF1A212D),
    Color(0xFF1D283A),
    Color(0xFF35202D),
  ];

  static const bottomNavClearance = 96.0;
}

/// Formats a duration in minutes as "1 h 17 m", "2 h", or "45 m".
/// Never outputs raw minute totals like "929 min".
String formatDurationMinutes(int minutes) {
  if (minutes <= 0) return '< 1 m';
  final hours = minutes ~/ 60;
  final mins = minutes % 60;
  if (hours > 0 && mins > 0) return '$hours h $mins m';
  if (hours > 0) return '$hours h';
  return '$mins m';
}

String formatTimeLeft(int minutes) => '${formatDurationMinutes(minutes)} left';

String formatWeeklyTime(int minutes) =>
    '${formatDurationMinutes(minutes)} this week';

bool matchesSearchQuery(String title, String query) {
  final trimmed = query.trim().toLowerCase();
  if (trimmed.isEmpty) return true;
  return title.toLowerCase().contains(trimmed);
}
