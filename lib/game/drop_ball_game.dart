import 'dart:async';
import 'dart:math';
import 'dart:ui' show AppLifecycleState;
import 'package:flame/game.dart';
import 'package:flutter/material.dart' show Color, ValueNotifier;

import '../core/constants/game_constants.dart';
import '../core/models/saved_game_state.dart';
import '../core/services/ad_service.dart';
import '../core/services/sound_service.dart';
import '../core/services/storage_service.dart';
import 'components/background_grid_component.dart';
import 'components/ball_component.dart';
import 'components/ceiling_hazard_component.dart';
import 'components/floating_text_component.dart';
import 'components/items/item_component.dart';
import 'components/items/item_effect.dart';
import 'components/platform_component.dart';
import 'components/safety_net_component.dart';

enum GameState { menu, playing, paused, gameOver }

/// Immutable snapshot of an active item effect for dynamic HUD rendering.
class ActiveEffectStatus {
  const ActiveEffectStatus({
    required this.id,
    required this.imageAsset,
    required this.color,
    required this.progress,
    this.isOneShot = false,
  });

  final String id;
  final String imageAsset;
  final Color color;
  final double progress;
  final bool isOneShot;
}

/// Core FlameGame implementation for DROP BALL.
class DropBallGame extends FlameGame with HasCollisionDetection {
  DropBallGame({
    required this.storageService,
    required this.soundService,
    AdService? adService,
    ItemRegistry? itemRegistry,
    Random? random,
  }) : adService = adService ?? AdService(),
       itemRegistry = itemRegistry ?? ItemRegistry(),
       _random = random ?? Random(),
       bestScoreNotifier = ValueNotifier<int>(storageService.getBestScore()),
       hasSavedGameNotifier = ValueNotifier<bool>(
         storageService.hasSavedGame(),
       ),
       savedScoreNotifier = ValueNotifier<int>(
         storageService.loadSavedGame()?.score ?? 0,
       );

  final StorageService storageService;
  final SoundService soundService;
  final AdService adService;
  final ItemRegistry itemRegistry;
  final Random _random;

  // Reactive HUD & UI notifiers
  final ValueNotifier<int> scoreNotifier = ValueNotifier<int>(0);
  final ValueNotifier<int> livesNotifier = ValueNotifier<int>(
    GameConstants.initialLives,
  );
  final ValueNotifier<int> bestScoreNotifier;
  final ValueNotifier<bool> hasSavedGameNotifier;
  final ValueNotifier<int> savedScoreNotifier;
  final ValueNotifier<double> slowMoProgressNotifier = ValueNotifier<double>(
    0.0,
  );
  final ValueNotifier<double> armorProgressNotifier = ValueNotifier<double>(
    0.0,
  );
  final ValueNotifier<List<ActiveEffectStatus>> activeEffectsNotifier =
      ValueNotifier<List<ActiveEffectStatus>>(const []);
  final ValueNotifier<bool> isNewBestNotifier = ValueNotifier<bool>(false);
  final ValueNotifier<GameState> stateNotifier = ValueNotifier<GameState>(
    GameState.menu,
  );

  GameState _state = GameState.menu;
  GameState get state => _state;
  bool get isPlaying => _state == GameState.playing;
  SavedGameState? _pendingSavedState;

  void _setState(GameState next) {
    _state = next;
    stateNotifier.value = next;
  }

  late final BallComponent ball;
  late final CeilingHazardComponent ceilingHazard;
  late final SafetyNetComponent safetyNet;

  static const double _autoSaveIntervalSeconds = 5.0;
  static const double _effectsHudSyncInterval = 0.066;

  double _baseScrollSpeed = GameConstants.initialScrollSpeed;
  double _slowMoTimer = 0.0;
  double _armorTimer = 0.0;
  double _doubleScoreTimer = 0.0;
  double _magnetTimer = 0.0;
  double _swiftTimer = 0.0;
  bool _hasSafetyNet = false;
  double _distanceSinceLastSpawn = 0.0;
  int _consecutiveHazards = 0;
  double _autoSaveTimer = 0.0;
  double _effectsHudSyncTimer = 0.0;
  bool _isSaving = false;

