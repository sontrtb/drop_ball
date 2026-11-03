import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';

import 'storage_service.dart';

/// Manages sound state and haptic feedback.
/// Designed so audio asset playback (e.g. via flame_audio) can be plugged into
/// the event hooks without modifying gameplay or UI code.
class SoundService {
  SoundService(this._storageService)
    : soundEnabledNotifier = ValueNotifier<bool>(
        _storageService.isSoundEnabled(),
      );

  final StorageService _storageService;
  final ValueNotifier<bool> soundEnabledNotifier;

  bool get isSoundEnabled => soundEnabledNotifier.value;

  Future<void> toggleSound() async {
    final next = !isSoundEnabled;
    soundEnabledNotifier.value = next;
    await _storageService.setSoundEnabled(next);
    if (next) {
      playButton();
    }
  }

  void playButton() {
    if (!isSoundEnabled) return;
    HapticFeedback.selectionClick();
  }

  void playBounce() {
    if (!isSoundEnabled) return;
    HapticFeedback.lightImpact();
  }

  void playPickup() {
    if (!isSoundEnabled) return;
    HapticFeedback.mediumImpact();
  }

  void playHurt() {
    if (!isSoundEnabled) return;
    HapticFeedback.heavyImpact();
  }

  void playGameOver() {
    if (!isSoundEnabled) return;
    HapticFeedback.vibrate();
  }
}
