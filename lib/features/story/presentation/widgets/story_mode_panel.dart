import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

import '../../../../core/app_theme.dart';
import '../../../../core/format_icons.dart';
import '../../../player/data/audio_progress_repository.dart';
import '../../../reader/data/reading_progress_repository.dart';
import '../../data/story_detail_repository.dart';
import '../../domain/story_detail_mode.dart';

const _kCollapsedRowLimit = 4;

extension StoryDetailModeVisual on StoryDetailMode {
  String get displayName => switch (this) {
    StoryDetailMode.read => 'Read',
    StoryDetailMode.listen => 'Listen',
    StoryDetailMode.readAlong => 'Read Along',
    StoryDetailMode.quickRead => 'Quick Read',
    StoryDetailMode.watch => 'Watch',
  };

  IconData get icon => switch (this) {
    StoryDetailMode.read => FormatIcons.read,
    StoryDetailMode.listen => FormatIcons.listen,
    StoryDetailMode.readAlong => FormatIcons.readAlong,
    StoryDetailMode.quickRead => FormatIcons.quickRead,
    StoryDetailMode.watch => FormatIcons.watch,
  };

  /// Raw accent color for tints, borders, and icons.
  Color get accentColor => switch (this) {
    StoryDetailMode.read => FormatColors.read,
    StoryDetailMode.listen => FormatColors.listen,
    StoryDetailMode.readAlong => FormatColors.readAlong,
    StoryDetailMode.quickRead => FormatColors.quickRead,
    StoryDetailMode.watch => FormatColors.watch,
  };

  /// Slightly darker fill so white 16px bold button text meets 4.5:1 contrast.
  Color get buttonFillColor => switch (this) {
    StoryDetailMode.read => const Color(0xFFD92F4C),
    StoryDetailMode.listen => const Color(0xFF7C3AED),
    StoryDetailMode.readAlong => const Color(0xFF0F766E),
    StoryDetailMode.quickRead => const Color(0xFFB45309),
    StoryDetailMode.watch => const Color(0xFFC2410C),
  };
}

String _plural(int count, String singular, [String? plural]) =>
    '$count ${count == 1 ? singular : (plural ?? '${singular}s')}';

/// Renders the active format's tinted mode panel and its format-specific list
/// or summary content.
class StoryModeSection extends StatefulWidget {
  const StoryModeSection({
    super.key,
    required this.story,
    required this.mode,
    this.readingProgress,
    this.audioProgress,
  });

  final StoryDetail story;
  final StoryDetailMode mode;
  final ReadingProgress? readingProgress;
  final AudioProgress? audioProgress;

  @override
  State<StoryModeSection> createState() => _StoryModeSectionState();
}

class _StoryModeSectionState extends State<StoryModeSection> {
  bool _expanded = false;