  bool _leftPressed = false;
  bool _rightPressed = false;
  double _preferredDirection = 0.0;

  /// Current time scale multiplier (reduced when Slow Motion is active).
  double get timeScale =>
      _slowMoTimer > 0 ? GameConstants.slowMotionMultiplier : 1.0;

  /// Whether the Armor effect is currently active.
  bool get isArmorActive => _armorTimer > 0;

  /// Whether Double Score (2X) is currently active.
  bool get isDoubleScoreActive => _doubleScoreTimer > 0;

  /// Whether Magnet is currently active.
  bool get isMagnetActive => _magnetTimer > 0;

  /// Whether Swift movement is currently active.
  bool get isSwiftActive => _swiftTimer > 0;

  /// Whether the one-time Safety Net barrier is currently armed.
  bool get hasSafetyNet => _hasSafetyNet;

  /// Whether at least one hazard platform is currently visible on screen.
  bool get hasHazardPlatformsOnScreen => children
      .whereType<PlatformComponent>()
      .any(
        (p) =>
            p.isHazard &&
            p.position.y >= GameConstants.ceilingHeight &&
            p.position.y <= size.y,
      );

  /// Effective upward scroll speed of platforms & items.
  double get effectiveScrollSpeed => _baseScrollSpeed * timeScale;

  /// Current base scroll speed before slow-motion scaling.
  double get baseScrollSpeed => _baseScrollSpeed;

  @override
  Future<void> onLoad() async {
    await super.onLoad();

    // Preload booster item images so spawning has no frame hitch.
    for (final effect in itemRegistry.effects) {
      try {
        await images.load(effect.flameImagePath);
      } catch (_) {
        // Ignore in headless unit tests without an active asset bundle.
      }
    }

    add(BackgroundGridComponent());
    ceilingHazard = CeilingHazardComponent();
    add(ceilingHazard);

    safetyNet = SafetyNetComponent();
    add(safetyNet);

    ball = BallComponent();
    add(ball);

    final saved = storageService.loadSavedGame();
    if (saved != null) {
      scoreNotifier.value = saved.score;
      livesNotifier.value = saved.lives.clamp(1, GameConstants.maxLives);
      _setState(GameState.paused);
      if (size.x > 0 && size.y > 0) {
        _applySavedState(saved);
      } else {
        _pendingSavedState = saved;
      }
    } else {
      _setState(GameState.menu);
      _spawnPreviewScene();
    }
  }

  @override
  void onGameResize(Vector2 size) {
    super.onGameResize(size);
    final pending = _pendingSavedState;
    if (pending != null && size.x > 0 && size.y > 0 && isLoaded) {
      _pendingSavedState = null;
      _applySavedState(pending);
    }
  }

  void _spawnPreviewScene() {
    _clearEntities();
    if (size.x <= 0 || size.y <= 0) return;

    final startWidth = size.x * 0.24;
    final startX = (size.x - startWidth) / 2;
    final startY = size.y * 0.45;

    add(
      PlatformComponent(
        position: Vector2(startX, startY),
        size: Vector2(startWidth, GameConstants.platformHeight),
        isScored: true,
      ),
    );
    ball.resetState(
      Vector2(size.x / 2, startY - ball.radius),
      withInvulnerability: false,
    );
  }

  /// Starts or restarts a gameplay session.
  void startGame() {
    soundService.playButton();
    adService.loadInterstitialAd();
    unawaited(clearSavedGame());

    scoreNotifier.value = 0;
    livesNotifier.value = GameConstants.initialLives;
    isNewBestNotifier.value = false;

    _baseScrollSpeed = GameConstants.initialScrollSpeed;
    _resetEffects();
    _distanceSinceLastSpawn = 0.0;
    _consecutiveHazards = 0;
    _autoSaveTimer = 0.0;
    _effectsHudSyncTimer = 0.0;
    _leftPressed = false;
    _rightPressed = false;
    ball.moveDirection = 0.0;

    _pendingSavedState = null;
    _clearEntities();
    _populateInitialPlatforms();

    _setState(GameState.playing);
    _setOverlays(
      add: GameConstants.hudOverlay,
      remove: const [
        GameConstants.pauseOverlay,
        GameConstants.gameOverOverlay,
      ],
    );
  }

