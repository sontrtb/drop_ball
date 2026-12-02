import 'dart:async';

import 'package:flame_audio/flame_audio.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';

import '../constants/game_constants.dart';
import 'storage_service.dart';

/// Manages sound playback, audio caching, and haptic feedback.
class SoundService {
  SoundService(this._storageService)
    : soundEnabledNotifier = ValueNotifier<bool>(
        _storageService.isSoundEnabled(),
      );

  final StorageService _storageService;
  final ValueNotifier<bool> soundEnabledNotifier;
  bool _initialized = false;

  bool get isSoundEnabled => soundEnabledNotifier.value;

  /// Configures the audio asset prefix and preloads SFX files.
  Future<void> init() async {
    if (_initialized) return;
    _initialized = true;
    try {
      FlameAudio.audioCache.prefix = 'assets/audios/';
      await FlameAudio.audioCache.loadAll([
        GameConstants.ballTapSound,
        GameConstants.skillPickupSound,
        GameConstants.ballDropSound,
        GameConstants.gameOverSound,
      ]);
    } catch (_) {
      // Ignore audio preload failures in headless/test environments.
    }
  }

  Future<void> toggleSound() async {
    final next = !isSoundEnabled;
    soundEnabledNotifier.value = next;
    await _storageService.setSoundEnabled(next);
    if (next) {
      playButton();
    }
  }

  void _playSfx(String fileName, {double volume = 1.0}) {
    if (!isSoundEnabled) return;
    unawaited(_playSfxAsync(fileName, volume));
  }

  Future<void> _playSfxAsync(String fileName, double volume) async {
    try {
      if (!_initialized) {
        FlameAudio.audioCache.prefix = 'assets/audios/';
      }
      await FlameAudio.play(fileName, volume: volume);
    } catch (_) {
      // Ignore audio errors when platform channels are unavailable.
    }
  }

  void playButton() {
    if (!isSoundEnabled) return;
    HapticFeedback.selectionClick();
  }

  void playBounce() {
    if (!isSoundEnabled) return;
    HapticFeedback.lightImpact();
    _playSfx(GameConstants.ballTapSound, volume: 0.85);
  }

  void playPickup() {
    if (!isSoundEnabled) return;
    HapticFeedback.mediumImpact();
    _playSfx(GameConstants.skillPickupSound, volume: 0.9);
  }

  void playBallDrop() {
    if (!isSoundEnabled) return;
    HapticFeedback.heavyImpact();
    _playSfx(GameConstants.ballDropSound, volume: 0.9);
  }

  void playHurt() {
    if (!isSoundEnabled) return;
    HapticFeedback.heavyImpact();
  }

  void playGameOver() {
    if (!isSoundEnabled) return;
    HapticFeedback.vibrate();
    _playSfx(GameConstants.gameOverSound, volume: 0.9);
  }
}
