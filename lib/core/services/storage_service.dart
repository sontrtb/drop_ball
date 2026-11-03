import 'package:shared_preferences/shared_preferences.dart';

/// Handles offline persistence for Best Score and Sound settings.
class StorageService {
  static const String _bestScoreKey = 'drop_ball_best_score';
  static const String _soundEnabledKey = 'drop_ball_sound_enabled';

  SharedPreferences? _prefs;

  Future<void> init() async {
    _prefs ??= await SharedPreferences.getInstance();
  }

  int getBestScore() {
    return _prefs?.getInt(_bestScoreKey) ?? 0;
  }

  Future<bool> saveBestScoreIfHigher(int score) async {
    final currentBest = getBestScore();
    if (score > currentBest) {
      await _prefs?.setInt(_bestScoreKey, score);
      return true;
    }
    return false;
  }

  bool isSoundEnabled() {
    return _prefs?.getBool(_soundEnabledKey) ?? true;
  }

  Future<void> setSoundEnabled(bool enabled) async {
    await _prefs?.setBool(_soundEnabledKey, enabled);
  }
}
