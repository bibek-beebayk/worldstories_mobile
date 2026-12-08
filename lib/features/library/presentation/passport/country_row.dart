import 'package:flutter/material.dart';

import '../../../../core/app_theme.dart';
import '../../data/gamification_repository.dart';
import 'passport_logic.dart';
import 'stamp_badge.dart';

class CountryRow extends StatelessWidget {
  const CountryRow({
    required this.country,
    required this.onTap,
    this.animateStamp = false,
    super.key,
  });

  final PassportCountry country;
  final VoidCallback onTap;
  final bool animateStamp;

  @override
  Widget build(BuildContext context) {
    final state = stampStateFor(country);
    final code = countryBadgeCode(country);
    final progress = country.storiesAvailable > 0
        ? (country.storiesCompleted / country.storiesAvailable).clamp(0.0, 1.0)
        : 0.0;

    final subtitle = switch (state) {
      StampState.notStarted => '0/${country.storiesAvailable} stories',
      StampState.stamped =>
        '${country.storiesCompleted}/${country.storiesAvailable} stories completed',
      StampState.completed =>
        '${country.storiesCompleted}/${country.storiesAvailable} · Complete',
    };

    final stateSemantics = switch (state) {
      StampState.notStarted => 'not started',
      StampState.stamped => 'stamped',
      StampState.completed => 'completed',
    };

    final barColor = switch (state) {
      StampState.notStarted => AppTheme.muted,
      StampState.stamped => PassportPalette.buttonFill,
      StampState.completed => PassportPalette.gold,
    };

    return Semantics(
      button: true,
      label:
          '${country.name}, ${country.storiesCompleted} of ${country.storiesAvailable} stories completed, $stateSemantics',
      child: Material(
        color: Colors.white,
        borderRadius: BorderRadius.circular(18),
        clipBehavior: Clip.antiAlias,
        child: InkWell(
          onTap: onTap,
          child: Container(
            constraints: const BoxConstraints(minHeight: 74),
            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(18),
              border: Border.all(color: PassportPalette.cardBorder),
            ),
            child: Row(
              children: [
                StampBadge(
                  state: state,
                  code: code,
                  size: 52,
                  animate: animateStamp,
                ),
                const SizedBox(width: 14),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Text(
                        country.name,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(
                          fontSize: 15,
                          fontWeight: FontWeight.w700,
                          color: state == StampState.notStarted
                              ? PassportPalette.muted
                              : AppTheme.foreground,
                        ),
                      ),
                      const SizedBox(height: 3),
                      Text(
                        subtitle,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(
                          fontSize: 12,
                          fontWeight: state == StampState.completed
                              ? FontWeight.w600
                              : FontWeight.w500,
                          color: state == StampState.completed
                              ? PassportPalette.gold
                              : PassportPalette.muted,
                        ),
                      ),
                      const SizedBox(height: 8),
                      ClipRRect(
                        borderRadius: BorderRadius.circular(99),
                        child: LinearProgressIndicator(
                          value: progress,
                          minHeight: 5,
                          backgroundColor: AppTheme.muted,
                          valueColor: AlwaysStoppedAnimation<Color>(barColor),
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(width: 8),
                const Icon(
                  Icons.chevron_right_rounded,
                  color: PassportPalette.muted,
                  size: 22,
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
