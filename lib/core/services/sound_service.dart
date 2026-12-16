import 'dart:async';

import 'package:flame_audio/flame_audio.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';

import '../constants/game_constants.dart';
import 'storage_service.dart';

class _SfxPool {
  _SfxPool(this.players);

  final List<AudioPlayer> players;
  int nextIndex = 0;

  AudioPlayer nextPlayer() {
    final player = players[nextIndex];
    nextIndex = (nextIndex + 1) % players.length;
    return player;
  }
}

/// Manages sound playback, bounded audio player pools, and haptic feedback.
class SoundService {
  SoundService(this._storageService)
    : soundEnabledNotifier = ValueNotifier<bool>(
        _storageService.isSoundEnabled(),
      );

  static const Map<String, int> _poolSizes = {
    GameConstants.ballTapSound: 3,
    GameConstants.skillPickupSound: 2,
    GameConstants.ballDropSound: 1,
    GameConstants.gameOverSound: 1,
  };

  static const Map<String, double> _defaultVolumes = {
    GameConstants.ballTapSound: 0.85,
    GameConstants.skillPickupSound: 0.9,
    GameConstants.ballDropSound: 0.9,
    GameConstants.gameOverSound: 0.9,
  };

  static const int _bounceDebounceMs = 40;

  static final AudioContext _sfxAudioContext = AudioContextConfig(
    focus: AudioContextConfigFocus.mixWithOthers,
  ).build();

  final StorageService _storageService;
  final ValueNotifier<bool> soundEnabledNotifier;
  final Map<String, _SfxPool> _pools = {};
  final Map<String, Future<_SfxPool?>> _poolInitFutures = {};
  final Stopwatch _bounceStopwatch = Stopwatch()..start();

  bool _initialized = false;
  bool _disposed = false;
  int _lastBounceMs = -_bounceDebounceMs;

  bool get isSoundEnabled => soundEnabledNotifier.value;

  @visibleForTesting
  int get pooledPlayerCount =>
      _pools.values.fold(0, (sum, pool) => sum + pool.players.length);

  /// Configures the audio asset prefix, preloads SFX files, and warms up
  /// bounded reusable [AudioPlayer] pools.
  Future<void> init() async {
    if (_initialized || _disposed) return;
    _initialized = true;
    try {
      FlameAudio.audioCache.prefix = 'assets/audios/';
      await FlameAudio.audioCache.loadAll([
        GameConstants.ballTapSound,
        GameConstants.skillPickupSound,
        GameConstants.ballDropSound,
        GameConstants.gameOverSound,
      ]);
      await Future.wait(
        _poolSizes.keys.map(_ensurePool),
      );
    } catch (_) {
      // Ignore audio preload failures in headless/test environments.
    }
  }

  Future<_SfxPool?> _ensurePool(String fileName) {
    final existing = _pools[fileName];
    if (existing != null) return Future.value(existing);
    if (_disposed) return Future.value(null);

    return _poolInitFutures.putIfAbsent(fileName, () async {
      try {
        if (!_initialized) {
          FlameAudio.audioCache.prefix = 'assets/audios/';
        }
        final count = _poolSizes[fileName] ?? 1;
        final volume = _defaultVolumes[fileName] ?? 1.0;
        final players = <AudioPlayer>[];
        for (var i = 0; i < count; i++) {
          if (_disposed) break;
          final player = await _createPoolPlayer(fileName, volume);
          if (player != null) {
            players.add(player);
          }
        }
        if (_disposed || players.isEmpty) {
          for (final p in players) {
            unawaited(p.dispose().catchError((_) {}));
          }
          return null;
        }
        final pool = _SfxPool(players);
        _pools[fileName] = pool;
        return pool;
      } catch (_) {
        return null;
      } finally {
        _poolInitFutures.remove(fileName);
      }
    });
  }

  Future<AudioPlayer?> _createPoolPlayer(String fileName, double volume) async {
    AudioPlayer? player;
    try {
      player = AudioPlayer();
      player.audioCache = FlameAudio.audioCache;
      // Disable per-frame FramePositionUpdater callbacks/channel polling for SFX.
      player.positionUpdater = null;
      await player.setAudioContext(_sfxAudioContext);
      await player.setPlayerMode(PlayerMode.lowLatency);
      await player.setReleaseMode(ReleaseMode.stop);
      await player.setSource(AssetSource(fileName));
      await player.setVolume(volume);
      return player;
    } catch (_) {
      if (player != null) {
        unawaited(player.dispose().catchError((_) {}));
      }
      return null;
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
    if (!isSoundEnabled || _disposed) return;
    unawaited(_playSfxAsync(fileName, volume));
  }

  Future<void> _playSfxAsync(String fileName, double volume) async {
    try {
      final pool = await _ensurePool(fileName);
      if (pool == null || _disposed) return;
      final player = pool.nextPlayer();
      if (player.state == PlayerState.playing) {
        await player.stop();
      }
      if ((player.volume - volume).abs() > 0.01) {
        await player.setVolume(volume);
      }
      await player.resume();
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
    final nowMs = _bounceStopwatch.elapsedMilliseconds;
    if (nowMs - _lastBounceMs < _bounceDebounceMs) return;
    _lastBounceMs = nowMs;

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

  /// Releases all pooled [AudioPlayer] instances.
  Future<void> dispose() async {
    _disposed = true;
    final allPlayers = _pools.values.expand((p) => p.players).toList();
    _pools.clear();
    _poolInitFutures.clear();
    await Future.wait(
      allPlayers.map((p) => p.dispose().catchError((_) {})),
    );
  }
}
