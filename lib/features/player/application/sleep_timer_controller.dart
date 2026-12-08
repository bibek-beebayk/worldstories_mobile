import 'dart:async';

import 'package:flutter/foundation.dart';

enum SleepTimerMode { off, countdown, endOfChapter }

typedef SleepTimerFactory =
    Timer Function(Duration duration, void Function() callback);

typedef ClockNow = DateTime Function();

/// Manages the audiobook sleep timer countdown and "end of chapter" mode.
/// Accepts an injectable [timerFactory] and [now] clock for deterministic unit tests.
class SleepTimerController extends ChangeNotifier {
  SleepTimerController({
    required this.onExpired,
    SleepTimerFactory? timerFactory,
    ClockNow? now,
  }) : _timerFactory =
           timerFactory ??
           ((duration, callback) =>
               Timer.periodic(duration, (_) => callback())),
       _now = now ?? DateTime.now;

  final VoidCallback onExpired;
  final SleepTimerFactory _timerFactory;
  final ClockNow _now;

  SleepTimerMode _mode = SleepTimerMode.off;
  DateTime? _endsAt;
  Duration? _remaining;
  Timer? _timer;

  SleepTimerMode get mode => _mode;
  bool get isActive => _mode != SleepTimerMode.off;
  bool get isEndOfChapter => _mode == SleepTimerMode.endOfChapter;
  Duration? get remaining => _remaining;

  void startCountdown(Duration duration) {
    _cancelTimer();
    if (duration <= Duration.zero) {
      _mode = SleepTimerMode.off;
      _endsAt = null;
      _remaining = null;
      notifyListeners();
      onExpired();
      return;
    }
    _mode = SleepTimerMode.countdown;
    _endsAt = _now().add(duration);
    _remaining = duration;
    _timer = _timerFactory(const Duration(seconds: 1), _handleTick);
    notifyListeners();
  }

  void setEndOfChapter() {
    _cancelTimer();
    _mode = SleepTimerMode.endOfChapter;
    _endsAt = null;
    _remaining = null;
    notifyListeners();
  }

  void cancel() {
    if (_mode == SleepTimerMode.off && _timer == null) return;
    _cancelTimer();
    _mode = SleepTimerMode.off;
    _endsAt = null;
    _remaining = null;
    notifyListeners();
  }

  /// Called when the current chapter finishes playing.
  /// Returns `true` if the sleep timer was set to end-of-chapter and consumed
  /// the event (so the player should stop instead of auto-advancing).
  bool consumeEndOfChapter() {
    if (_mode != SleepTimerMode.endOfChapter) return false;
    cancel();
    return true;
  }

  void _handleTick() {
    final endsAt = _endsAt;
    if (_mode != SleepTimerMode.countdown || endsAt == null) {
      _cancelTimer();
      return;
    }
    final left = endsAt.difference(_now());
    if (left <= Duration.zero) {
      _cancelTimer();
      _mode = SleepTimerMode.off;
      _endsAt = null;
      _remaining = null;
      notifyListeners();
      onExpired();
      return;
    }
    _remaining = left;
    notifyListeners();
  }

  void _cancelTimer() {
    _timer?.cancel();
    _timer = null;
  }

  @override
  void dispose() {
    _cancelTimer();
    super.dispose();
  }
}
