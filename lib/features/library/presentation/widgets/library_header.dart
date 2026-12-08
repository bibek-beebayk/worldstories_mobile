import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../../core/app_theme.dart';
import '../stats_screen.dart';
import 'library_models.dart';

class LibraryHeader extends ConsumerWidget {
  const LibraryHeader({
    required this.searchOpen,
    required this.searchController,
    required this.onToggleSearch,
    required this.onSearchChanged,
    required this.onClearSearch,
    super.key,
  });

  final bool searchOpen;
  final TextEditingController searchController;
  final VoidCallback onToggleSearch;
  final ValueChanged<String> onSearchChanged;
  final VoidCallback onClearSearch;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final streak = ref.watch(readingStreakProvider).asData?.value;
    final weekly = ref.watch(weeklyRecapProvider).asData?.value;

    final hasStreak = streak != null && streak.currentStreak > 0;
    final hasWeeklyTime = weekly != null && weekly.minutesRead > 0;

    return Container(
      decoration: const BoxDecoration(
        color: LibraryPalette.headerBg,
        border: Border(bottom: BorderSide(color: LibraryPalette.headerBorder)),
      ),
      child: SafeArea(
        bottom: false,
        child: Padding(
          padding: const EdgeInsets.fromLTRB(16, 12, 16, 12),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  const Expanded(
                    child: Text(
                      'My Library',
                      style: TextStyle(
                        fontFamily: AppTheme.displayFont,
                        fontSize: 26,
                        fontWeight: FontWeight.w700,
                        color: AppTheme.foreground,
                        letterSpacing: -0.4,
                      ),
                    ),
                  ),
                  Semantics(
                    button: true,
                    label: 'Search library',
                    child: SizedBox(
                      width: 44,
                      height: 44,
                      child: IconButton(
                        tooltip: 'Search library',
                        onPressed: onToggleSearch,
                        style: IconButton.styleFrom(
                          backgroundColor: Colors.white.withValues(alpha: 0.85),
                          side: const BorderSide(color: AppTheme.border),
                          shape: const CircleBorder(),
                        ),
                        icon: Icon(
                          searchOpen
                              ? Icons.close_rounded
                              : Icons.search_rounded,
                          color: AppTheme.foreground,
                          size: 20,
                        ),
                      ),
                    ),
                  ),
                ],
              ),
              if (searchOpen) ...[
                const SizedBox(height: 10),
                TextField(
                  controller: searchController,
                  onChanged: onSearchChanged,
                  autofocus: true,
                  textInputAction: TextInputAction.search,
                  decoration: InputDecoration(
                    hintText: 'Filter loaded titles...',
                    isDense: true,
                    contentPadding: const EdgeInsets.symmetric(
                      horizontal: 14,
                      vertical: 11,
                    ),
                    prefixIcon: const Icon(
                      Icons.search_rounded,
                      size: 19,
                      color: LibraryPalette.muted,
                    ),
                    suffixIcon: searchController.text.isEmpty
                        ? null
                        : IconButton(
                            tooltip: 'Clear search',
                            onPressed: onClearSearch,
                            icon: const Icon(Icons.close_rounded, size: 18),
                          ),
                  ),
                ),
              ],
              const SizedBox(height: 10),
              SingleChildScrollView(
                scrollDirection: Axis.horizontal,
                child: Row(
                  children: [
                    if (hasStreak) ...[
                      _StatChip(
                        icon: Icons.local_fire_department_rounded,
                        iconColor: LibraryPalette.watchColor,
                        label: '${streak.currentStreak}-day streak',
                      ),
                      const SizedBox(width: 8),
                    ],
                    if (hasWeeklyTime) ...[
                      _StatChip(
                        icon: Icons.schedule_rounded,
                        iconColor: LibraryPalette.listenColor,
                        label: formatWeeklyTime(weekly.minutesRead),
                      ),
                      const SizedBox(width: 8),
                    ],
                    _StatChip(
                      icon: Icons.public_rounded,
                      iconColor: LibraryPalette.buttonFill,
                      label: 'Passport',
                      trailing: Icons.chevron_right_rounded,
                      onTap: () => context.push('/passport'),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _StatChip extends StatelessWidget {
  const _StatChip({
    required this.icon,
    required this.iconColor,
    required this.label,
    this.trailing,
    this.onTap,
  });

  final IconData icon;
  final Color iconColor;
  final String label;
  final IconData? trailing;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final pill = Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(999),
        border: Border.all(color: AppTheme.border),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, size: 16, color: iconColor),
          const SizedBox(width: 6),
          Text(
            label,
            style: const TextStyle(
              fontSize: 13,
              fontWeight: FontWeight.w600,
              color: AppTheme.foreground,
            ),
          ),
          if (trailing != null) ...[
            const SizedBox(width: 2),
            Icon(trailing, size: 16, color: LibraryPalette.muted),
          ],
        ],
      ),
    );

    if (onTap == null) return pill;

    return Semantics(
      button: true,
      label: label,
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(999),
        child: ConstrainedBox(
          constraints: const BoxConstraints(minHeight: 44),
          child: Center(child: pill),
        ),
      ),
    );
  }
}