  @override
  void didUpdateWidget(covariant StoryModeSection oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.mode != widget.mode ||
        oldWidget.story.slug != widget.story.slug) {
      _expanded = false;
    }
  }

  @override
  Widget build(BuildContext context) {
    final story = widget.story;
    final mode = widget.mode;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        _buildPanel(context, story, mode),
        const SizedBox(height: 20),
        _buildContent(context, story, mode),
      ],
    );
  }

  Widget _buildPanel(
    BuildContext context,
    StoryDetail story,
    StoryDetailMode mode,
  ) {
    final String bigLine;
    String? subLine;
    final String buttonLabel;
    final String? buttonRoute;
    double? progressFraction;

    switch (mode) {
      case StoryDetailMode.read:
        if (story.chapters.isNotEmpty) {
          bigLine = _plural(story.chapters.length, 'chapter');
        } else if (story.epubFile != null && story.pdfFile != null) {
          bigLine = 'EPUB & PDF';
        } else if (story.epubFile != null) {
          bigLine = 'EPUB edition';
        } else if (story.pdfFile != null) {
          bigLine = 'PDF edition';
        } else {
          bigLine = 'Read';
        }

        final savedChapterSlug = widget.readingProgress?.chapterSlug;
        final savedChapterIndex = savedChapterSlug == null
            ? -1
            : story.chapters.indexWhere((c) => c.slug == savedChapterSlug);
        if (savedChapterIndex >= 0) {
          final chapter = story.chapters[savedChapterIndex];
          buttonLabel = 'Continue - Chapter ${chapter.order}';
          buttonRoute = '/read/${story.slug}/${chapter.slug}';
          final overall = widget.readingProgress?.overallProgress ?? 0;
          if (overall > 0) progressFraction = overall.clamp(0.0, 1.0);
        } else {
          buttonLabel = 'Start reading';
          if (story.chapters.isNotEmpty) {
            buttonRoute = '/read/${story.slug}/${story.chapters.first.slug}';
          } else if (story.epubFile != null && story.epubFile!.isNotEmpty) {
            buttonRoute = '/read-epub/${story.slug}';
          } else if (story.pdfFile != null && story.pdfFile!.isNotEmpty) {
            buttonRoute = '/read-pdf/${story.slug}';
          } else {
            buttonRoute = null;
          }
        }

      case StoryDetailMode.listen:
        final totalTime = formatListeningTime(story.audioTotalSeconds);
        final trackCountLabel = _plural(story.audios.length, 'track');
        bigLine = totalTime ?? trackCountLabel;
        subLine = totalTime != null ? trackCountLabel : null;

        final savedAudioSlug = widget.audioProgress?.audioSlug;
        final savedAudioIndex = savedAudioSlug == null
            ? -1
            : story.audios.indexWhere((a) => a.slug == savedAudioSlug);
        if (savedAudioIndex >= 0) {
          final track = story.audios[savedAudioIndex];
          final trackDur = track.durationSeconds;
          final pos = widget.audioProgress?.positionSeconds ?? 0;
          String? leftStr;
          if (trackDur != null && trackDur > 0) {
            final remaining = (trackDur - pos).clamp(0.0, trackDur);
            leftStr = formatTrackDuration(remaining);
          }
          buttonLabel = leftStr != null
              ? 'Continue - Track ${savedAudioIndex + 1}, $leftStr left'
              : 'Continue - Track ${savedAudioIndex + 1}';
          buttonRoute = '/listen/${story.slug}/${track.slug}';
          final prog = widget.audioProgress?.progress ?? 0;
          if (prog > 0) progressFraction = prog.clamp(0.0, 1.0);
        } else {
          buttonLabel = 'Listen from the start';
          buttonRoute = story.audios.isNotEmpty
              ? '/listen/${story.slug}/${story.audios.first.slug}'
              : null;
        }

      case StoryDetailMode.readAlong:
        final synced = story.audios
            .where((audio) => audio.readAlongAvailable)
            .toList();
        bigLine = _plural(synced.length, 'track');
        subLine = 'Listen with the text highlighted line by line';
        buttonLabel = 'Start Read Along';
        buttonRoute = synced.isNotEmpty
            ? '/read-along/${story.slug}/${synced.first.slug}'
            : null;

      case StoryDetailMode.quickRead:
        bigLine = 'Quick Read';
        subLine = 'A one-page summary of the whole story';
        buttonLabel = 'Start Quick Read';
        buttonRoute = story.summary.trim().isNotEmpty
            ? '/quick-read/${story.slug}'
            : null;

      case StoryDetailMode.watch:
        final watchable = story.videos.where((v) => v.id != null).toList();
        bigLine = _plural(watchable.length, 'video');
        subLine = null;
        buttonLabel = 'Watch now';
        buttonRoute = watchable.isNotEmpty
            ? '/watch/${watchable.first.id}'
            : null;
    }

    final accent = mode.accentColor;

    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(
        color: accent.withValues(alpha: 0.08),
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: accent.withValues(alpha: 0.22)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Icon(mode.icon, size: 18, color: accent),
              const SizedBox(width: 8),
              Text(
                mode.displayName.toUpperCase(),
                style: TextStyle(
                  color: accent,
                  fontSize: 12,
                  fontWeight: FontWeight.w800,
                  letterSpacing: 0.8,
                ),
              ),
            ],
          ),
          const SizedBox(height: 10),
          Text(bigLine, style: Theme.of(context).textTheme.headlineSmall),
          if (subLine != null) ...[
            const SizedBox(height: 4),
            Text(
              subLine,
              style: Theme.of(
                context,
              ).textTheme.bodyMedium?.copyWith(color: AppTheme.mutedForeground),
            ),
          ],
          if (progressFraction != null) ...[
            const SizedBox(height: 12),
            ClipRRect(
              borderRadius: BorderRadius.circular(999),
              child: LinearProgressIndicator(
                value: progressFraction,
                minHeight: 4,
                backgroundColor: accent.withValues(alpha: 0.16),
                valueColor: AlwaysStoppedAnimation<Color>(accent),
              ),
            ),
          ],
          if (buttonRoute != null) ...[
            const SizedBox(height: 16),
            Semantics(
              button: true,
              label: buttonLabel,
              child: SizedBox(
                width: double.infinity,
                child: FilledButton(
                  style: FilledButton.styleFrom(
                    backgroundColor: mode.buttonFillColor,
                    foregroundColor: Colors.white,
                    minimumSize: const Size.fromHeight(48),
                    padding: const EdgeInsets.symmetric(
                      horizontal: 16,
                      vertical: 12,
                    ),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(12),
                    ),
                    textStyle: const TextStyle(
                      fontSize: 16,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                  onPressed: () => context.push(buttonRoute!),
                  child: Text(
                    buttonLabel,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                  ),
                ),
              ),
            ),
          ],
        ],
      ),
    );
  }

  Widget _buildContent(
    BuildContext context,
    StoryDetail story,
    StoryDetailMode mode,
  ) {
    switch (mode) {
      case StoryDetailMode.read:
        final chapters = story.chapters;
        final visibleChapters = _expanded
            ? chapters
            : chapters.take(_kCollapsedRowLimit).toList();
        final hasPdf = story.pdfFile != null && story.pdfFile!.isNotEmpty;
        final hasEpub = story.epubFile != null && story.epubFile!.isNotEmpty;

        return Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            if (chapters.isNotEmpty) ...[
              Text('Chapters', style: Theme.of(context).textTheme.titleLarge),
              const SizedBox(height: 10),
              for (final chapter in visibleChapters)
                _ModeRowCard(
                  icon: FormatIcons.read,
                  accent: FormatColors.read,
                  title: '${chapter.order}. ${chapter.title}',
                  highlighted:
                      widget.readingProgress?.chapterSlug == chapter.slug,
                  onTap: () =>
                      context.push('/read/${story.slug}/${chapter.slug}'),
                ),
              if (chapters.length > _kCollapsedRowLimit && !_expanded)
                _ExpandButton(
                  label: 'Show all ${chapters.length} chapters',
                  onPressed: () => setState(() => _expanded = true),
                ),
            ],
            if (hasPdf || hasEpub) ...[
              if (chapters.isNotEmpty) const SizedBox(height: 20),
              Text(
                'Other ways to read',
                style: Theme.of(context).textTheme.titleLarge,
              ),
              const SizedBox(height: 10),
              if (hasPdf)
                _ModeRowCard(
                  icon: Icons.picture_as_pdf_outlined,
                  accent: FormatColors.read,
                  title: 'PDF edition',
                  onTap: () => context.push('/read-pdf/${story.slug}'),
                ),
              if (hasEpub)
                _ModeRowCard(
                  icon: Icons.menu_book_outlined,
                  accent: FormatColors.read,
                  title: 'EPUB edition',
                  onTap: () => context.push('/read-epub/${story.slug}'),
                ),
            ],
          ],
        );

      case StoryDetailMode.listen:
        final tracks = story.audios;
        final visibleTracks = _expanded
            ? tracks
            : tracks.take(_kCollapsedRowLimit).toList();
        final continueSlug = widget.audioProgress?.audioSlug;

        return Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text('Tracks', style: Theme.of(context).textTheme.titleLarge),
            const SizedBox(height: 10),
            for (var i = 0; i < visibleTracks.length; i++)
              _ModeRowCard(
                leadingText: '${i + 1}',
                accent: FormatColors.listen,
                title: visibleTracks[i].title,
                trailingText: formatTrackDuration(
                  visibleTracks[i].durationSeconds,
                ),
                highlighted: continueSlug == visibleTracks[i].slug,
                onTap: () => context.push(
                  '/listen/${story.slug}/${visibleTracks[i].slug}',
                ),
              ),
            if (tracks.length > _kCollapsedRowLimit && !_expanded)
              _ExpandButton(
                label: 'Show all ${tracks.length} tracks',
                onPressed: () => setState(() => _expanded = true),
              ),
          ],
        );

      case StoryDetailMode.readAlong:
        final synced = story.audios
            .where((audio) => audio.readAlongAvailable)
            .toList();
        final visible = _expanded
            ? synced
            : synced.take(_kCollapsedRowLimit).toList();

        return Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              'Tracks with synced text',
              style: Theme.of(context).textTheme.titleLarge,
            ),
            const SizedBox(height: 10),
            for (var i = 0; i < visible.length; i++)
              _ModeRowCard(
                icon: FormatIcons.readAlong,
                accent: FormatColors.readAlong,
                title: visible[i].title,
                trailingText: formatTrackDuration(visible[i].durationSeconds),
                onTap: () => context.push(
                  '/read-along/${story.slug}/${visible[i].slug}',
                ),
              ),
            if (synced.length > _kCollapsedRowLimit && !_expanded)
              _ExpandButton(
                label: 'Show all ${synced.length} tracks',
                onPressed: () => setState(() => _expanded = true),
              ),
          ],
        );

      case StoryDetailMode.quickRead:
        // The summary is stored as HTML and the Quick Read screen renders it,
        // so the drawer only offers the button in the panel above.
        return const SizedBox.shrink();

      case StoryDetailMode.watch:
        final watchable = story.videos.where((v) => v.id != null).toList();
        final visible = _expanded
            ? watchable
            : watchable.take(_kCollapsedRowLimit).toList();

        return Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text('Videos', style: Theme.of(context).textTheme.titleLarge),
            const SizedBox(height: 10),
            for (final video in visible)
              _ModeRowCard(
                icon: FormatIcons.watch,
                accent: FormatColors.watch,
                title: video.title,
                onTap: () => context.push('/watch/${video.id}'),
              ),
            if (watchable.length > _kCollapsedRowLimit && !_expanded)
              _ExpandButton(
                label: 'Show all ${watchable.length} videos',
                onPressed: () => setState(() => _expanded = true),
              ),
          ],
        );
    }
  }
}