  /// Restores and continues a previously saved gameplay session.
  /// Falls back to [startGame] if no valid saved session exists.
  bool continueGame() {
    if (_state == GameState.paused &&
        _pendingSavedState == null &&
        storageService.hasSavedGame()) {
      resumeGame();
      return true;
    }

    final saved = _pendingSavedState ?? storageService.loadSavedGame();
    _pendingSavedState = null;
    if (saved == null || size.x <= 0 || size.y <= 0) {
      startGame();
      return false;
    }

    soundService.playButton();
    adService.loadInterstitialAd();
    _applySavedState(saved);

    _setState(GameState.playing);
    _setOverlays(
      add: GameConstants.hudOverlay,
      remove: const [
        GameConstants.pauseOverlay,
        GameConstants.gameOverOverlay,
      ],
    );
    return true;
  }

  void _applySavedState(SavedGameState saved) {
    scoreNotifier.value = saved.score;
    livesNotifier.value = saved.lives.clamp(1, GameConstants.maxLives);
    isNewBestNotifier.value = false;

    _baseScrollSpeed = saved.baseScrollSpeed.clamp(
      GameConstants.initialScrollSpeed,
      GameConstants.maxScrollSpeed,
    );
    _distanceSinceLastSpawn = saved.distanceSinceLastSpawn;
    _consecutiveHazards = saved.consecutiveHazards;
    _autoSaveTimer = 0.0;

    _slowMoTimer = max(0.0, saved.slowMoTimer);
    _armorTimer = max(0.0, saved.armorTimer);
    _doubleScoreTimer = max(0.0, saved.doubleScoreTimer);
    _magnetTimer = max(0.0, saved.magnetTimer);
    _swiftTimer = max(0.0, saved.swiftTimer);
    _hasSafetyNet = saved.hasSafetyNet;
    slowMoProgressNotifier.value = _slowMoTimer > 0
        ? (_slowMoTimer / GameConstants.slowMotionDuration).clamp(0.0, 1.0)
        : 0.0;
    armorProgressNotifier.value = _armorTimer > 0
        ? (_armorTimer / GameConstants.armorDuration).clamp(0.0, 1.0)
        : 0.0;
    _syncActiveEffects();

    _leftPressed = false;
    _rightPressed = false;
    ball.moveDirection = 0.0;

    _clearEntities();

    final scaleX = saved.screenWidth > 0 ? size.x / saved.screenWidth : 1.0;
    final scaleY = saved.screenHeight > 0 ? size.y / saved.screenHeight : 1.0;

    for (final p in saved.platforms) {
      add(
        PlatformComponent(
          position: Vector2(p.x * scaleX, p.y * scaleY),
          size: Vector2(p.width * scaleX, p.height),
          type: p.isHazard ? PlatformType.hazard : PlatformType.normal,
          isScored: p.isScored,
        ),
      );
    }

    for (final item in saved.items) {
      final effect = itemRegistry.findById(item.effectId);
      if (effect != null) {
        add(
          ItemComponent(
            effect: effect,
            position: Vector2(item.x * scaleX, item.y * scaleY),
          ),
        );
      }
    }

    final restoredBallX = (saved.ballX * scaleX).clamp(
      ball.radius,
      size.x - ball.radius,
    );
    final restoredBallY = (saved.ballY * scaleY).clamp(
      GameConstants.ceilingHeight + ball.radius,
      size.y - ball.radius,
    );
    ball.restoreState(
      position: Vector2(restoredBallX, restoredBallY),
      velocityY: saved.ballVelocityY,
      invulnerableTimer: max(0.0, saved.ballInvulnerableTimer),
    );
  }

