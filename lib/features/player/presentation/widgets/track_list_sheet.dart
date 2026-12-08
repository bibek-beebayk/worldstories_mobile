import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../../../../core/app_theme.dart';
import '../../../story/data/story_detail_repository.dart';

Future<void> showTrackListSheet({
  required BuildContext context,
  required List<StoryMedia> tracks,
  required String currentSlug,
  required bool isPlaying,
  required ValueChanged<String> onSelectTrack,
}) {
  return showModalBottomSheet<void>(
    context: context,
    showDragHandle: true,
    isScrollControlled: true,
    backgroundColor: Colors.white,
    shape: const RoundedRectangleBorder(
      borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
    ),
    builder: (context) => SafeArea(
      top: false,
      child: ConstrainedBox(
        constraints: BoxConstraints(
          maxHeight: MediaQuery.sizeOf(context).height * 0.65,
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(24, 0, 24, 12),
              child: Text(
                'Tracks (${tracks.length})',
                style: Theme.of(context).textTheme.titleMedium,
              ),
            ),
            const Divider(height: 1),
            Flexible(
              child: ListView.builder(
                shrinkWrap: true,
                padding: const EdgeInsets.symmetric(
                  horizontal: 12,
                  vertical: 8,
                ),
                itemCount: tracks.length,
                itemBuilder: (context, index) {
                  final track = tracks[index];
                  final isCurrent = track.slug == currentSlug;
                  return ListTile(
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(12),
                    ),
                    tileColor: isCurrent
                        ? AppTheme.primary.withValues(alpha: 0.08)
                        : null,
                    leading: SizedBox(
                      width: 28,
                      child: Center(
                        child: isCurrent
                            ? Icon(
                                isPlaying
                                    ? Icons.graphic_eq_rounded
                                    : Icons.pause_circle_outline_rounded,
                                color: AppTheme.primary,
                                size: 22,
                              )
                            : Text(
                                '${index + 1}',
                                style: Theme.of(context).textTheme.bodySmall
                                    ?.copyWith(
                                      fontWeight: FontWeight.w600,
                                      fontFeatures: const [
                                        FontFeature.tabularFigures(),
                                      ],
                                    ),
                              ),
                      ),
                    ),
                    title: Text(
                      track.title,
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(
                        fontWeight: isCurrent
                            ? FontWeight.w700
                            : FontWeight.w500,
                        color: isCurrent
                            ? AppTheme.primary
                            : AppTheme.foreground,
                      ),
                    ),
                    trailing: track.readAlongAvailable
                        ? Tooltip(
                            message: 'Read along available',
                            child: Icon(
                              Icons.menu_book_rounded,
                              size: 18,
                              color: isCurrent
                                  ? AppTheme.primary
                                  : AppTheme.mutedForeground,
                            ),
                          )
                        : null,
                    onTap: () {
                      HapticFeedback.selectionClick();
                      Navigator.of(context).pop();
                      if (!isCurrent) {
                        onSelectTrack(track.slug);
                      }
                    },
                  );
                },
              ),
            ),
          ],
        ),
      ),
    ),
  );
}
