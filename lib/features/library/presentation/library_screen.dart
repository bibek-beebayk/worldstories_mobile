import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/app_theme.dart';
import 'library_providers.dart';
import 'widgets/library_favorites.dart';
import 'widgets/library_finished.dart';
import 'widgets/library_for_you.dart';
import 'widgets/library_header.dart';
import 'widgets/library_in_progress.dart';
import 'widgets/library_models.dart';

export 'library_providers.dart';

class LibraryScreen extends ConsumerStatefulWidget {
  const LibraryScreen({super.key});

  @override
  ConsumerState<LibraryScreen> createState() => _LibraryScreenState();
}

class _LibraryScreenState extends ConsumerState<LibraryScreen> {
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

  void _clearSearch() {
    setState(() {
      _searchController.clear();
      _searchQuery = '';
    });
  }

  @override
  Widget build(BuildContext context) {
    final section = ref.watch(librarySectionProvider);

    return Scaffold(
      backgroundColor: Colors.white,
      body: Column(
        children: [
          LibraryHeader(
            searchOpen: _searchOpen,
            searchController: _searchController,
            onToggleSearch: _toggleSearch,
            onSearchChanged: (value) => setState(() => _searchQuery = value),
            onClearSearch: _clearSearch,
          ),
          _SectionPillBar(
            selected: section,
            onSelected: (next) =>
                ref.read(librarySectionProvider.notifier).select(next),
          ),
          Expanded(
            child: switch (section) {
              LibrarySection.inProgress => LibraryInProgressSection(
                searchQuery: _searchQuery,
                onClearSearch: _clearSearch,
              ),
              LibrarySection.finished => LibraryFinishedSection(
                searchQuery: _searchQuery,
                onClearSearch: _clearSearch,
              ),
              LibrarySection.favorites => LibraryFavoritesSection(
                searchQuery: _searchQuery,
                onClearSearch: _clearSearch,
              ),
              LibrarySection.forYou => LibraryForYouSection(
                searchQuery: _searchQuery,
                onClearSearch: _clearSearch,
              ),
            },
          ),
        ],
      ),
    );
  }
}

class _SectionPillBar extends StatelessWidget {
  const _SectionPillBar({required this.selected, required this.onSelected});

  final LibrarySection selected;
  final ValueChanged<LibrarySection> onSelected;

  @override
  Widget build(BuildContext context) => Container(
    width: double.infinity,
    decoration: const BoxDecoration(
      color: Colors.white,
      border: Border(bottom: BorderSide(color: AppTheme.border)),
    ),
    padding: const EdgeInsets.symmetric(vertical: 8),
    child: SingleChildScrollView(
      scrollDirection: Axis.horizontal,
      padding: const EdgeInsets.symmetric(horizontal: 16),
      child: Row(
        children: [
          for (var i = 0; i < LibrarySection.values.length; i++) ...[
            if (i > 0) const SizedBox(width: 8),
            _SectionPill(
              label: LibrarySection.values[i].label,
              selected: LibrarySection.values[i] == selected,
              onTap: () => onSelected(LibrarySection.values[i]),
            ),
          ],
        ],
      ),
    ),
  );
}

class _SectionPill extends StatelessWidget {
  const _SectionPill({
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
            height: 40,
            padding: const EdgeInsets.symmetric(horizontal: 16),
            alignment: Alignment.center,
            decoration: BoxDecoration(
              color: selected ? LibraryPalette.buttonFill : Colors.white,
              borderRadius: BorderRadius.circular(999),
              border: Border.all(
                color: selected ? LibraryPalette.buttonFill : AppTheme.border,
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
