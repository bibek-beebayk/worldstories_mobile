import 'package:flutter/material.dart';

import '../../../../core/app_theme.dart';
import '../../data/catalogue_repository.dart';

const _kSelectedTextColor = Color(0xFFC21F3C);

Future<String?> showCountryPickerSheet({
  required BuildContext context,
  required List<FilterOption> countries,
  required String selectedCountry,
}) {
  return showModalBottomSheet<String>(
    context: context,
    isScrollControlled: true,
    useSafeArea: true,
    showDragHandle: true,
    backgroundColor: Colors.white,
    shape: const RoundedRectangleBorder(
      borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
    ),
    builder: (context) => _CountryPickerSheet(
      countries: countries,
      selectedCountry: selectedCountry,
    ),
  );
}

class _CountryPickerSheet extends StatefulWidget {
  const _CountryPickerSheet({
    required this.countries,
    required this.selectedCountry,
  });

  final List<FilterOption> countries;
  final String selectedCountry;

  @override
  State<_CountryPickerSheet> createState() => _CountryPickerSheetState();
}

class _CountryPickerSheetState extends State<_CountryPickerSheet> {
  final _searchController = TextEditingController();
  String _query = '';

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final sorted = [...widget.countries]
      ..sort((a, b) {
        final countCmp = (b.count ?? -1).compareTo(a.count ?? -1);
        if (countCmp != 0) return countCmp;
        return a.label.toLowerCase().compareTo(b.label.toLowerCase());
      });

    final trimmed = _query.trim().toLowerCase();
    final filtered = trimmed.isEmpty
        ? sorted
        : sorted.where((c) => c.label.toLowerCase().contains(trimmed)).toList();

    return SizedBox(
      height: MediaQuery.sizeOf(context).height * 0.78,
      child: Padding(
        padding: EdgeInsets.only(
          bottom: MediaQuery.viewInsetsOf(context).bottom,
        ),
        child: Column(
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(20, 0, 12, 8),
              child: Row(
                children: [
                  Text(
                    'Country',
                    style: Theme.of(context).textTheme.headlineSmall?.copyWith(
                      fontFamily: AppTheme.displayFont,
                      fontSize: 22,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                  const Spacer(),
                  TextButton(
                    onPressed: () => Navigator.of(context).pop(),
                    child: const Text('Done'),
                  ),
                ],
              ),
            ),
            Padding(
              padding: const EdgeInsets.fromLTRB(20, 0, 20, 12),
              child: TextField(
                controller: _searchController,
                onChanged: (value) => setState(() => _query = value),
                decoration: InputDecoration(
                  prefixIcon: const Icon(Icons.search, size: 20),
                  hintText: 'Search countries',
                  isDense: true,
                  suffixIcon: _query.isNotEmpty
                      ? IconButton(
                          icon: const Icon(Icons.close, size: 18),
                          tooltip: 'Clear search',
                          onPressed: () {
                            _searchController.clear();
                            setState(() => _query = '');
                          },
                        )
                      : null,
                ),
              ),
            ),
            const Divider(height: 1),
            Expanded(
              child: ListView(
                padding: const EdgeInsets.symmetric(
                  horizontal: 12,
                  vertical: 8,
                ),
                children: [
                  if (trimmed.isEmpty || 'any country'.contains(trimmed))
                    _CountryRow(
                      label: 'Any country',
                      selected: widget.selectedCountry == 'all',
                      disabled: false,
                      onTap: () => Navigator.of(context).pop('all'),
                    ),
                  for (final option in filtered)
                    _CountryRow(
                      label: option.label,
                      count: option.count,
                      selected: widget.selectedCountry == option.value,
                      disabled:
                          option.count == 0 &&
                          widget.selectedCountry != option.value,
                      onTap: () => Navigator.of(context).pop(option.value),
                    ),
                  if (filtered.isEmpty && trimmed.isNotEmpty)
                    Padding(
                      padding: const EdgeInsets.all(24),
                      child: Text(
                        'No countries match "$_query"',
                        textAlign: TextAlign.center,
                        style: Theme.of(context).textTheme.bodySmall,
                      ),
                    ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _CountryRow extends StatelessWidget {
  const _CountryRow({
    required this.label,
    this.count,
    required this.selected,
    required this.disabled,
    required this.onTap,
  });

  final String label;
  final int? count;
  final bool selected;
  final bool disabled;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Opacity(
      opacity: disabled ? 0.45 : 1.0,
      child: ListTile(
        minTileHeight: 48,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
        tileColor: selected ? AppTheme.primary.withValues(alpha: 0.1) : null,
        title: Text(
          label,
          style: TextStyle(
            fontWeight: selected ? FontWeight.w600 : FontWeight.w500,
            color: selected ? _kSelectedTextColor : AppTheme.foreground,
          ),
        ),
        trailing: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            if (count != null)
              Text(
                '$count',
                style: Theme.of(context).textTheme.bodySmall?.copyWith(
                  color: selected
                      ? _kSelectedTextColor
                      : AppTheme.mutedForeground,
                  fontWeight: FontWeight.w600,
                  fontFeatures: const [FontFeature.tabularFigures()],
                ),
              ),
            if (selected) ...[
              const SizedBox(width: 8),
              const Icon(
                Icons.check_rounded,
                size: 18,
                color: _kSelectedTextColor,
              ),
            ],
          ],
        ),
        onTap: disabled ? null : onTap,
      ),
    );
  }
}