  /// Snapshots and persists the current active or paused session.
  Future<void> saveCurrentGame() async {
    if (_isSaving) return;
    if (_state != GameState.playing && _state != GameState.paused) return;
    if (livesNotifier.value <= 0 || size.x <= 0 || size.y <= 0) return;

    _isSaving = true;
    try {
      final platforms = children
          .whereType<PlatformComponent>()
          .where((p) => !p.isRemoving)
          .map(
            (p) => SavedPlatform(
              x: p.position.x,
              y: p.position.y,
              width: p.size.x,
              height: p.size.y,
              isHazard: p.isHazard,
              isScored: p.isScored,
            ),
          )
          .toList();

      final items = children
          .whereType<ItemComponent>()
          .where((i) => !i.isRemoving)
          .map(
            (i) => SavedItem(
              effectId: i.effect.id,
              x: i.position.x,
              y: i.position.y,
            ),
          )
          .toList();

      final snapshot = SavedGameState(
        score: scoreNotifier.value,
        lives: livesNotifier.value,
        baseScrollSpeed: _baseScrollSpeed,
        distanceSinceLastSpawn: _distanceSinceLastSpawn,
        consecutiveHazards: _consecutiveHazards,
        slowMoTimer: _slowMoTimer,
        armorTimer: _armorTimer,
        doubleScoreTimer: _doubleScoreTimer,
        magnetTimer: _magnetTimer,
        swiftTimer: _swiftTimer,
        hasSafetyNet: _hasSafetyNet,
        ballX: ball.position.x,
        ballY: ball.position.y,
        ballVelocityY: ball.velocityY,
        ballInvulnerableTimer: ball.invulnerableTimer,
        screenWidth: size.x,
        screenHeight: size.y,
        platforms: platforms,
        items: items,
      );

      hasSavedGameNotifier.value = true;
      savedScoreNotifier.value = snapshot.score;
      await storageService.saveGameState(snapshot);
    } finally {
      _isSaving = false;
    }
  }

  /// Deletes any persisted in-progress session.
  Future<void> clearSavedGame() async {
    hasSavedGameNotifier.value = false;
    savedScoreNotifier.value = 0;
    await storageService.clearSavedGame();
  }

  /// Pauses the active gameplay session and shows the Pause overlay.
  void pauseGame() {
    if (_state != GameState.playing) return;
    soundService.playButton();
    _setState(GameState.paused);
    _leftPressed = false;
    _rightPressed = false;
    ball.moveDirection = 0.0;
    unawaited(saveCurrentGame());

    _setOverlays(
      add: GameConstants.pauseOverlay,
      remove: const [GameConstants.hudOverlay],
    );
  }

  /// Resumes gameplay from the Pause overlay.
  void resumeGame() {
    if (_state != GameState.paused) return;
    final pending = _pendingSavedState;
    if (pending != null && size.x > 0 && size.y > 0) {
      _pendingSavedState = null;
      _applySavedState(pending);
    }
    soundService.playButton();
    adService.loadInterstitialAd();
    _setState(GameState.playing);
    _leftPressed = false;
    _rightPressed = false;
    ball.moveDirection = 0.0;

    _setOverlays(
      add: GameConstants.hudOverlay,
      remove: const [GameConstants.pauseOverlay],
    );
  }

  @override
  void lifecycleStateChange(AppLifecycleState state) {
    super.lifecycleStateChange(state);
    if (state != AppLifecycleState.resumed) {
      if (_state == GameState.playing) {
        pauseGame();
      } else if (_state == GameState.paused && _pendingSavedState == null) {
        unawaited(saveCurrentGame());
      }
    }
  }

  void _setOverlays({String? add, List<String> remove = const []}) {
    if (buildContext == null) return;
    for (final overlay in remove) {
      overlays.remove(overlay);
    }
    if (add != null) {
      overlays.add(add);
    }
  }

  void _clearEntities() {
    children.whereType<PlatformComponent>().toList().forEach(
      (c) => c.removeFromParent(),
    );
    children.whereType<ItemComponent>().toList().forEach(
      (c) => c.removeFromParent(),
    );
    children.whereType<FloatingTextComponent>().toList().forEach(
      (c) => c.removeFromParent(),
    );
  }

