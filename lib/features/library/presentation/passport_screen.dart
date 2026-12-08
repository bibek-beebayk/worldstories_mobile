import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../core/api_error_view.dart';
import '../../../core/app_theme.dart';
import '../../analytics/application/analytics_service.dart';
import '../../analytics/data/analytics_repository.dart';
import '../data/gamification_repository.dart';
import 'passport/country_row.dart';
import 'passport/country_sheet.dart';
import 'passport/milestone_grid.dart';
import 'passport/passport_hero.dart';
import 'passport/passport_logic.dart';
import 'passport/passport_providers.dart';
import 'passport/passport_states.dart';

export 'passport/passport_providers.dart';

class PassportScreen extends ConsumerStatefulWidget {
  const PassportScreen({super.key});

  @override
  ConsumerState<PassportScreen> createState() => _PassportScreenState();
}

class _PassportScreenState extends ConsumerState<PassportScreen> {
  final _searchController = TextEditingController();
  bool _searchOpen = false;
  String _searchQuery = '';

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  void _toggleSearch() {
    setState(() {
      _searchOpen = !_searchOpen;
      if (!_searchOpen) {
        _searchController.clear();
        _searchQuery = '';
      }
    });
  }

  Future<void> _showSortSheet(PassportSort current) async {
    final chosen = await showModalBottomSheet<PassportSort>(
      context: context,
      backgroundColor: Colors.white,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(22)),
      ),
      builder: (context) => SafeArea(
        top: false,
        child: Padding(
          padding: const EdgeInsets.fromLTRB(20, 12, 20, 20),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Center(
                child: Container(
                  width: 36,
                  height: 4,
                  decoration: BoxDecoration(
                    color: AppTheme.border,
                    borderRadius: BorderRadius.circular(99),
                  ),
                ),
              ),
              const SizedBox(height: 14),
              const Text(
                'Sort countries',
                style: TextStyle(
                  fontFamily: AppTheme.displayFont,
                  fontSize: 18,
                  fontWeight: FontWeight.w700,
                  color: AppTheme.foreground,
                ),
              ),
              const SizedBox(height: 8),
              for (final option in PassportSort.values)
                ListTile(
                  contentPadding: EdgeInsets.zero,
                  minVerticalPadding: 12,
                  title: Text(
                    option.label,
                    style: TextStyle(
                      fontSize: 15,
                      fontWeight: option == current
                          ? FontWeight.w700
                          : FontWeight.w500,
                      color: option == current
                          ? PassportPalette.buttonFill
                          : AppTheme.foreground,
                    ),
                  ),
                  trailing: option == current
                      ? const Icon(
                          Icons.check_rounded,
                          color: PassportPalette.buttonFill,
                        )
                      : null,
                  onTap: () => Navigator.of(context).pop(option),
                ),
            ],
          ),
        ),
      ),
    );
    if (chosen != null) {
      ref.read(passportSortProvider.notifier).select(chosen);
    }
  }

  @override
  Widget build(BuildContext context) {
    ref.listen(passportProvider, (previous, next) {
      if (previous == null) {
        ref
            .read(analyticsServiceProvider)
            .track(AnalyticsEventType.passportViewed);
      }
    });

    final passportAsync = ref.watch(passportProvider);
    final filter = ref.watch(passportFilterProvider);
    final sort = ref.watch(passportSortProvider);

    return Scaffold(
      backgroundColor: Colors.white,
      appBar: AppBar(
        backgroundColor: PassportPalette.headerBg,
        foregroundColor: AppTheme.foreground,
        surfaceTintColor: Colors.transparent,
        elevation: 0,
        shape: const Border(
          bottom: BorderSide(color: PassportPalette.headerBorder),
        ),
        title: const Text(
          'Story Passport',
          style: TextStyle(
            fontFamily: AppTheme.displayFont,
            fontSize: 20,
            fontWeight: FontWeight.w700,
            color: AppTheme.foreground,
          ),
        ),
        actions: [
          Semantics(
            button: true,
            label: 'Search countries',
            child: SizedBox(
              width: 44,
              height: 44,
              child: IconButton(
                tooltip: 'Search countries',
                onPressed: _toggleSearch,
                icon: Icon(
                  _searchOpen ? Icons.close_rounded : Icons.search_rounded,
                  color: AppTheme.foreground,
                ),
              ),
            ),
          ),
          const SizedBox(width: 8),
        ],
      ),
      body: passportAsync.when(
        loading: () => const PassportLoadingSkeleton(),
        error: (error, _) => RefreshIndicator(
          onRefresh: () => ref.refresh(passportProvider.future),
          child: PassportErrorView(
            error: error,
            onRetry: () => ref.invalidate(passportProvider),
          ),
        ),
        data: (passport) => RefreshIndicator(
          onRefresh: () => ref.refresh(passportProvider.future),
          child: _buildContent(
            context,
            passport: passport,
            filter: filter,
            sort: sort,
          ),
        ),
      ),
    );
  }

  Widget _buildContent(
    BuildContext context, {
    required PassportSummary passport,
    required PassportFilter filter,
    required PassportSort sort,
  }) {
    final visibleCountries = filterAndSortCountries(
      passport.countries,
      filter: filter,
      sort: sort,
      query: _searchQuery,
    );
    final useFlatList =
        filter != PassportFilter.all || _searchQuery.trim().isNotEmpty;
    final stamped = [
      for (final c in visibleCountries)
        if (c.storiesCompleted > 0) c,
    ];
    final toExplore = [
      for (final c in visibleCountries)
        if (c.storiesCompleted == 0) c,
    ];
    final milestones = computeMilestones(passport);

    return ListView(
      physics: const AlwaysScrollableScrollPhysics(),
      padding: const EdgeInsets.fromLTRB(16, 16, 16, 40),
      children: [
        if (_searchOpen) ...[
          TextField(
            controller: _searchController,
            onChanged: (value) => setState(() => _searchQuery = value),
            autofocus: true,
            textInputAction: TextInputAction.search,
            decoration: InputDecoration(
              hintText: 'Search countries...',
              isDense: true,
              contentPadding: const EdgeInsets.symmetric(
                horizontal: 14,
                vertical: 11,
              ),
              prefixIcon: const Icon(
                Icons.search_rounded,
                size: 19,
                color: PassportPalette.muted,
              ),
              suffixIcon: _searchQuery.isEmpty
                  ? null
                  : IconButton(
                      tooltip: 'Clear search',
                      onPressed: () {
                        _searchController.clear();
                        setState(() => _searchQuery = '');
                      },
                      icon: const Icon(Icons.close_rounded, size: 18),
                    ),
            ),
          ),
          const SizedBox(height: 14),
        ],
        PassportHero(
          summary: passport,
          onBrowseStories: () => context.go('/library'),
        ),
        const SizedBox(height: 16),
        if (passport.countriesExplored > 0) ...[
          _FilterChipStrip(
            selected: filter,
            onSelected: (next) =>
                ref.read(passportFilterProvider.notifier).select(next),
          ),
          if (filter == PassportFilter.almostThere) ...[
            const SizedBox(height: 10),
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
              decoration: BoxDecoration(
                color: PassportPalette.headerBg,
                borderRadius: BorderRadius.circular(12),
                border: Border.all(color: PassportPalette.headerBorder),
              ),
              child: const Row(
                children: [
                  Icon(
                    Icons.info_outline_rounded,
                    size: 16,
                    color: PassportPalette.buttonFill,
                  ),
                  SizedBox(width: 8),
                  Expanded(
                    child: Text(
                      'Countries where you have finished 70% or more.',
                      style: TextStyle(
                        fontSize: 12,
                        fontWeight: FontWeight.w500,
                        color: AppTheme.foreground,
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ],
          const SizedBox(height: 12),
          Row(
            children: [
              Text(
                'Sorted by ${sort.label}',
                style: const TextStyle(
                  fontSize: 13,
                  fontWeight: FontWeight.w500,
                  color: PassportPalette.muted,
                ),
              ),
              const Spacer(),
              TextButton(
                onPressed: () => _showSortSheet(sort),
                style: TextButton.styleFrom(
                  foregroundColor: PassportPalette.buttonFill,
                  minimumSize: const Size(48, 44),
                  padding: const EdgeInsets.symmetric(horizontal: 10),
                ),
                child: const Text(
                  'Change',
                  style: TextStyle(fontSize: 13, fontWeight: FontWeight.w700),
                ),
              ),
            ],
          ),
          const SizedBox(height: 6),
        ],
        if (visibleCountries.isEmpty)
          Padding(
            padding: const EdgeInsets.symmetric(vertical: 28),
            child: Column(
              children: [
                const Text(
                  'No matching countries',
                  style: TextStyle(
                    fontFamily: AppTheme.displayFont,
                    fontSize: 16,
                    fontWeight: FontWeight.w700,
                    color: AppTheme.foreground,
                  ),
                ),
                const SizedBox(height: 6),
                const Text(
                  'Try a different filter or search term.',
                  style: TextStyle(fontSize: 13, color: PassportPalette.muted),
                ),
                const SizedBox(height: 12),
                OutlinedButton(
                  onPressed: () {
                    ref
                        .read(passportFilterProvider.notifier)
                        .select(PassportFilter.all);
                    _searchController.clear();
                    setState(() => _searchQuery = '');
                  },
                  child: const Text('Reset filters'),
                ),
              ],
            ),
          )
        else if (useFlatList) ...[
          for (var i = 0; i < visibleCountries.length; i++) ...[
            if (i > 0) const SizedBox(height: 10),
            CountryRow(
              country: visibleCountries[i],
              onTap: () =>
                  showCountrySheet(context, country: visibleCountries[i]),
            ),
          ],
        ] else ...[
          if (stamped.isNotEmpty) ...[
            _SectionHeading(title: 'Stamped', count: stamped.length),
            const SizedBox(height: 10),
            for (var i = 0; i < stamped.length; i++) ...[
              if (i > 0) const SizedBox(height: 10),
              CountryRow(
                country: stamped[i],
                animateStamp: true,
                onTap: () => showCountrySheet(context, country: stamped[i]),
              ),
            ],
            const SizedBox(height: 22),
          ],
          if (toExplore.isNotEmpty) ...[
            _SectionHeading(
              title: 'Countries to explore',
              count: toExplore.length,
            ),
            const SizedBox(height: 10),
            for (var i = 0; i < toExplore.length; i++) ...[
              if (i > 0) const SizedBox(height: 10),
              CountryRow(
                country: toExplore[i],
                onTap: () => showCountrySheet(context, country: toExplore[i]),
              ),
            ],
          ],
        ],
        const SizedBox(height: 26),
        MilestoneGrid(milestones: milestones),
      ],
    );
  }
}

class _FilterChipStrip extends StatelessWidget {
  const _FilterChipStrip({required this.selected, required this.onSelected});

  final PassportFilter selected;
  final ValueChanged<PassportFilter> onSelected;

  @override
  Widget build(BuildContext context) => SingleChildScrollView(
    scrollDirection: Axis.horizontal,
    child: Row(
      children: [
        for (var i = 0; i < PassportFilter.values.length; i++) ...[
          if (i > 0) const SizedBox(width: 8),
          _FilterPill(
            label: PassportFilter.values[i].label,
            selected: PassportFilter.values[i] == selected,
            onTap: () => onSelected(PassportFilter.values[i]),
          ),
        ],
      ],
    ),
  );
}

class _FilterPill extends StatelessWidget {
  const _FilterPill({
    required this.label,
    required this.selected,
    required this.onTap,
  });

  final String label;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) => Semantics(
    button: true,
    selected: selected,
    label: label,
    child: InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(999),
      child: ConstrainedBox(
        constraints: const BoxConstraints(minHeight: 44, minWidth: 44),
        child: Center(
          child: Container(
            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
            decoration: BoxDecoration(
              color: selected ? PassportPalette.buttonFill : Colors.white,
              borderRadius: BorderRadius.circular(999),
              border: Border.all(
                color: selected ? PassportPalette.buttonFill : AppTheme.border,
              ),
            ),
            child: Text(
              label,
              style: TextStyle(
                fontSize: 13,
                fontWeight: FontWeight.w600,
                color: selected ? Colors.white : AppTheme.foreground,
              ),
            ),
          ),
        ),
      ),
    ),
  );
}

class _SectionHeading extends StatelessWidget {
  const _SectionHeading({required this.title, required this.count});

  final String title;
  final int count;

  @override
  Widget build(BuildContext context) => Row(
    children: [
      Text(
        title,
        style: const TextStyle(
          fontFamily: AppTheme.displayFont,
          fontSize: 18,
          fontWeight: FontWeight.w700,
          color: AppTheme.foreground,
        ),
      ),
      const SizedBox(width: 8),
      Container(
        padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
        decoration: BoxDecoration(
          color: AppTheme.muted,
          borderRadius: BorderRadius.circular(999),
        ),
        child: Text(
          '$count',
          style: const TextStyle(
            fontSize: 12,
            fontWeight: FontWeight.w600,
            color: PassportPalette.muted,
          ),
        ),
      ),
    ],
  );
}

class PassportCountryScreen extends ConsumerWidget {
  const PassportCountryScreen({super.key, required this.countryCode});
  final String countryCode;

  @override
  Widget build(BuildContext context, WidgetRef ref) => Scaffold(
    appBar: AppBar(title: const Text('Passport')),
    body: ref
        .watch(passportCountryProvider(countryCode))
        .when(
          loading: () => const Center(child: CircularProgressIndicator()),
          error: (error, _) => ApiErrorView(error: error),
          data: (detail) => RefreshIndicator(
            onRefresh: () =>
                ref.refresh(passportCountryProvider(countryCode).future),
            child: ListView(
              physics: const AlwaysScrollableScrollPhysics(),
              padding: const EdgeInsets.all(16),
              children: [
                Text(
                  detail.name,
                  style: Theme.of(context).textTheme.headlineMedium,
                ),
                const SizedBox(height: 8),
                Text(
                  '${detail.storiesCompleted}/${detail.storiesAvailable} stories completed',
                ),
                if (detail.completed.isNotEmpty) ...[
                  const SizedBox(height: 24),
                  Text(
                    'Completed',
                    style: Theme.of(context).textTheme.titleLarge,
                  ),
                  ...detail.completed.map(
                    (story) => ListTile(
                      contentPadding: EdgeInsets.zero,
                      leading: const Icon(Icons.check_circle_outline),
                      title: Text(story.title),
                      onTap: story.slug.isEmpty
                          ? null
                          : () => context.push('/story/${story.slug}'),
                    ),
                  ),
                ],
                if (detail.continueExploring.isNotEmpty) ...[
                  const SizedBox(height: 24),
                  Text(
                    'Continue exploring',
                    style: Theme.of(context).textTheme.titleLarge,
                  ),
                  ...detail.continueExploring.map(
                    (story) => ListTile(
                      contentPadding: EdgeInsets.zero,
                      leading: const Icon(Icons.auto_stories),
                      title: Text(story.title),
                      onTap: story.slug.isEmpty
                          ? null
                          : () => context.push('/story/${story.slug}'),
                    ),
                  ),
                ],
              ],
            ),
          ),
        ),
  );
}
