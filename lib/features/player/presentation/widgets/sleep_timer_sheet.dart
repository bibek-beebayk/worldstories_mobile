import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../../../../core/app_theme.dart';
import '../../application/sleep_timer_controller.dart';
import '../format_duration.dart';

const List<int> kSleepTimerMinutes = [15, 30, 45, 60];

Future<void> showSleepTimerSheet({
  required BuildContext context,
  required SleepTimerController controller,
}) {
  return showModalBottomSheet<void>(
    context: context,
    showDragHandle: true,
    backgroundColor: Colors.white,
    shape: const RoundedRectangleBorder(
      borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
    ),
    builder: (context) => _SleepTimerSheetContent(controller: controller),
  );
}

class _SleepTimerSheetContent extends StatelessWidget {
  const _SleepTimerSheetContent({required this.controller});

  final SleepTimerController controller;

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: controller,
      builder: (context, _) {
        final mode = controller.mode;
        final remaining = controller.remaining;

        return SafeArea(
          top: false,
          child: Padding(
            padding: const EdgeInsets.fromLTRB(16, 0, 16, 16),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Padding(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 8,
                    vertical: 4,
                  ),
                  child: Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Text(
                        'Sleep timer',
                        style: Theme.of(context).textTheme.titleMedium,
                      ),
                      if (mode == SleepTimerMode.countdown && remaining != null)
                        Text(
                          '${formatDuration(remaining)} left',
                          style: Theme.of(context).textTheme.bodySmall
                              ?.copyWith(
                                color: AppTheme.primary,
                                fontWeight: FontWeight.w600,
                                fontFeatures: const [
                                  FontFeature.tabularFigures(),
                                ],
                              ),
                        ),
                    ],
                  ),
                ),
                const SizedBox(height: 8),
                _SleepOptionTile(
                  label: 'Off',
                  selected: mode == SleepTimerMode.off,
                  onTap: () {
                    HapticFeedback.selectionClick();
                    controller.cancel();
                    Navigator.of(context).pop();
                  },
                ),
                for (final minutes in kSleepTimerMinutes)
                  _SleepOptionTile(
                    label: '$minutes minutes',
                    selected:
                        mode == SleepTimerMode.countdown &&
                        remaining != null &&
                        (remaining.inMinutes == minutes ||
                            remaining.inSeconds == minutes * 60),
                    onTap: () {
                      HapticFeedback.selectionClick();
                      controller.startCountdown(Duration(minutes: minutes));
                      Navigator.of(context).pop();
                    },
                  ),
                _SleepOptionTile(
                  label: 'End of chapter',
                  selected: mode == SleepTimerMode.endOfChapter,
                  onTap: () {
                    HapticFeedback.selectionClick();
                    controller.setEndOfChapter();
                    Navigator.of(context).pop();
                  },
                ),
              ],
            ),
          ),
        );
      },
    );
  }
}

class _SleepOptionTile extends StatelessWidget {
  const _SleepOptionTile({
    required this.label,
    required this.selected,
    required this.onTap,
  });

  final String label;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return ListTile(
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
      tileColor: selected ? AppTheme.primary.withValues(alpha: 0.08) : null,
      title: Text(
        label,
        style: TextStyle(
          fontWeight: selected ? FontWeight.w700 : FontWeight.w500,
          color: selected ? AppTheme.primary : AppTheme.foreground,
        ),
      ),
      trailing: selected
          ? const Icon(Icons.check_rounded, color: AppTheme.primary)
          : null,
      onTap: onTap,
    );
  }
}