  void _populateInitialPlatforms() {
    final screenW = size.x;
    final screenH = size.y;

    // First platform near upper-middle where the ball starts safely
    final firstY = max(GameConstants.ceilingHeight + 100.0, screenH * 0.28);
    final firstWidth = screenW * 0.25;
    final firstX = (screenW - firstWidth) / 2;

    add(
      PlatformComponent(
        position: Vector2(firstX, firstY),
        size: Vector2(firstWidth, GameConstants.platformHeight),
        type: PlatformType.normal,
        isScored: true,
      ),
    );

    ball.resetState(
      Vector2(screenW / 2, firstY - ball.radius - 2),
      withInvulnerability: false,
    );

    // Spawn subsequent floors down to the bottom of the screen
    var currentY = firstY + GameConstants.verticalPlatformSpacing;
    while (currentY <= screenH + 20) {
      _spawnPlatformAt(currentY, forceSafe: currentY < screenH * 0.65);
      currentY += GameConstants.verticalPlatformSpacing;
    }
    _distanceSinceLastSpawn = 0.0;
  }

  void _spawnPlatformAt(double y, {bool forceSafe = false}) {
    final screenW = size.x;
    if (screenW <= 0) return;

    final widthRatio =
        GameConstants.minPlatformWidthRatio +
        _random.nextDouble() *
            (GameConstants.maxPlatformWidthRatio -
                GameConstants.minPlatformWidthRatio);
    final platformWidth = screenW * widthRatio;
    final maxX = max(16.0, screenW - platformWidth - 16.0);
    final x = 16.0 + _random.nextDouble() * (maxX - 16.0);

    // Determine whether this floor is a hazard
    final progressFactor =
        ((_baseScrollSpeed - GameConstants.initialScrollSpeed) /
                (GameConstants.maxScrollSpeed -
                    GameConstants.initialScrollSpeed))
            .clamp(0.0, 1.0);
    final hazardChance =
        GameConstants.baseHazardChance +
        progressFactor *
            (GameConstants.maxHazardChance - GameConstants.baseHazardChance);

    var isHazard = false;
    if (!forceSafe &&
        _consecutiveHazards < GameConstants.maxConsecutiveHazards) {
      isHazard = _random.nextDouble() < hazardChance;
    }

    if (isHazard) {
      _consecutiveHazards++;
    } else {
      _consecutiveHazards = 0;
    }

    final platform = PlatformComponent(
      position: Vector2(x, y),
      size: Vector2(platformWidth, GameConstants.platformHeight),
      type: isHazard ? PlatformType.hazard : PlatformType.normal,
    );
    add(platform);

    // Occasionally spawn an item above safe normal platforms
    if (!isHazard && _random.nextDouble() < GameConstants.itemSpawnChance) {
      final effect = itemRegistry.pickRandom(this, _random);
      if (effect != null) {
        final itemX =
            x +
            platformWidth * (0.25 + _random.nextDouble() * 0.5);
        final itemY = y - GameConstants.itemRadius - 8.0;
        add(
          ItemComponent(
            effect: effect,
            position: Vector2(itemX, itemY),
          ),
        );
      }
    }
  }

