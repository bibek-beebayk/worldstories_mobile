import 'dart:async';
import 'dart:ui';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:just_audio/just_audio.dart';
import 'package:just_audio_background/just_audio_background.dart';

import '../../../core/api_error_view.dart';
import '../../../core/app_theme.dart';
import '../../../core/config.dart';
import '../../../core/providers.dart';
import '../../../shared/widgets/cached_app_image.dart';
import '../../auth/application/auth_controller.dart';
import '../../engagement/presentation/completion_signals.dart';
import '../../story/data/story_detail_repository.dart';
import '../../story/presentation/story_detail_screen.dart';
import '../application/sleep_timer_controller.dart';
import '../data/audio_progress_repository.dart';
import '../data/player_preferences.dart';
import 'format_duration.dart';
import 'widgets/player_artwork.dart';
import 'widgets/player_controls.dart';
import 'widgets/player_seek_bar.dart';
import 'widgets/sleep_timer_sheet.dart';
import 'widgets/track_list_sheet.dart';

class AudiobookPlayerScreen extends ConsumerStatefulWidget {
  const AudiobookPlayerScreen({
    super.key,
    required this.storySlug,
    required this.audioSlug,
  });

  final String storySlug;
  final String audioSlug;

  @override
  ConsumerState<AudiobookPlayerScreen> createState() =>
      _AudiobookPlayerScreenState();
}

class _AudiobookPlayerScreenState extends ConsumerState<AudiobookPlayerScreen> {
  static const _saveInterval = Duration(seconds: 10);
  static const _fadeDuration = Duration(seconds: 3);
  static const _fadeSteps = 15;

  // Not final: just_audio_background allows a single player instance, so the
  // player is released while Read Along (which owns its own) is on screen and
  // recreated when the user comes back.
  AudioPlayer _player = AudioPlayer();
  late final SleepTimerController _sleepTimer;

  StreamSubscription<Duration>? _positionSub;
  StreamSubscription<PlayerState>? _playerStateSub;
  StreamSubscription<ProcessingState>? _processingStateSub;

  late String _currentSlug;
  StoryDetail? _latestStory;
  double _playbackSpeed = kDefaultPlaybackSpeed;
  bool _loading = true;
  Object? _loadError;
  DateTime? _lastSavedAt;
  bool _wasPlaying = false;
  bool _handlingCompletion = false;
  bool _isFadingOut = false;
  int _loadGeneration = 0;
  Duration? _resumePosition;
  // True once the first track has loaded. After that, switching tracks keeps
  // the player UI on screen instead of swapping it for a spinner.
  bool _hasLoadedOnce = false;
  // True only while the player is released for Read Along.
  bool _playerReleased = false;

  bool get _signedIn => ref.read(authControllerProvider).value != null;

  @override
  void initState() {
    super.initState();
    _currentSlug = widget.audioSlug;
    _sleepTimer = SleepTimerController(onExpired: _handleSleepTimerExpired);

    _attachPlayerListeners();

    _bootstrap();
  }

  void _attachPlayerListeners() {
    _positionSub = _player.positionStream.listen(_onPositionChanged);
    _playerStateSub = _player.playerStateStream.listen(_onPlayerStateChanged);
    _processingStateSub = _player.processingStateStream.listen(
      _onProcessingStateChanged,
    );
  }

  Future<void> _detachPlayerListeners() async {
    await _positionSub?.cancel();
    await _playerStateSub?.cancel();
    await _processingStateSub?.cancel();
    _positionSub = null;
    _playerStateSub = null;
    _processingStateSub = null;
  }

