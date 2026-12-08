import 'package:flutter/material.dart';

import '../../../../core/app_theme.dart';
import '../../data/gamification_repository.dart';
import 'passport_logic.dart';
import 'progress_ring.dart';

class PassportHero extends StatelessWidget {
  const PassportHero({
    required this.summary,
    required this.onBrowseStories,
    super.key,
  });

  final PassportSummary summary;
  final VoidCallback onBrowseStories;

  @override
  Widget build(BuildContext context) {
    final isEmpty = summary.countriesExplored == 0;
    final rank = rankFor(summary.countriesExplored);
    final countriesCompleted = completedCountriesCount(summary.countries);

    return Container(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(22),
        gradient: const LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: PassportPalette.heroGradient,
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              ProgressRing(
                explored: summary.countriesExplored,
                total: summary.countriesAvailable,
              ),
              const SizedBox(width: 18),
              Expanded(
                child: isEmpty
                    ? Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          const Text(
                            'Your passport is empty',
                            style: TextStyle(
                              fontFamily: AppTheme.displayFont,
                              fontSize: 21,
                              fontWeight: FontWeight.w700,
                              height: 1.15,
                              color: Colors.white,
                            ),
                          ),
                          const SizedBox(height: 6),
                          Text(
                            'Finish a story to earn your first country stamp.',
                            style: TextStyle(
                              fontSize: 13,
                              height: 1.4,
                              color: Colors.white.withValues(alpha: 0.78),
                            ),
                          ),
                        ],
                      )
                    : Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            'YOUR RANK',
                            style: TextStyle(
                              fontSize: 11,
                              fontWeight: FontWeight.w700,
                              letterSpacing: 1.1,
                              color: Colors.white.withValues(alpha: 0.68),
                            ),
                          ),
                          const SizedBox(height: 4),
                          Text(
                            rank.name,
                            style: const TextStyle(
                              fontFamily: AppTheme.displayFont,
                              fontSize: 24,
                              fontWeight: FontWeight.w700,
                              height: 1.15,
                              color: Colors.white,
                            ),
                          ),
                          const SizedBox(height: 6),
                          Text(
                            rank.hintText,
                            style: TextStyle(
                              fontSize: 13,
                              height: 1.35,
                              color: Colors.white.withValues(alpha: 0.78),
                            ),
                          ),
                        ],
                      ),
              ),
            ],
          ),
          const SizedBox(height: 18),
          if (isEmpty)
            SizedBox(
              width: double.infinity,
              child: FilledButton(
                onPressed: onBrowseStories,
                style: FilledButton.styleFrom(
                  backgroundColor: PassportPalette.buttonFill,
                  foregroundColor: Colors.white,
                  minimumSize: const Size.fromHeight(44),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(12),
                  ),
                ),
                child: const Text(
                  'Browse stories',
                  style: TextStyle(fontSize: 14, fontWeight: FontWeight.w700),
                ),
              ),
            )
          else
            Row(
              children: [
                Expanded(
                  child: _HeroStatTile(
                    value: '${summary.storiesCompleted}',
                    label: 'Stories finished',
                  ),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: _HeroStatTile(
                    value: '$countriesCompleted',
                    label: 'Countries completed',
                  ),
                ),
              ],
            ),
        ],
      ),
    );
  }
}

class _HeroStatTile extends StatelessWidget {
  const _HeroStatTile({required this.value, required this.label});

  final String value;
  final String label;

  @override
  Widget build(BuildContext context) => Container(
    padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
    decoration: BoxDecoration(
      color: Colors.white.withValues(alpha: 0.08),
      borderRadius: BorderRadius.circular(14),
      border: Border.all(color: Colors.white.withValues(alpha: 0.12)),
    ),
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          value,
          style: const TextStyle(
            fontFamily: AppTheme.displayFont,
            fontSize: 20,
            fontWeight: FontWeight.w700,
            color: Colors.white,
          ),
        ),
        const SizedBox(height: 2),
        Text(
          label,
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
          style: TextStyle(
            fontSize: 12,
            color: Colors.white.withValues(alpha: 0.74),
          ),
        ),
      ],
    ),
  );
}
