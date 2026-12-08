import 'package:flutter/material.dart';

import '../../../../core/app_theme.dart';
import '../../data/authors_repository.dart';
import 'author_row.dart';

Future<AuthorsQuery?> showAuthorsFilterSheet(
  BuildContext context, {
  required AuthorsQuery current,
  required AuthorsOverview? overview,
  required int? lastTotalCount,
}) => showModalBottomSheet<AuthorsQuery>(
  context: context,
  isScrollControlled: true,
  backgroundColor: Colors.white,
  shape: const RoundedRectangleBorder(
    borderRadius: BorderRadius.vertical(top: Radius.circular(26)),
  ),
  builder: (context) => AuthorsFilterSheet(
    current: current,
    overview: overview,
    lastTotalCount: lastTotalCount,
  ),
);

class AuthorsFilterSheet extends StatefulWidget {
  const AuthorsFilterSheet({
    required this.current,
    required this.overview,
    required this.lastTotalCount,
    super.key,
  });

  final AuthorsQuery current;
  final AuthorsOverview? overview;
  final int? lastTotalCount;

  @override
  State<AuthorsFilterSheet> createState() => _AuthorsFilterSheetState();
}

class _AuthorsFilterSheetState extends State<AuthorsFilterSheet> {
  late String _sort;
  late String _era;
  late String _country;

  static const _sortOptions = <(String value, String label)>[
    ('az', 'A to Z'),
    ('titles', 'Most stories'),
    ('popular', 'Most read this month'),
  ];

  static const _defaultEras = <String>[
    'ancient',
    'pre_1800',
    '1800s',
    '1900s',
    'contemporary',
  ];

  @override
  void initState() {
    super.initState();
    _sort = widget.current.sort;
    _era = widget.current.era;
    _country = widget.current.country;
  }

  void _reset() => setState(() {
    _sort = 'az';
    _era = '';
    _country = '';
  });