class _ModeRowCard extends StatelessWidget {
  const _ModeRowCard({
    this.icon,
    this.leadingText,
    required this.accent,
    required this.title,
    this.trailingText,
    this.highlighted = false,
    required this.onTap,
  });

  final IconData? icon;
  final String? leadingText;
  final Color accent;
  final String title;
  final String? trailingText;
  final bool highlighted;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 8),
      child: Material(
        color: highlighted ? accent.withValues(alpha: 0.08) : Colors.white,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(12),
          side: BorderSide(
            color: highlighted
                ? accent.withValues(alpha: 0.4)
                : AppTheme.border,
          ),
        ),
        child: Semantics(
          button: true,
          label: trailingText != null ? '$title, $trailingText' : title,
          child: InkWell(
            borderRadius: BorderRadius.circular(12),
            onTap: onTap,
            child: ConstrainedBox(
              constraints: const BoxConstraints(minHeight: 52),
              child: Padding(
                padding: const EdgeInsets.symmetric(
                  horizontal: 14,
                  vertical: 12,
                ),
                child: Row(
                  children: [
                    if (leadingText != null)
                      SizedBox(
                        width: 28,
                        child: Text(
                          leadingText!,
                          style: TextStyle(
                            color: highlighted
                                ? accent
                                : AppTheme.mutedForeground,
                            fontWeight: FontWeight.w700,
                            fontFeatures: const [FontFeature.tabularFigures()],
                          ),
                        ),
                      )
                    else if (icon != null) ...[
                      Icon(icon, size: 20, color: accent),
                      const SizedBox(width: 12),
                    ],
                    Expanded(
                      child: Text(
                        title,
                        style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                          fontWeight: highlighted
                              ? FontWeight.w700
                              : FontWeight.w500,
                          color: highlighted ? accent : AppTheme.foreground,
                        ),
                      ),
                    ),
                    if (trailingText != null) ...[
                      const SizedBox(width: 8),
                      Text(
                        trailingText!,
                        style: Theme.of(context).textTheme.bodySmall?.copyWith(
                          color: AppTheme.mutedForeground,
                          fontFeatures: const [FontFeature.tabularFigures()],
                        ),
                      ),
                    ],
                    const SizedBox(width: 4),
                    Icon(
                      Icons.chevron_right,
                      size: 20,
                      color: highlighted ? accent : AppTheme.mutedForeground,
                    ),
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _ExpandButton extends StatelessWidget {
  const _ExpandButton({required this.label, required this.onPressed});

  final String label;
  final VoidCallback onPressed;

  @override
  Widget build(BuildContext context) {
    return Align(
      alignment: Alignment.centerLeft,
      child: TextButton(
        style: TextButton.styleFrom(
          minimumSize: const Size(44, 44),
          padding: const EdgeInsets.symmetric(horizontal: 8),
        ),
        onPressed: onPressed,
        child: Text(label),
      ),
    );
  }
}

/// Lists the story's other available formats so the reader can switch the
/// drawer's mode panel in place without pushing a new route.
class AlsoAvailableSection extends StatelessWidget {
  const AlsoAvailableSection({
    super.key,
    required this.story,
    required this.currentMode,
    required this.onSelectMode,
  });

  final StoryDetail story;
  final StoryDetailMode currentMode;
  final ValueChanged<StoryDetailMode> onSelectMode;

  @override
  Widget build(BuildContext context) {
    final others = alsoAvailable(story, currentMode);
    if (others.isEmpty) return const SizedBox.shrink();

    return Padding(
      padding: const EdgeInsets.only(top: 24),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text('Also available', style: Theme.of(context).textTheme.titleLarge),
          const SizedBox(height: 4),
          Text(
            'Tap to switch this panel to that format',
            style: Theme.of(
              context,
            ).textTheme.bodySmall?.copyWith(color: AppTheme.mutedForeground),
          ),
          const SizedBox(height: 12),
          for (final mode in others)
            Padding(
              padding: const EdgeInsets.only(bottom: 10),
              child: _AlsoAvailableCard(
                mode: mode,
                sublabel: _sublabelFor(story, mode),
                onTap: () => onSelectMode(mode),
              ),
            ),
        ],
      ),
    );
  }

  static String _sublabelFor(StoryDetail story, StoryDetailMode mode) {
    switch (mode) {
      case StoryDetailMode.listen:
        final time = formatListeningTime(story.audioTotalSeconds);
        final tracks = _plural(story.audios.length, 'track');
        return time != null ? '$time - $tracks' : tracks;
      case StoryDetailMode.read:
        final parts = <String>[
          if (story.chapters.isNotEmpty)
            _plural(story.chapters.length, 'chapter'),
          if (story.pdfFile != null &&
              story.pdfFile!.isNotEmpty &&
              story.epubFile != null &&
              story.epubFile!.isNotEmpty)
            'PDF and EPUB'
          else if (story.pdfFile != null && story.pdfFile!.isNotEmpty)
            'PDF'
          else if (story.epubFile != null && story.epubFile!.isNotEmpty)
            'EPUB',
        ];
        return parts.join(' - ');
      case StoryDetailMode.readAlong:
        final count = story.audios.where((a) => a.readAlongAvailable).length;
        return '${_plural(count, 'track')} with synced text';
      case StoryDetailMode.quickRead:
        return 'Summary';
      case StoryDetailMode.watch:
        final count = story.videos.where((v) => v.id != null).length;
        return _plural(count, 'video');
    }
  }
}

class _AlsoAvailableCard extends StatelessWidget {
  const _AlsoAvailableCard({
    required this.mode,
    required this.sublabel,
    required this.onTap,
  });

  final StoryDetailMode mode;
  final String sublabel;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final accent = mode.accentColor;
    return Material(
      color: Colors.white,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(14),
        side: const BorderSide(color: AppTheme.border),
      ),
      child: Semantics(
        button: true,
        label: 'Switch to ${mode.displayName}, $sublabel',
        child: InkWell(
          borderRadius: BorderRadius.circular(14),
          onTap: onTap,
          child: ConstrainedBox(
            constraints: const BoxConstraints(minHeight: 60),
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
              child: Row(
                children: [
                  Container(
                    width: 40,
                    height: 40,
                    decoration: BoxDecoration(
                      color: accent.withValues(alpha: 0.12),
                      shape: BoxShape.circle,
                    ),
                    alignment: Alignment.center,
                    child: Icon(mode.icon, size: 20, color: accent),
                  ),
                  const SizedBox(width: 14),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Text(
                          mode.displayName,
                          style: Theme.of(context).textTheme.titleSmall
                              ?.copyWith(fontWeight: FontWeight.w700),
                        ),
                        if (sublabel.isNotEmpty) ...[
                          const SizedBox(height: 2),
                          Text(
                            sublabel,
                            style: Theme.of(context).textTheme.bodySmall
                                ?.copyWith(color: AppTheme.mutedForeground),
                          ),
                        ],
                      ],
                    ),
                  ),
                  const Icon(
                    Icons.chevron_right,
                    size: 20,
                    color: AppTheme.mutedForeground,
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}