  @override
  void update(double dt) {
    final clampedDt = dt.clamp(0.0, GameConstants.maxUpdateDt);
    super.update(clampedDt);
    if (!isPlaying) return;

    // Gradually increase game speed over time
    _baseScrollSpeed = min(
      GameConstants.maxScrollSpeed,
      _baseScrollSpeed + GameConstants.scrollAccelerationPerSecond * clampedDt,
    );

    // Update active timed effects and throttle HUD rebuilds to ~15 Hz
    var effectExpired = false;
    var anyTimedActive = false;

    if (_slowMoTimer > 0) {
      _slowMoTimer = max(0.0, _slowMoTimer - clampedDt);
      if (_slowMoTimer == 0.0) {
        slowMoProgressNotifier.value = 0.0;
        effectExpired = true;
      } else {
        anyTimedActive = true;
      }
    } else if (slowMoProgressNotifier.value != 0.0) {
      slowMoProgressNotifier.value = 0.0;
      effectExpired = true;
    }

    if (_armorTimer > 0) {
      _armorTimer = max(0.0, _armorTimer - clampedDt);
      if (_armorTimer == 0.0) {
        armorProgressNotifier.value = 0.0;
        effectExpired = true;
      } else {
        anyTimedActive = true;
      }
    } else if (armorProgressNotifier.value != 0.0) {
      armorProgressNotifier.value = 0.0;
      effectExpired = true;
    }

    if (_doubleScoreTimer > 0) {
      _doubleScoreTimer = max(0.0, _doubleScoreTimer - clampedDt);
      if (_doubleScoreTimer == 0.0) {
        effectExpired = true;
      } else {
        anyTimedActive = true;
      }
    }

    if (_magnetTimer > 0) {
      _magnetTimer = max(0.0, _magnetTimer - clampedDt);
      if (_magnetTimer == 0.0) {
        effectExpired = true;
      } else {
        anyTimedActive = true;
      }
    }

    if (_swiftTimer > 0) {
      _swiftTimer = max(0.0, _swiftTimer - clampedDt);
      if (_swiftTimer == 0.0) {
        effectExpired = true;
      } else {
        anyTimedActive = true;
      }
    }

    if (anyTimedActive) {
      _effectsHudSyncTimer += clampedDt;
    } else {
      _effectsHudSyncTimer = 0.0;
    }

    if (effectExpired ||
        (anyTimedActive && _effectsHudSyncTimer >= _effectsHudSyncInterval)) {
      _effectsHudSyncTimer = 0.0;
      if (_slowMoTimer > 0) {
        slowMoProgressNotifier.value =
            _slowMoTimer / GameConstants.slowMotionDuration;
      }
      if (_armorTimer > 0) {
        armorProgressNotifier.value =
            _armorTimer / GameConstants.armorDuration;
      }
      _syncActiveEffects();
    }

    // Track upward travel to spawn new platforms at fixed intervals
    _distanceSinceLastSpawn += effectiveScrollSpeed * clampedDt;
    while (_distanceSinceLastSpawn >= GameConstants.verticalPlatformSpacing) {
      _distanceSinceLastSpawn -= GameConstants.verticalPlatformSpacing;
      _spawnPlatformAt(size.y + GameConstants.platformHeight);
    }

    // Periodically auto-save so force-closing the app preserves progress
    _autoSaveTimer += clampedDt;
    if (_autoSaveTimer >= _autoSaveIntervalSeconds) {
      _autoSaveTimer = 0.0;
      unawaited(saveCurrentGame());
    }
  }

  /// Updates left control press state from the UI.
  void setLeftPressed(bool pressed) {
    _leftPressed = pressed;
    if (pressed) {
      _preferredDirection = -1.0;
    }
    _updateMoveDirection();
  }

  /// Updates right control press state from the UI.
  void setRightPressed(bool pressed) {
    _rightPressed = pressed;
    if (pressed) {
      _preferredDirection = 1.0;
    }
    _updateMoveDirection();
  }

  void _updateMoveDirection() {
    if (_leftPressed && _rightPressed) {
      ball.moveDirection = _preferredDirection;
    } else if (_leftPressed) {
      ball.moveDirection = -1.0;
    } else if (_rightPressed) {
      ball.moveDirection = 1.0;
    } else {
      ball.moveDirection = 0.0;
    }
  }

  /// Increments the player's score. Multiplied by 2 while Double Score is active
  /// when [applyMultiplier] is true.
  void incrementScore([int amount = 1, bool applyMultiplier = true]) {
    if (!isPlaying) return;
    final multiplier = (applyMultiplier && isDoubleScoreActive) ? 2 : 1;
    scoreNotifier.value += amount * multiplier;
  }

  /// Adds lives, capped at [GameConstants.maxLives] (5).
  void gainLife([int amount = 1]) {
    if (!isPlaying) return;
    livesNotifier.value = min(
      GameConstants.maxLives,
      livesNotifier.value + amount,
    );
  }

  /// Activates or refreshes the Slow Motion effect.
  void activateSlowMotion(double durationSeconds) {
    if (!isPlaying) return;
    _slowMoTimer = durationSeconds;
    slowMoProgressNotifier.value = 1.0;
    _syncActiveEffects();
  }