  Future<void> _pickCountry(List<AuthorCountryCount> countries) async {
    final chosen = await showModalBottomSheet<String>(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.white,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(22)),
      ),
      builder: (context) =>
          _CountryPickerSheet(countries: countries, selectedCountry: _country),
    );
    if (chosen != null) {
      setState(() => _country = chosen);
    }
  }

  @override
  Widget build(BuildContext context) {
    final eras = widget.overview != null && widget.overview!.eras.isNotEmpty
        ? widget.overview!.eras
        : [for (final era in _defaultEras) AuthorEraCount(era: era, count: 0)];

    final countries = List<AuthorCountryCount>.from(
      widget.overview?.countries ?? const [],
    )..sort((a, b) => b.count.compareTo(a.count));

    final topCountries = countries.take(5).toList();
    if (_country.isNotEmpty &&
        !topCountries.any((c) => c.country == _country)) {
      final selectedMatch = countries.where((c) => c.country == _country);
      if (selectedMatch.isNotEmpty) {
        topCountries.add(selectedMatch.first);
      }
    }

    final unchanged =
        _sort == widget.current.sort &&
        _era == widget.current.era &&
        _country == widget.current.country;
    final ctaLabel = unchanged && widget.lastTotalCount != null
        ? 'Show ${widget.lastTotalCount} authors'
        : 'Show results';

    return SafeArea(
      top: false,
      child: ConstrainedBox(
        constraints: BoxConstraints(
          maxHeight: MediaQuery.sizeOf(context).height * 0.82,
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const SizedBox(height: 10),
            Container(
              width: 40,
              height: 4,
              decoration: BoxDecoration(
                color: AppTheme.border,
                borderRadius: BorderRadius.circular(99),
              ),
            ),
            Padding(
              padding: const EdgeInsets.fromLTRB(20, 12, 12, 6),
              child: Row(
                children: [
                  const Expanded(
                    child: Text(
                      'Sort and filter',
                      style: TextStyle(
                        fontFamily: AppTheme.displayFont,
                        fontSize: 20,
                        fontWeight: FontWeight.w700,
                        color: AppTheme.foreground,
                      ),
                    ),
                  ),
                  TextButton(
                    onPressed: _reset,
                    style: TextButton.styleFrom(
                      foregroundColor: AuthorsPalette.buttonFill,
                      minimumSize: const Size(44, 44),
                    ),
                    child: const Text(
                      'Reset',
                      style: TextStyle(fontWeight: FontWeight.w700),
                    ),
                  ),
                ],
              ),
            ),
            Flexible(
              child: SingleChildScrollView(
                padding: const EdgeInsets.fromLTRB(20, 4, 20, 16),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Text(
                      'Sort by',
                      style: TextStyle(
                        fontFamily: AppTheme.displayFont,
                        fontSize: 15,
                        fontWeight: FontWeight.w700,
                        color: AppTheme.foreground,
                      ),
                    ),
                    const SizedBox(height: 6),
                    for (final option in _sortOptions)
                      InkWell(
                        borderRadius: BorderRadius.circular(10),
                        onTap: () => setState(() => _sort = option.$1),
                        child: ConstrainedBox(
                          constraints: const BoxConstraints(minHeight: 46),
                          child: Row(
                            children: [
                              Icon(
                                _sort == option.$1
                                    ? Icons.radio_button_checked_rounded
                                    : Icons.radio_button_off_rounded,
                                size: 20,
                                color: _sort == option.$1
                                    ? AuthorsPalette.buttonFill
                                    : AuthorsPalette.muted,
                              ),
                              const SizedBox(width: 10),
                              Text(
                                option.$2,
                                style: TextStyle(
                                  fontSize: 14,
                                  fontWeight: _sort == option.$1
                                      ? FontWeight.w700
                                      : FontWeight.w500,
                                  color: AppTheme.foreground,
                                ),
                              ),
                            ],
                          ),
                        ),
                      ),
                    const SizedBox(height: 16),
                    const Text(
                      'Era',
                      style: TextStyle(
                        fontFamily: AppTheme.displayFont,
                        fontSize: 15,
                        fontWeight: FontWeight.w700,
                        color: AppTheme.foreground,
                      ),
                    ),
                    const SizedBox(height: 8),
                    Wrap(
                      spacing: 8,
                      runSpacing: 8,
                      children: [
                        for (final item in eras)
                          _SelectableChip(
                            label: item.count > 0
                                ? '${item.label} (${item.count})'
                                : item.label,
                            selected: _era == item.era,
                            onTap: () => setState(
                              () => _era = _era == item.era ? '' : item.era,
                            ),
                          ),
                      ],
                    ),
                    if (topCountries.isNotEmpty) ...[
                      const SizedBox(height: 18),
                      const Text(
                        'Country',
                        style: TextStyle(
                          fontFamily: AppTheme.displayFont,
                          fontSize: 15,
                          fontWeight: FontWeight.w700,
                          color: AppTheme.foreground,
                        ),
                      ),
                      const SizedBox(height: 8),
                      Wrap(
                        spacing: 8,
                        runSpacing: 8,
                        children: [
                          for (final item in topCountries)
                            _SelectableChip(
                              label: '${item.label} (${item.count})',
                              selected: _country == item.country,
                              onTap: () => setState(
                                () => _country = _country == item.country
                                    ? ''
                                    : item.country,
                              ),
                            ),
                          if (countries.length > 5)
                            _SelectableChip(
                              label: 'More',
                              selected: false,
                              onTap: () => _pickCountry(countries),
                            ),
                        ],
                      ),
                    ],
                  ],
                ),
              ),
            ),
            Padding(
              padding: const EdgeInsets.fromLTRB(20, 8, 20, 16),
              child: SizedBox(
                width: double.infinity,
                child: FilledButton(
                  onPressed: () => Navigator.of(context).pop(
                    widget.current.copyWith(
                      sort: _sort,
                      era: _era,
                      country: _country,
                      page: 1,
                    ),
                  ),
                  style: FilledButton.styleFrom(
                    backgroundColor: AuthorsPalette.buttonFill,
                    foregroundColor: Colors.white,
                    minimumSize: const Size.fromHeight(48),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(14),
                    ),
                  ),
                  child: Text(
                    ctaLabel,
                    style: const TextStyle(
                      fontSize: 15,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _SelectableChip extends StatelessWidget {
  const _SelectableChip({
    required this.label,
    required this.selected,
    required this.onTap,
  });

  final String label;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) => InkWell(
    onTap: onTap,
    borderRadius: BorderRadius.circular(999),
    child: Container(
      padding: const EdgeInsets.symmetric(horizontal: 13, vertical: 9),
      decoration: BoxDecoration(
        color: selected ? AuthorsPalette.highlightBg : Colors.white,
        borderRadius: BorderRadius.circular(999),
        border: Border.all(
          color: selected ? AuthorsPalette.buttonFill : AppTheme.border,
        ),
      ),
      child: Text(
        label,
        style: TextStyle(
          fontSize: 13,
          fontWeight: FontWeight.w600,
          color: selected ? AuthorsPalette.highlightText : AppTheme.foreground,
        ),
      ),
    ),
  );
}

class _CountryPickerSheet extends StatefulWidget {
  const _CountryPickerSheet({
    required this.countries,
    required this.selectedCountry,
  });

  final List<AuthorCountryCount> countries;
  final String selectedCountry;

  @override
  State<_CountryPickerSheet> createState() => _CountryPickerSheetState();
}

class _CountryPickerSheetState extends State<_CountryPickerSheet> {
  String _filter = '';

  @override
  Widget build(BuildContext context) {
    final query = _filter.trim().toLowerCase();
    final filtered = [
      for (final c in widget.countries)
        if (query.isEmpty || c.label.toLowerCase().contains(query)) c,
    ];

    return SafeArea(
      top: false,
      child: SizedBox(
        height: MediaQuery.sizeOf(context).height * 0.7,
        child: Column(
          children: [
            const SizedBox(height: 10),
            Container(
              width: 36,
              height: 4,
              decoration: BoxDecoration(
                color: AppTheme.border,
                borderRadius: BorderRadius.circular(99),
              ),
            ),
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 12, 16, 8),
              child: TextField(
                autofocus: true,
                onChanged: (value) => setState(() => _filter = value),
                decoration: const InputDecoration(
                  hintText: 'Search country...',
                  isDense: true,
                  prefixIcon: Icon(Icons.search_rounded, size: 19),
                ),
              ),
            ),
            Expanded(
              child: ListView.builder(
                itemCount: filtered.length,
                itemBuilder: (context, index) {
                  final item = filtered[index];
                  final selected = item.country == widget.selectedCountry;
                  return ListTile(
                    title: Text(item.label),
                    trailing: Text(
                      '${item.count}',
                      style: TextStyle(
                        fontWeight: FontWeight.w600,
                        color: selected
                            ? AuthorsPalette.buttonFill
                            : AuthorsPalette.muted,
                      ),
                    ),
                    selected: selected,
                    onTap: () => Navigator.of(context).pop(item.country),
                  );
                },
              ),
            ),
          ],
        ),
      ),
    );
  }
}
