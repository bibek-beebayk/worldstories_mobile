import 'package:flutter/material.dart';

import '../../../../core/app_theme.dart';
import 'passport_logic.dart';
import 'stamp_badge.dart';

class MilestoneGrid extends StatelessWidget {
  const MilestoneGrid({required this.milestones, super.key});

  final List<PassportMilestone> milestones;

  @override
  Widget build(BuildContext context) {
    final earnedCount = milestones.where((m) => m.earned).length;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            const Text(
              'Milestones',
              style: TextStyle(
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
                '$earnedCount/${milestones.length}',
                style: const TextStyle(
                  fontSize: 12,
                  fontWeight: FontWeight.w600,
                  color: PassportPalette.muted,
                ),
              ),
            ),
          ],
        ),
        const SizedBox(height: 12),
        GridView.builder(
          shrinkWrap: true,
          physics: const NeverScrollableScrollPhysics(),
          gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
            crossAxisCount: 3,
            crossAxisSpacing: 10,
            mainAxisSpacing: 14,
            childAspectRatio: 0.86,
          ),
          itemCount: milestones.length,
          itemBuilder: (context, index) =>
              _MilestoneTile(milestone: milestones[index]),
        ),
      ],
    );
  }
}

class _MilestoneTile extends StatelessWidget {
  const _MilestoneTile({required this.milestone});

  final PassportMilestone milestone;

  @override
  Widget build(BuildContext context) => Semantics(
    label:
        '${milestone.label}, ${milestone.earned ? 'earned' : 'not yet earned'}',
    child: Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 12),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: PassportPalette.cardBorder),
      ),
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          if (milestone.earned)
            Container(
              width: 48,
              height: 48,
              decoration: BoxDecoration(
                color: PassportPalette.goldFill,
                shape: BoxShape.circle,
                border: Border.all(color: PassportPalette.gold, width: 2.5),
              ),
              alignment: Alignment.center,
              child: milestone.isCheckBadge
                  ? const Icon(
                      Icons.check_rounded,
                      color: PassportPalette.gold,
                      size: 24,
                    )
                  : Text(
                      milestone.badgeText,
                      style: const TextStyle(
                        fontFamily: AppTheme.displayFont,
                        fontSize: 16,
                        fontWeight: FontWeight.w700,
                        color: PassportPalette.gold,
                      ),
                    ),
            )
          else
            SizedBox(
              width: 48,
              height: 48,
              child: CustomPaint(
                painter: const DashedCirclePainter(
                  color: PassportPalette.dashedGrey,
                  strokeWidth: 2,
                ),
                child: Center(
                  child: milestone.isCheckBadge
                      ? const Icon(
                          Icons.check_rounded,
                          color: PassportPalette.dashedGrey,
                          size: 22,
                        )
                      : Text(
                          milestone.badgeText,
                          style: const TextStyle(
                            fontFamily: AppTheme.displayFont,
                            fontSize: 15,
                            fontWeight: FontWeight.w700,
                            color: PassportPalette.muted,
                          ),
                        ),
                ),
              ),
            ),
          const SizedBox(height: 8),
          Text(
            milestone.label,
            textAlign: TextAlign.center,
            maxLines: 2,
            overflow: TextOverflow.ellipsis,
            style: TextStyle(
              fontSize: 11,
              fontWeight: FontWeight.w600,
              height: 1.25,
              color: milestone.earned
                  ? AppTheme.foreground
                  : PassportPalette.muted,
            ),
          ),
        ],
      ),
    ),
  );
}