  @override
  void didUpdateWidget(covariant AudiobookPlayerScreen oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.audioSlug != widget.audioSlug &&
        widget.audioSlug != _currentSlug) {
      unawaited(_switchTrack(widget.audioSlug));
    }
  }

  @override
  void dispose() {
    // Fire-and-forget final save before tearing down the player.
    unawaited(_saveProgressFireAndForget(_currentSlug, _player.position));
    _positionSub?.cancel();
    _playerStateSub?.cancel();
    _processingStateSub?.cancel();
    _sleepTimer.dispose();
    _player.dispose();
    super.dispose();
  }

  Future<void> _bootstrap() async {
    try {
      final savedSpeed = await ref
          .read(playerPreferencesProvider)
          .readPlaybackSpeed();
      if (mounted) {
        setState(() => _playbackSpeed = savedSpeed);
      } else {
        _playbackSpeed = savedSpeed;
      }
    } catch (_) {
      // Fall back to default speed.
    }
    await _loadTrack(_currentSlug, autoPlay: true);
  }

  Future<void> _switchTrack(String nextSlug, {bool restoreSaved = true}) async {
    final outgoingSlug = _currentSlug;
    final outgoingPosition = _player.position;
    final outgoingDuration = _player.duration;
    // Save in the background so the next track starts loading straight away.
    unawaited(
      _saveProgress(
        slug: outgoingSlug,
        position: outgoingPosition,
        durationOverride: outgoingDuration,
      ),
    );
    await _loadTrack(nextSlug, autoPlay: true, restoreSaved: restoreSaved);
  }

  Future<void> _loadTrack(
    String slug, {
    required bool autoPlay,
    bool restoreSaved = true,
  }) async {
    final generation = ++_loadGeneration;
    _handlingCompletion = false;
    _isFadingOut = false;
    _lastSavedAt = null;

    if (mounted) {
      setState(() {
        _currentSlug = slug;
        _loading = true;
        _loadError = null;
      });
    } else {
      _currentSlug = slug;
    }

    try {
      StoryDetail? story = _latestStory;
      story ??= await ref
          .read(storyDetailProvider(widget.storySlug).future)
          .catchError((_) => throw StateError('story_unavailable'));
      if (mounted) {
        _latestStory = story;
      }
      if (generation != _loadGeneration) return;

      final tracks = story.audios;
      final trackIndex = tracks.indexWhere((t) => t.slug == slug);
      final chapterTitle = trackIndex >= 0
          ? tracks[trackIndex].title
          : story.title;
      final artUri = story.coverImage != null && story.coverImage!.isNotEmpty
          ? Uri.tryParse(story.coverImage!)
          : null;

      final token = await ref.read(tokenStoreProvider).readAccessToken();
      if (generation != _loadGeneration) return;

      final url = AppConfig.apiBaseUri.resolve(
        'stories/${Uri.encodeComponent(widget.storySlug)}/audios/${Uri.encodeComponent(slug)}/stream/',
      );

      double? initialPositionSeconds;
      if (restoreSaved && _signedIn) {
        try {
          final saved = await ref
              .read(audioProgressRepositoryProvider)
              .fetch(widget.storySlug);
          if (saved?.audioSlug == slug && saved!.positionSeconds > 0) {
            initialPositionSeconds = saved.positionSeconds;
          }
        } catch (_) {
          // Best-effort restore; start from beginning on failure.
        }
      }
      if (generation != _loadGeneration) return;

      await _player.setVolume(1.0);
      await _player.setAudioSource(
        AudioSource.uri(
          url,
          headers: token == null ? null : {'Authorization': 'Bearer $token'},
          tag: MediaItem(
            id: slug,
            title: chapterTitle,
            album: story.title,
            artist: story.author ?? 'WorldStories',
            artUri: artUri,
          ),
        ),
      );
      if (generation != _loadGeneration) return;

      await _player.setSpeed(_playbackSpeed);
      final resume = _resumePosition;
      _resumePosition = null;
      if (resume != null && resume > Duration.zero) {
        await _player.seek(resume);
      } else if (initialPositionSeconds != null && initialPositionSeconds > 0) {
        await _player.seek(
          Duration(milliseconds: (initialPositionSeconds * 1000).round()),
        );
      }
      if (generation != _loadGeneration || !mounted) return;

      _hasLoadedOnce = true;
      setState(() => _loading = false);
      if (autoPlay) {
        await _player.play();
      }
    } catch (error) {
      if (generation != _loadGeneration || !mounted) return;
      setState(() {
        _loading = false;
        _loadError = error;
      });
    }
  }

  void _onPositionChanged(Duration position) {
    if (!_signedIn || !_player.playing) return;
    final now = DateTime.now();
    if (_lastSavedAt == null ||
        now.difference(_lastSavedAt!) >= _saveInterval) {
      _lastSavedAt = now;
      unawaited(_saveProgress(slug: _currentSlug, position: position));
    }
  }

  void _onPlayerStateChanged(PlayerState state) {
    final isPlayingNow = state.playing;
    if (_wasPlaying &&
        !isPlayingNow &&
        state.processingState != ProcessingState.completed) {
      unawaited(_saveProgress(slug: _currentSlug, position: _player.position));
    }
    _wasPlaying = isPlayingNow;
  }

  void _onProcessingStateChanged(ProcessingState state) {
    if (state != ProcessingState.completed || _handlingCompletion) return;
    _handlingCompletion = true;
    unawaited(_handleTrackCompleted());
  }

  Future<void> _handleTrackCompleted() async {
    final completedSlug = _currentSlug;
    final duration = _player.duration;
    await _saveProgress(
      slug: completedSlug,
      position: duration ?? _player.position,
      durationOverride: duration,
      progressOverride: 1.0,
    );

    if (!mounted) return;

    if (_sleepTimer.consumeEndOfChapter()) {
      await _player.pause();
      return;
    }

    final tracks = _latestStory?.audios ?? const <StoryMedia>[];
    final index = tracks.indexWhere((t) => t.slug == completedSlug);
    final hasNext = index >= 0 && index < tracks.length - 1;
    if (hasNext) {
      await _loadTrack(
        tracks[index + 1].slug,
        autoPlay: true,
        restoreSaved: false,
      );
    } else {
      await _player.pause();
    }
  }

  Future<void> _handleSleepTimerExpired() async {
    if (_isFadingOut || !mounted) return;
    _isFadingOut = true;
    try {
      if (_player.playing) {
        final stepDuration = Duration(
          milliseconds: _fadeDuration.inMilliseconds ~/ _fadeSteps,
        );
        for (var i = _fadeSteps - 1; i >= 0; i--) {
          if (!mounted || !_player.playing) break;
          await _player.setVolume(i / _fadeSteps);
          await Future<void>.delayed(stepDuration);
        }
        if (mounted) {
          await _player.pause();
        }
      }
      if (mounted) {
        await _player.setVolume(1.0);
      }
    } catch (_) {
      // Best-effort fade; ignore if player was disposed mid-fade.
    } finally {
      _isFadingOut = false;
    }
  }

  Future<void> _saveProgress({
    required String slug,
    required Duration position,
    Duration? durationOverride,
    double? progressOverride,
  }) async {
    if (!_signedIn || !mounted) return;
    final duration = durationOverride ?? _player.duration;
    if (duration == null || duration.inMilliseconds <= 0) return;
    final progress =
        progressOverride ??
        (position.inMilliseconds / duration.inMilliseconds).clamp(0.0, 1.0);
    _lastSavedAt = DateTime.now();
    try {
      final result = await ref
          .read(audioProgressRepositoryProvider)
          .save(
            storySlug: widget.storySlug,
            audioSlug: slug,
            progress: progress,
            positionSeconds: position.inMilliseconds / 1000,
            durationSeconds: duration.inMilliseconds / 1000,
          );
      if (!mounted) return;
      handleCompletionSignals(
        context,
        ref,
        widget.storySlug,
        storyCompleted: result.storyCompleted,
        unlockedCountry: result.unlockedCountry,
        unlockedAchievements: result.unlockedAchievements,
      );
    } catch (_) {
      // Progress is best-effort during playback; next save retries.
    }
  }

  Future<void> _saveProgressFireAndForget(
    String slug,
    Duration position,
  ) async {
    try {
      if (!_signedIn) return;
      final duration = _player.duration;
      if (duration == null || duration.inMilliseconds <= 0) return;
      final progress = (position.inMilliseconds / duration.inMilliseconds)
          .clamp(0.0, 1.0);
      await ref
          .read(audioProgressRepositoryProvider)
          .save(
            storySlug: widget.storySlug,
            audioSlug: slug,
            progress: progress,
            positionSeconds: position.inMilliseconds / 1000,
            durationSeconds: duration.inMilliseconds / 1000,
          );
    } catch (_) {
      // Guarded against exceptions during dispose.
    }
  }

  void _seekRelative(Duration delta) {
    final duration = _player.duration ?? Duration.zero;
    final targetMs = (_player.position + delta).inMilliseconds.clamp(
      0,
      duration.inMilliseconds > 0 ? duration.inMilliseconds : 0,
    );
    unawaited(_player.seek(Duration(milliseconds: targetMs)));
  }

  void _togglePlayPause() {
    if (_player.playing) {
      unawaited(_player.pause());
    } else {
      if (_player.processingState == ProcessingState.completed) {
        unawaited(_player.seek(Duration.zero));
      }
      unawaited(_player.play());
    }
  }

  Future<void> _setSpeed(double speed) async {
    setState(() => _playbackSpeed = speed);
    try {
      await _player.setSpeed(speed);
      await ref.read(playerPreferencesProvider).savePlaybackSpeed(speed);
    } catch (_) {
      // Best-effort persistence.
    }
  }

  Future<void> _openSpeedSheet() {
    return showModalBottomSheet<void>(
      context: context,
      showDragHandle: true,
      backgroundColor: Colors.white,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
      ),
      builder: (context) => SafeArea(
        top: false,
        child: Padding(
          padding: const EdgeInsets.fromLTRB(16, 0, 16, 16),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                child: Text(
                  'Playback speed',
                  style: Theme.of(context).textTheme.titleMedium,
                ),
              ),
              const SizedBox(height: 8),
              for (final speed in kPlaybackSpeeds)
                ListTile(
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(12),
                  ),
                  tileColor: _playbackSpeed == speed
                      ? AppTheme.primary.withValues(alpha: 0.08)
                      : null,
                  title: Text(
                    formatSpeedLabel(speed),
                    style: TextStyle(
                      fontWeight: _playbackSpeed == speed
                          ? FontWeight.w700
                          : FontWeight.w500,
                      color: _playbackSpeed == speed
                          ? AppTheme.primary
                          : AppTheme.foreground,
                    ),
                  ),
                  trailing: _playbackSpeed == speed
                      ? const Icon(Icons.check_rounded, color: AppTheme.primary)
                      : null,
                  onTap: () {
                    HapticFeedback.selectionClick();
                    Navigator.of(context).pop();
                    unawaited(_setSpeed(speed));
                  },
                ),
            ],
          ),
        ),
      ),
    );
  }

  Future<void> _openReadAlong() async {
    final slug = _currentSlug;
    await _player.pause();
    final position = _player.position;
    await _saveProgress(slug: slug, position: position);
    if (!mounted) return;

    // Read Along creates its own AudioPlayer and just_audio_background only
    // supports one, so release this one before navigating.
    _loadGeneration++;
    await _detachPlayerListeners();
    final released = _player;
    setState(() {
      _playerReleased = true;
      _loading = true;
    });
    await released.dispose();
    if (!mounted) return;

    await context.push('/read-along/${widget.storySlug}/$slug');

    // Give Read Along's player time to dispose after the pop transition.
    await Future<void>.delayed(const Duration(milliseconds: 600));
    if (!mounted) return;
    _player = AudioPlayer();
    _attachPlayerListeners();
    _resumePosition = position;
    setState(() => _playerReleased = false);
    await _loadTrack(slug, autoPlay: false);
  }

  void _retryLoad() {
    unawaited(_loadTrack(_currentSlug, autoPlay: true));
  }

  @override
  Widget build(BuildContext context) {
    final storyAsync = ref.watch(storyDetailProvider(widget.storySlug));

    return Scaffold(
      appBar: AppBar(title: const Text('Audiobook')),
      body: storyAsync.when(
        loading: () => const Center(child: CircularProgressIndicator()),
        error: (error, _) => ApiErrorView(
          error: error,
          onRetry: () => ref.invalidate(storyDetailProvider(widget.storySlug)),
        ),
        data: (story) {
          _latestStory = story;
          final tracks = story.audios;
          final index = tracks.indexWhere((item) => item.slug == _currentSlug);
          final currentTrack = index >= 0 ? tracks[index] : null;
          final previousSlug = index > 0 ? tracks[index - 1].slug : null;
          final nextSlug = index >= 0 && index < tracks.length - 1
              ? tracks[index + 1].slug
              : null;
          final chapterTitle = currentTrack?.title ?? story.title;
          final coverImage = story.coverImage;
          final subtitleParts = <String>[
            story.title,
            if (story.author != null && story.author!.trim().isNotEmpty)
              story.author!.trim(),
          ];

          if (_loadError != null) {
            return ApiErrorView(error: _loadError!, onRetry: _retryLoad);
          }

          if (_loading && (!_hasLoadedOnce || _playerReleased)) {
            return const Center(child: CircularProgressIndicator());
          }

          return Stack(
            fit: StackFit.expand,
            children: [
              const DecoratedBox(
                decoration: BoxDecoration(
                  gradient: LinearGradient(
                    begin: Alignment.topCenter,
                    end: Alignment.bottomCenter,
                    colors: [Color(0xFFFFF1F3), Colors.white],
                  ),
                ),
              ),
              if (coverImage != null && coverImage.isNotEmpty)
                IgnorePointer(
                  child: Opacity(
                    opacity: 0.14,
                    child: ImageFiltered(
                      imageFilter: ImageFilter.blur(sigmaX: 28, sigmaY: 28),
                      child: CachedAppImage(
                        imageUrl: coverImage,
                        fit: BoxFit.cover,
                        decodeWidth: 240,
                        diskCacheWidth: 360,
                        error: (_) => const SizedBox.shrink(),
                      ),
                    ),
                  ),
                ),
              SafeArea(
                top: false,
                child: LayoutBuilder(
                  builder: (context, constraints) => SingleChildScrollView(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 24,
                      vertical: 20,
                    ),
                    child: ConstrainedBox(
                      constraints: BoxConstraints(
                        minHeight: (constraints.maxHeight - 40).clamp(
                          0,
                          double.infinity,
                        ),
                      ),
                      child: Column(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          Column(
                            children: [
                              StreamBuilder<PlayerState>(
                                stream: _player.playerStateStream,
                                builder: (context, snapshot) {
                                  final playing =
                                      snapshot.data?.playing ?? _player.playing;
                                  return PlayerArtwork(
                                    coverImage: coverImage,
                                    isPlaying: playing,
                                    storyTitle: story.title,
                                  );
                                },
                              ),
                              const SizedBox(height: 22),
                              Text(
                                chapterTitle,
                                style: Theme.of(
                                  context,
                                ).textTheme.headlineSmall,
                                textAlign: TextAlign.center,
                                maxLines: 2,
                                overflow: TextOverflow.ellipsis,
                              ),
                              const SizedBox(height: 6),
                              Text(
                                subtitleParts.join(' · '),
                                style: Theme.of(context).textTheme.bodyMedium
                                    ?.copyWith(color: AppTheme.mutedForeground),
                                textAlign: TextAlign.center,
                                maxLines: 2,
                                overflow: TextOverflow.ellipsis,
                              ),
                              if (tracks.isNotEmpty && index >= 0) ...[
                                const SizedBox(height: 6),
                                Text(
                                  'Track ${index + 1} of ${tracks.length}',
                                  style: Theme.of(context).textTheme.bodySmall
                                      ?.copyWith(
                                        color: AppTheme.mutedForeground,
                                        fontWeight: FontWeight.w600,
                                        fontFeatures: const [
                                          FontFeature.tabularFigures(),
                                        ],
                                      ),
                                ),
                              ],
                            ],
                          ),
                          const SizedBox(height: 20),
                          Column(
                            children: [
                              StreamBuilder<Duration>(
                                stream: _player.positionStream,
                                builder: (context, posSnapshot) {
                                  return StreamBuilder<Duration>(
                                    stream: _player.bufferedPositionStream,
                                    builder: (context, bufSnapshot) {
                                      return PlayerSeekBar(
                                        position:
                                            posSnapshot.data ??
                                            _player.position,
                                        bufferedPosition:
                                            bufSnapshot.data ??
                                            _player.bufferedPosition,
                                        duration:
                                            _player.duration ?? Duration.zero,
                                        onSeek: (target) =>
                                            unawaited(_player.seek(target)),
                                      );
                                    },
                                  );
                                },
                              ),
                              const SizedBox(height: 12),
                              StreamBuilder<PlayerState>(
                                stream: _player.playerStateStream,
                                builder: (context, snapshot) {
                                  final state = snapshot.data;
                                  final playing =
                                      state?.playing ?? _player.playing;
                                  final processing =
                                      state?.processingState ??
                                      _player.processingState;
                                  final buffering =
                                      processing == ProcessingState.loading ||
                                      processing == ProcessingState.buffering;
                                  return PlayerControls(
                                    isPlaying: playing,
                                    isBuffering: buffering,
                                    hasPrevious: previousSlug != null,
                                    hasNext: nextSlug != null,
                                    onPrevious: () {
                                      if (previousSlug != null) {
                                        unawaited(_switchTrack(previousSlug, restoreSaved: false));
                                      }
                                    },
                                    onRewind15: () => _seekRelative(
                                      const Duration(seconds: -15),
                                    ),
                                    onTogglePlay: _togglePlayPause,
                                    onForward30: () => _seekRelative(
                                      const Duration(seconds: 30),
                                    ),
                                    onNext: () {
                                      if (nextSlug != null) {
                                        unawaited(_switchTrack(nextSlug, restoreSaved: false));
                                      }
                                    },
                                  );
                                },
                              ),
                              const SizedBox(height: 20),
                              Row(
                                mainAxisAlignment:
                                    MainAxisAlignment.spaceEvenly,
                                children: [
                                  _SecondaryActionButton(
                                    icon: Icons.speed_rounded,
                                    label: formatSpeedLabel(_playbackSpeed),
                                    tooltip: 'Playback speed',
                                    active:
                                        _playbackSpeed != kDefaultPlaybackSpeed,
                                    onTap: () => unawaited(_openSpeedSheet()),
                                  ),
                                  ListenableBuilder(
                                    listenable: _sleepTimer,
                                    builder: (context, _) {
                                      final String label;
                                      if (_sleepTimer.mode ==
                                              SleepTimerMode.countdown &&
                                          _sleepTimer.remaining != null) {
                                        label = formatDuration(
                                          _sleepTimer.remaining!,
                                        );
                                      } else if (_sleepTimer.isEndOfChapter) {
                                        label = 'End';
                                      } else {
                                        label = 'Sleep';
                                      }
                                      return _SecondaryActionButton(
                                        icon: Icons.bedtime_outlined,
                                        label: label,
                                        tooltip: 'Sleep timer',
                                        active: _sleepTimer.isActive,
                                        tabular:
                                            _sleepTimer.mode ==
                                            SleepTimerMode.countdown,
                                        onTap: () => unawaited(
                                          showSleepTimerSheet(
                                            context: context,
                                            controller: _sleepTimer,
                                          ),
                                        ),
                                      );
                                    },
                                  ),
                                  _SecondaryActionButton(
                                    icon: Icons.queue_music_rounded,
                                    label: 'Tracks',
                                    tooltip: 'Track list',
                                    active: false,
                                    onTap: () => unawaited(
                                      showTrackListSheet(
                                        context: context,
                                        tracks: tracks,
                                        currentSlug: _currentSlug,
                                        isPlaying: _player.playing,
                                        onSelectTrack: (slug) =>
                                            unawaited(_switchTrack(slug)),
                                      ),
                                    ),
                                  ),
                                ],
                              ),
                              if (currentTrack?.readAlongAvailable ??
                                  false) ...[
                                const SizedBox(height: 16),
                                Semantics(
                                  button: true,
                                  label: 'Open Read along',
                                  child: OutlinedButton.icon(
                                    onPressed: () {
                                      HapticFeedback.selectionClick();
                                      unawaited(_openReadAlong());
                                    },
                                    icon: const Icon(
                                      Icons.menu_book_rounded,
                                      size: 18,
                                    ),
                                    label: const Text('Read along'),
                                    style: OutlinedButton.styleFrom(
                                      foregroundColor: AppTheme.foreground,
                                      side: const BorderSide(
                                        color: AppTheme.border,
                                      ),
                                      shape: RoundedRectangleBorder(
                                        borderRadius: BorderRadius.circular(
                                          999,
                                        ),
                                      ),
                                      padding: const EdgeInsets.symmetric(
                                        horizontal: 20,
                                        vertical: 10,
                                      ),
                                    ),
                                  ),
                                ),
                              ],
                            ],
                          ),
                        ],
                      ),
                    ),
                  ),
                ),
              ),
            ],
          );
        },
      ),
    );
  }
}