  /// Activates or refreshes the Armor effect so spike platforms act like normal ones.
  void activateArmor(double durationSeconds) {
    if (!isPlaying) return;
    _armorTimer = durationSeconds;
    armorProgressNotifier.value = 1.0;
    _syncActiveEffects();
  }

  /// Activates or refreshes the Double Score (2X) effect.
  void activateDoubleScore(double durationSeconds) {
    if (!isPlaying) return;
    _doubleScoreTimer = durationSeconds;
    _syncActiveEffects();
  }

  /// Instantly grants bonus floors from a Bonus Gem pickup.
  void collectBonusGem() {
    if (!isPlaying) return;
    incrementScore(GameConstants.bonusGemScore, false);
  }

  /// Arms the one-time Safety Net barrier at the bottom of the screen.
  void activateSafetyNet() {
    if (!isPlaying) return;
    _hasSafetyNet = true;
    _syncActiveEffects();
  }

  /// Consumes the armed Safety Net to rescue the ball from falling out of bounds.
  bool tryConsumeSafetyNet() {
    if (!isPlaying || !_hasSafetyNet) return false;
    _hasSafetyNet = false;
    _syncActiveEffects();
    soundService.playBounce();
    spawnFloatingText(
      'SAVED!',
      GameConstants.safetyNetItemColor,
      Vector2(ball.position.x, size.y - GameConstants.safetyNetBottomOffset - 24),
    );
    return true;
  }

  /// Converts all hazard platforms currently mounted into safe normal platforms.
  void purifyHazardPlatforms() {
    if (!isPlaying) return;
    for (final platform in children.whereType<PlatformComponent>()) {
      if (platform.isHazard) {
        platform.purify();
      }
    }
  }

  /// Activates or refreshes the Magnet effect that pulls nearby items to the ball.
  void activateMagnet(double durationSeconds) {
    if (!isPlaying) return;
    _magnetTimer = durationSeconds;
    _syncActiveEffects();
  }

  /// Activates or refreshes the Swift effect (faster steering, softer max fall speed).
  void activateSwift(double durationSeconds) {
    if (!isPlaying) return;
    _swiftTimer = durationSeconds;
    _syncActiveEffects();
  }

  /// Spawns a floating feedback label at [position].
  void spawnFloatingText(String text, Color color, Vector2 position) {
    if (!isMounted) return;
    add(
      FloatingTextComponent(
        text: text,
        color: color,
        position: position,
      ),
    );
  }

  void _resetEffects() {
    _slowMoTimer = 0.0;
    _armorTimer = 0.0;
    _doubleScoreTimer = 0.0;
    _magnetTimer = 0.0;
    _swiftTimer = 0.0;
    _hasSafetyNet = false;
    _effectsHudSyncTimer = 0.0;
    slowMoProgressNotifier.value = 0.0;
    armorProgressNotifier.value = 0.0;
    activeEffectsNotifier.value = const [];
  }

  void _syncActiveEffects() {
    final active = <ActiveEffectStatus>[];
    if (_slowMoTimer > 0) {
      active.add(
        ActiveEffectStatus(
          id: 'slow_motion',
          imageAsset: GameConstants.slowMoItemImage,
          color: GameConstants.slowMoItemColor,
          progress: _slowMoTimer / GameConstants.slowMotionDuration,
        ),
      );
    }
    if (_armorTimer > 0) {
      active.add(
        ActiveEffectStatus(
          id: 'armor',
          imageAsset: GameConstants.armorItemImage,
          color: GameConstants.armorItemColor,
          progress: _armorTimer / GameConstants.armorDuration,
        ),
      );
    }
    if (_doubleScoreTimer > 0) {
      active.add(
        ActiveEffectStatus(
          id: 'double_score',
          imageAsset: GameConstants.doubleScoreItemImage,
          color: GameConstants.doubleScoreItemColor,
          progress: _doubleScoreTimer / GameConstants.doubleScoreDuration,
        ),
      );
    }
    if (_magnetTimer > 0) {
      active.add(
        ActiveEffectStatus(
          id: 'magnet',
          imageAsset: GameConstants.magnetItemImage,
          color: GameConstants.magnetItemColor,
          progress: _magnetTimer / GameConstants.magnetDuration,
        ),
      );
    }
    if (_swiftTimer > 0) {
      active.add(
        ActiveEffectStatus(
          id: 'swift',
          imageAsset: GameConstants.swiftItemImage,
          color: GameConstants.swiftItemColor,
          progress: _swiftTimer / GameConstants.swiftDuration,
        ),
      );
    }
    if (_hasSafetyNet) {
      active.add(
        const ActiveEffectStatus(
          id: 'safety_net',
          imageAsset: GameConstants.safetyNetItemImage,
          color: GameConstants.safetyNetItemColor,
          progress: 1.0,
          isOneShot: true,
        ),
      );
    }
    activeEffectsNotifier.value = active;
  }

