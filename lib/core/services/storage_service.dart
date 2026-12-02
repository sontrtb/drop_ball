import 'package:shared_preferences/shared_preferences.dart';

import '../models/saved_game_state.dart';

/// Handles offline persistence for Best Score, Sound settings, and Saved Game.
class StorageService {
  static const String _bestScoreKey = 'drop_ball_best_score';
  static const String _soundEnabledKey = 'drop_ball_sound_enabled';
  static const String _savedGameKey = 'drop_ball_saved_game';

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

  SavedGameState? loadSavedGame() {
    final raw = _prefs?.getString(_savedGameKey);
    return SavedGameState.tryParse(raw);
  }

  bool hasSavedGame() => loadSavedGame() != null;

  Future<void> saveGameState(SavedGameState state) async {
    await _prefs?.setString(_savedGameKey, state.toJsonString());
  }

  Future<void> clearSavedGame() async {
    await _prefs?.remove(_savedGameKey);
  }
}