class _SecondaryActionButton extends StatelessWidget {
  const _SecondaryActionButton({
    required this.icon,
    required this.label,
    required this.tooltip,
    required this.active,
    required this.onTap,
    this.tabular = false,
  });

  final IconData icon;
  final String label;
  final String tooltip;
  final bool active;
  final VoidCallback onTap;
  final bool tabular;

  @override
  Widget build(BuildContext context) {
    final color = active ? AppTheme.primary : AppTheme.foreground;
    return Semantics(
      button: true,
      label: '$tooltip: $label',
      child: Tooltip(
        message: tooltip,
        child: InkWell(
          borderRadius: BorderRadius.circular(12),
          onTap: () {
            HapticFeedback.selectionClick();
            onTap();
          },
          child: Container(
            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
            decoration: BoxDecoration(
              color: active
                  ? AppTheme.primary.withValues(alpha: 0.1)
                  : AppTheme.muted.withValues(alpha: 0.7),
              borderRadius: BorderRadius.circular(12),
              border: Border.all(
                color: active
                    ? AppTheme.primary.withValues(alpha: 0.3)
                    : AppTheme.border,
              ),
            ),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                Icon(icon, size: 18, color: color),
                const SizedBox(width: 6),
                Text(
                  label,
                  style: Theme.of(context).textTheme.labelMedium?.copyWith(
                    color: color,
                    fontWeight: FontWeight.w600,
                    fontFeatures: tabular
                        ? const [FontFeature.tabularFigures()]
                        : null,
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
