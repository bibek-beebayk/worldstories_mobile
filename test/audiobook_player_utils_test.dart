import 'dart:async';

import 'package:flutter_test/flutter_test.dart';
import 'package:worldstories_mobile/features/player/application/sleep_timer_controller.dart';
import 'package:worldstories_mobile/features/player/data/player_preferences.dart';
import 'package:worldstories_mobile/features/player/presentation/format_duration.dart';

class _FakeTimer implements Timer {
  _FakeTimer(this.onTick);

  final void Function() onTick;
  bool cancelled = false;
  int _tick = 0;

  void fire() {
    if (cancelled) return;
    _tick++;
    onTick();
  }

  @override
  void cancel() {
    cancelled = true;
  }

  @override
  bool get isActive => !cancelled;

  @override
  int get tick => _tick;
}

void main() {
  group('formatDuration', () {
    test('formats zero and sub-minute durations as mm:ss', () {
      expect(formatDuration(Duration.zero), '00:00');
      expect(formatDuration(const Duration(seconds: 7)), '00:07');
      expect(formatDuration(const Duration(seconds: 59)), '00:59');
    });

    test('formats minutes and seconds under one hour as mm:ss', () {
      expect(formatDuration(const Duration(minutes: 3, seconds: 5)), '03:05');
      expect(formatDuration(const Duration(minutes: 59, seconds: 59)), '59:59');
    });

    test('formats durations of an hour or more as h:mm:ss', () {
      expect(formatDuration(const Duration(hours: 1)), '1:00:00');
      expect(
        formatDuration(const Duration(hours: 2, minutes: 4, seconds: 9)),
        '2:04:09',
      );
      expect(
        formatDuration(const Duration(hours: 12, minutes: 34, seconds: 56)),
        '12:34:56',
      );
    });

    test('clamps negative durations to 00:00', () {
      expect(formatDuration(const Duration(seconds: -5)), '00:00');
    });
  });

  group('playback speeds', () {
    test('exposes the expected ordered speed options and labels', () {
      expect(kPlaybackSpeeds, [0.75, 1.0, 1.25, 1.5, 1.75, 2.0]);
      expect(kPlaybackSpeeds, contains(kDefaultPlaybackSpeed));
      expect(kPlaybackSpeeds.map(formatSpeedLabel).toList(), [
        '0.75x',
        '1.0x',
        '1.25x',
        '1.5x',
        '1.75x',
        '2.0x',
      ]);
    });
  });

  group('SleepTimerController', () {
    test('counts down and invokes onExpired when remaining reaches zero', () {
      var now = DateTime(2026, 12, 8, 20, 0, 0);
      _FakeTimer? activeTimer;
      var expiredCount = 0;

      final controller = SleepTimerController(
        onExpired: () => expiredCount++,
        now: () => now,
        timerFactory: (_, callback) {
          final timer = _FakeTimer(callback);
          activeTimer = timer;
          return timer;
        },
      );

      expect(controller.mode, SleepTimerMode.off);
      expect(controller.isActive, isFalse);

      controller.startCountdown(const Duration(seconds: 3));
      expect(controller.mode, SleepTimerMode.countdown);
      expect(controller.isActive, isTrue);
      expect(controller.remaining, const Duration(seconds: 3));

      now = now.add(const Duration(seconds: 1));
      activeTimer!.fire();
      expect(controller.remaining, const Duration(seconds: 2));
      expect(expiredCount, 0);

      now = now.add(const Duration(seconds: 2));
      activeTimer!.fire();
      expect(expiredCount, 1);
      expect(controller.mode, SleepTimerMode.off);
      expect(controller.remaining, isNull);
      expect(activeTimer!.cancelled, isTrue);

      controller.dispose();
    });

    test('cancel stops countdown without invoking onExpired', () {
      var now = DateTime(2026, 12, 8, 20, 0, 0);
      _FakeTimer? activeTimer;
      var expiredCount = 0;

      final controller = SleepTimerController(
        onExpired: () => expiredCount++,
        now: () => now,
        timerFactory: (_, callback) {
          final timer = _FakeTimer(callback);
          activeTimer = timer;
          return timer;
        },
      );

      controller.startCountdown(const Duration(minutes: 15));
      controller.cancel();
      expect(controller.mode, SleepTimerMode.off);
      expect(activeTimer!.cancelled, isTrue);

      now = now.add(const Duration(minutes: 20));
      activeTimer!.fire();
      expect(expiredCount, 0);

      controller.dispose();
    });

    test('endOfChapter consumes chapter completion once and resets to off', () {
      var expiredCount = 0;
      final controller = SleepTimerController(onExpired: () => expiredCount++);

      expect(controller.consumeEndOfChapter(), isFalse);

      controller.setEndOfChapter();
      expect(controller.isEndOfChapter, isTrue);
      expect(controller.isActive, isTrue);

      expect(controller.consumeEndOfChapter(), isTrue);
      expect(controller.mode, SleepTimerMode.off);
      expect(controller.consumeEndOfChapter(), isFalse);
      expect(expiredCount, 0);

      controller.dispose();
    });
  });
}
