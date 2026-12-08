import 'dart:async';

import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';

abstract final class SearchPalette {
  static const headerBg = Color(0xFFFFF1F3);
  static const headerBorder = Color(0x38ED405A);
  static const buttonFill = Color(0xFFD92F4C);
  static const muted = Color(0xFF5B6270);
  static const highlightBg = Color(0xFFFDE3E7);
  static const highlightText = Color(0xFFC21F3C);
  static const ratingGold = Color(0xFFB45309);
  static const excerptBorder = Color(0xFFF3D5DA);
  static const avatarGradient = <Color>[Color(0xFF1A212D), Color(0xFF35202D)];
}

const popularSearchQueries = <String>[
  'Dracula',
  'Sherlock Holmes',
  'Christmas',
  'Gothic horror',
  'Folklore',
];

/// Formats a tab badge count. When more pages exist and no total count is
/// exposed by the API, appends a "+" suffix (e.g. "24+").
String formatTabCount(int count, {required bool hasMore}) =>
    hasMore ? '$count+' : '$count';

/// Splits [text] into styled [TextSpan]s highlighting every case-insensitive
/// match of any whitespace-separated word in [query].
List<TextSpan> buildHighlightedText(
  String text,
  String query, {
  TextStyle? baseStyle,
  TextStyle? highlightStyle,
}) {
  if (text.isEmpty) return const [];

  final words = query
      .trim()
      .split(RegExp(r'\s+'))
      .where((w) => w.isNotEmpty)
      .toSet()
      .toList();

  if (words.isEmpty) {
    return [TextSpan(text: text, style: baseStyle)];
  }

  // Match longer words first so overlapping prefixes highlight cleanly.
  words.sort((a, b) => b.length.compareTo(a.length));
  final pattern = RegExp(
    words.map(RegExp.escape).join('|'),
    caseSensitive: false,
  );

  final effectiveHighlight = (baseStyle ?? const TextStyle()).merge(
    highlightStyle ??
        const TextStyle(
          backgroundColor: SearchPalette.highlightBg,
          color: SearchPalette.highlightText,
          fontWeight: FontWeight.w700,
        ),
  );

  final spans = <TextSpan>[];
  var start = 0;
  for (final match in pattern.allMatches(text)) {
    if (match.start > start) {
      spans.add(
        TextSpan(text: text.substring(start, match.start), style: baseStyle),
      );
    }
    spans.add(
      TextSpan(
        text: text.substring(match.start, match.end),
        style: effectiveHighlight,
      ),
    );
    start = match.end;
  }
  if (start < text.length) {
    spans.add(TextSpan(text: text.substring(start), style: baseStyle));
  }
  return spans;
}

String plainExcerpt(String value) => value
    .replaceAll(RegExp(r'<[^>]*>'), '')
    .replaceAll(RegExp(r'\s+'), ' ')
    .trim();

String authorInitials(String name) {
  final parts = name
      .trim()
      .split(RegExp(r'\s+'))
      .where((p) => p.isNotEmpty)
      .toList();
  if (parts.isEmpty) return '?';
  if (parts.length == 1) {
    final first = parts.first;
    return first.substring(0, first.length.clamp(1, 2)).toUpperCase();
  }
  return '${parts.first[0]}${parts.last[0]}'.toUpperCase();
}

/// Finds a local "Did you mean" candidate from [candidates] whose Levenshtein
/// edit distance to [query] is between 1 and [maxDistance].
String? suggestCorrection(
  String query,
  Iterable<String> candidates, {
  int maxDistance = 2,
}) {
  final normalized = query.trim().toLowerCase();
  if (normalized.length < 3) return null;

  String? best;
  var bestDistance = maxDistance + 1;
  for (final candidate in candidates) {
    final target = candidate.trim().toLowerCase();
    if (target.isEmpty || target == normalized) continue;
    final distance = _levenshtein(normalized, target);
    if (distance > 0 && distance < bestDistance) {
      bestDistance = distance;
      best = candidate;
    }
  }
  return best;
}

int _levenshtein(String a, String b) {
  if (a == b) return 0;
  if (a.isEmpty) return b.length;
  if (b.isEmpty) return a.length;

  var prev = List<int>.generate(b.length + 1, (i) => i);
  var curr = List<int>.filled(b.length + 1, 0);

  for (var i = 1; i <= a.length; i++) {
    curr[0] = i;
    for (var j = 1; j <= b.length; j++) {
      final cost = a.codeUnitAt(i - 1) == b.codeUnitAt(j - 1) ? 0 : 1;
      final deletion = prev[j] + 1;
      final insertion = curr[j - 1] + 1;
      final substitution = prev[j - 1] + cost;
      var minVal = deletion < insertion ? deletion : insertion;
      if (substitution < minVal) minVal = substitution;
      curr[j] = minVal;
    }
    final tmp = prev;
    prev = curr;
    curr = tmp;
  }
  return prev[b.length];
}

final class SearchDebouncer {
  SearchDebouncer({this.delay = const Duration(milliseconds: 350)});

  final Duration delay;
  Timer? _timer;

  void run(VoidCallback action) {
    _timer?.cancel();
    _timer = Timer(delay, action);
  }

  void cancel() {
    _timer?.cancel();
    _timer = null;
  }

  void dispose() => cancel();
}

final class RecentSearchesStore {
  const RecentSearchesStore({this.maxItems = 8});

  static const storageKey = 'search_recent_queries';
  final int maxItems;

  Future<List<String>> load() async {
    final prefs = await SharedPreferences.getInstance();
    return List<String>.from(prefs.getStringList(storageKey) ?? const []);
  }

  Future<List<String>> add(String query) async {
    final current = await load();
    final updated = addQueryToList(current, query, maxItems: maxItems);
    final prefs = await SharedPreferences.getInstance();
    await prefs.setStringList(storageKey, updated);
    return updated;
  }

  Future<List<String>> remove(String query) async {
    final current = await load();
    final updated = removeQueryFromList(current, query);
    final prefs = await SharedPreferences.getInstance();
    await prefs.setStringList(storageKey, updated);
    return updated;
  }

  Future<List<String>> clear() async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.remove(storageKey);
    return const [];
  }

  static List<String> addQueryToList(
    List<String> existing,
    String query, {
    int maxItems = 8,
  }) {
    final trimmed = query.trim();
    if (trimmed.isEmpty) return List<String>.from(existing);
    final lower = trimmed.toLowerCase();
    final deduped = [
      trimmed,
      for (final item in existing)
        if (item.trim().toLowerCase() != lower) item,
    ];
    if (deduped.length <= maxItems) return deduped;
    return deduped.sublist(0, maxItems);
  }

  static List<String> removeQueryFromList(List<String> existing, String query) {
    final lower = query.trim().toLowerCase();
    return [
      for (final item in existing)
        if (item.trim().toLowerCase() != lower) item,
    ];
  }
}
