import '../data/story_detail_repository.dart';

/// Which format panel the story details drawer displays.
enum StoryDetailMode {
  read('read'),
  listen('listen'),
  readAlong('readalong'),
  quickRead('quickread'),
  watch('watch');

  const StoryDetailMode(this.queryValue);

  /// Query-string token used on `/story/:slug?mode=<value>`.
  final String queryValue;

  static StoryDetailMode? parse(String? raw) {
    if (raw == null) return null;
    final normalized = raw.trim().toLowerCase();
    for (final mode in values) {
      if (mode.queryValue == normalized) return mode;
    }
    return null;
  }
}

/// Returns every format available for [story], in display priority order:
/// read, listen, readAlong, quickRead, watch.
List<StoryDetailMode> availableModes(StoryDetail story) => [
  if (story.chapters.isNotEmpty ||
      (story.pdfFile != null && story.pdfFile!.isNotEmpty) ||
      (story.epubFile != null && story.epubFile!.isNotEmpty))
    StoryDetailMode.read,
  if (story.audios.isNotEmpty) StoryDetailMode.listen,
  if (story.audios.any((audio) => audio.readAlongAvailable))
    StoryDetailMode.readAlong,
  if (story.summary.trim().isNotEmpty) StoryDetailMode.quickRead,
  if (story.videos.any((video) => video.id != null)) StoryDetailMode.watch,
];

/// Resolves which mode the drawer should open in.
/// Uses [requested] when non-null and available for [story]; otherwise falls
/// back to the first available mode in priority order (or `read` if none).
StoryDetailMode resolveStoryMode(
  StoryDetail story,
  StoryDetailMode? requested,
) {
  final available = availableModes(story);
  if (requested != null && available.contains(requested)) {
    return requested;
  }
  return available.isNotEmpty ? available.first : StoryDetailMode.read;
}

/// Returns all available formats for [story] other than [current], preserving
/// priority order.
List<StoryDetailMode> alsoAvailable(
  StoryDetail story,
  StoryDetailMode current,
) => availableModes(story).where((mode) => mode != current).toList();

/// Formats total listening time in human-friendly form:
/// `"11 h 20 m"`, `"45 m"`, `"32 s"`. Returns `null` for null or non-positive.
String? formatListeningTime(double? seconds) {
  if (seconds == null || seconds <= 0 || !seconds.isFinite) return null;
  final totalSeconds = seconds.round();
  if (totalSeconds < 60) {
    return '$totalSeconds s';
  }
  final totalMinutes = (seconds / 60).round();
  if (totalMinutes < 60) {
    return '$totalMinutes m';
  }
  final hours = totalMinutes ~/ 60;
  final minutes = totalMinutes.remainder(60);
  if (minutes == 0) {
    return '$hours h';
  }
  return '$hours h $minutes m';
}

/// Formats a single audio track's duration as `mm:ss` or `h:mm:ss` when
/// 1 hour or longer. Returns `null` for null or non-positive durations.
String? formatTrackDuration(double? seconds) {
  if (seconds == null || seconds <= 0 || !seconds.isFinite) return null;
  final total = seconds.round();
  final hours = total ~/ 3600;
  final minutes = (total % 3600) ~/ 60;
  final secs = total % 60;
  final mm = minutes.toString().padLeft(2, '0');
  final ss = secs.toString().padLeft(2, '0');
  if (hours > 0) {
    return '$hours:$mm:$ss';
  }
  return '$mm:$ss';
}