  /// Called when the ball drops below the bottom of the screen.
  void handleBallOutOfBounds() {
    if (!isPlaying) return;
    _loseLife(respawnNeeded: true, fellOutOfBounds: true);
  }

  /// Called when the ball hits a spike platform or ceiling hazard.
  void handleHazardCollision({required bool respawnNeeded}) {
    if (!isPlaying) return;
    _loseLife(respawnNeeded: respawnNeeded);
  }

  void _loseLife({
    required bool respawnNeeded,
    bool fellOutOfBounds = false,
  }) {
    final nextLives = max(0, livesNotifier.value - 1);
    livesNotifier.value = nextLives;

    if (nextLives <= 0) {
      _triggerGameOver();
      return;
    }

    if (fellOutOfBounds) {
      soundService.playBallDrop();
    } else {
      soundService.playHurt();
    }

    if (respawnNeeded) {
      _respawnBallSafely();
    } else {
      ball.grantBriefInvulnerability();
    }
  }

  void _respawnBallSafely() {
    final minSafeY = GameConstants.ceilingHeight + 110.0;
    final maxSafeY = size.y * 0.72;

    // Look for an existing safe normal platform in the middle zone
    final safePlatforms = children
        .whereType<PlatformComponent>()
        .where(
          (p) =>
              !p.isHazard &&
              p.position.y >= minSafeY &&
              p.position.y <= maxSafeY,
        )
        .toList();

    if (safePlatforms.isNotEmpty) {
      // Pick the one closest to the vertical center
      final targetY = size.y * 0.45;
      safePlatforms.sort(
        (a, b) => (a.position.y - targetY).abs().compareTo(
          (b.position.y - targetY).abs(),
        ),
      );
      final chosen = safePlatforms.first;
      ball.resetState(
        Vector2(
          chosen.position.x + chosen.size.x / 2,
          chosen.position.y - ball.radius - 4,
        ),
        withInvulnerability: true,
      );
    } else {
      // Spawn an emergency safe platform near the center
      final rescueWidth = size.x * 0.25;
      final rescueX = (size.x - rescueWidth) / 2;
      final rescueY = size.y * 0.48;
      final rescuePlatform = PlatformComponent(
        position: Vector2(rescueX, rescueY),
        size: Vector2(rescueWidth, GameConstants.platformHeight),
        type: PlatformType.normal,
        isScored: true,
      );
      add(rescuePlatform);
      ball.resetState(
        Vector2(size.x / 2, rescueY - ball.radius - 4),
        withInvulnerability: true,
      );
    }
  }

  Future<void> _triggerGameOver() async {
    _setState(GameState.gameOver);
    _leftPressed = false;
    _rightPressed = false;
    ball.moveDirection = 0.0;
    _resetEffects();

    final finalScore = scoreNotifier.value;
    final currentBest = storageService.getBestScore();
    final isNewBest = finalScore > currentBest;
    if (isNewBest) {
      bestScoreNotifier.value = finalScore;
    }
    soundService.playGameOver();
    isNewBestNotifier.value = isNewBest;

    _setOverlays(
      add: GameConstants.gameOverOverlay,
      remove: const [
        GameConstants.hudOverlay,
        GameConstants.pauseOverlay,
      ],
    );

    await clearSavedGame();
    await storageService.saveBestScoreIfHigher(finalScore);
    await adService.showInterstitialAd();
  }
}
