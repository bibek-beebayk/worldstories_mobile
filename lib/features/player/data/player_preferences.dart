import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:shared_preferences/shared_preferences.dart';

const List<double> kPlaybackSpeeds = [0.75, 1.0, 1.25, 1.5, 1.75, 2.0];
const double kDefaultPlaybackSpeed = 1.0;

String formatSpeedLabel(double speed) {
  if (speed == speed.roundToDouble()) {
    return '${speed.toStringAsFixed(1)}x';
  }
  final twoDecimals = speed.toStringAsFixed(2);
  if (twoDecimals.endsWith('0')) {
    return '${speed.toStringAsFixed(1)}x';
  }
  return '${twoDecimals}x';
}

final playerPreferencesProvider = Provider<PlayerPreferences>(
  (ref) => const PlayerPreferences(),
);

final class PlayerPreferences {
  const PlayerPreferences();

  static const _speedKey = 'audiobook_playback_speed';

  Future<double> readPlaybackSpeed() async {
    final prefs = await SharedPreferences.getInstance();
    final saved = prefs.getDouble(_speedKey);
    if (saved != null && kPlaybackSpeeds.contains(saved)) {
      return saved;
    }
    return kDefaultPlaybackSpeed;
  }

  Future<void> savePlaybackSpeed(double speed) async {
    final normalized = kPlaybackSpeeds.contains(speed)
        ? speed
        : kDefaultPlaybackSpeed;
    final prefs = await SharedPreferences.getInstance();
    await prefs.setDouble(_speedKey, normalized);
  }
}
