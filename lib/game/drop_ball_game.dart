import 'dart:math';
import 'dart:ui' show AppLifecycleState;
import 'package:flame/game.dart';
import 'package:flutter/foundation.dart';

import '../core/constants/game_constants.dart';
import '../core/services/sound_service.dart';
import '../core/services/storage_service.dart';
import 'components/background_grid_component.dart';
import 'components/ball_component.dart';
import 'components/ceiling_hazard_component.dart';
import 'components/items/item_component.dart';
import 'components/items/item_effect.dart';
import 'components/platform_component.dart';

enum GameState { menu, playing, paused, gameOver }

/// Core FlameGame implementation for DROP BALL.
class DropBallGame extends FlameGame with HasCollisionDetection {
  DropBallGame({
    required this.storageService,
    required this.soundService,
    ItemRegistry? itemRegistry,
    Random? random,
  }) : itemRegistry = itemRegistry ?? ItemRegistry(),
       _random = random ?? Random(),
       bestScoreNotifier = ValueNotifier<int>(storageService.getBestScore());

  final StorageService storageService;
  final SoundService soundService;
  final ItemRegistry itemRegistry;
  final Random _random;

  // Reactive HUD & UI notifiers
  final ValueNotifier<int> scoreNotifier = ValueNotifier<int>(0);
  final ValueNotifier<int> livesNotifier = ValueNotifier<int>(
    GameConstants.initialLives,
  );
  final ValueNotifier<int> bestScoreNotifier;
  final ValueNotifier<double> slowMoProgressNotifier = ValueNotifier<double>(
    0.0,
  );
  final ValueNotifier<double> armorProgressNotifier = ValueNotifier<double>(
    0.0,
  );
  final ValueNotifier<bool> isNewBestNotifier = ValueNotifier<bool>(false);

  GameState _state = GameState.menu;
  GameState get state => _state;
  bool get isPlaying => _state == GameState.playing;

  late final BallComponent ball;
  late final CeilingHazardComponent ceilingHazard;

  double _baseScrollSpeed = GameConstants.initialScrollSpeed;
  double _slowMoTimer = 0.0;
  double _armorTimer = 0.0;
  double _distanceSinceLastSpawn = 0.0;
  int _consecutiveHazards = 0;

  bool _leftPressed = false;
  bool _rightPressed = false;
  double _preferredDirection = 0.0;

  /// Current time scale multiplier (reduced when Slow Motion is active).
  double get timeScale =>
      _slowMoTimer > 0 ? GameConstants.slowMotionMultiplier : 1.0;

  /// Whether the Armor effect is currently active.
  bool get isArmorActive => _armorTimer > 0;

  /// Effective upward scroll speed of platforms & items.
  double get effectiveScrollSpeed => _baseScrollSpeed * timeScale;

  /// Current base scroll speed before slow-motion scaling.
  double get baseScrollSpeed => _baseScrollSpeed;

  @override
  Future<void> onLoad() async {
    await super.onLoad();

    add(BackgroundGridComponent());
    ceilingHazard = CeilingHazardComponent();
    add(ceilingHazard);

    ball = BallComponent();
    add(ball);

    _spawnPreviewScene();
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

    scoreNotifier.value = 0;
    livesNotifier.value = GameConstants.initialLives;
    slowMoProgressNotifier.value = 0.0;
    armorProgressNotifier.value = 0.0;
    isNewBestNotifier.value = false;

    _baseScrollSpeed = GameConstants.initialScrollSpeed;
    _slowMoTimer = 0.0;
    _armorTimer = 0.0;
    _distanceSinceLastSpawn = 0.0;
    _consecutiveHazards = 0;
    _leftPressed = false;
    _rightPressed = false;
    ball.moveDirection = 0.0;

    _clearEntities();
    _populateInitialPlatforms();

    _state = GameState.playing;
    _setOverlays(
      add: GameConstants.hudOverlay,
      remove: const [
        GameConstants.homeOverlay,
        GameConstants.pauseOverlay,
        GameConstants.gameOverOverlay,
      ],
    );
  }

  /// Pauses the active gameplay session and shows the Pause overlay.
  void pauseGame() {
    if (_state != GameState.playing) return;
    soundService.playButton();
    _state = GameState.paused;
    _leftPressed = false;
    _rightPressed = false;
    ball.moveDirection = 0.0;

    _setOverlays(
      add: GameConstants.pauseOverlay,
      remove: const [GameConstants.hudOverlay],
    );
  }

  /// Resumes gameplay from the Pause overlay.
  void resumeGame() {
    if (_state != GameState.paused) return;
    soundService.playButton();
    _state = GameState.playing;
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
    if (state != AppLifecycleState.resumed && _state == GameState.playing) {
      pauseGame();
    }
  }

  /// Returns to the Home menu overlay.
  void returnToHome() {
    soundService.playButton();
    _state = GameState.menu;
    _leftPressed = false;
    _rightPressed = false;
    ball.moveDirection = 0.0;
    _slowMoTimer = 0.0;
    _armorTimer = 0.0;
    slowMoProgressNotifier.value = 0.0;
    armorProgressNotifier.value = 0.0;

    _spawnPreviewScene();

    _setOverlays(
      add: GameConstants.homeOverlay,
      remove: const [
        GameConstants.hudOverlay,
        GameConstants.pauseOverlay,
        GameConstants.gameOverOverlay,
      ],
    );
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
    super.update(dt);
    if (!isPlaying) return;

    // Gradually increase game speed over time
    _baseScrollSpeed = min(
      GameConstants.maxScrollSpeed,
      _baseScrollSpeed + GameConstants.scrollAccelerationPerSecond * dt,
    );

    // Update Slow Motion timer
    if (_slowMoTimer > 0) {
      _slowMoTimer = max(0.0, _slowMoTimer - dt);
      slowMoProgressNotifier.value =
          _slowMoTimer / GameConstants.slowMotionDuration;
    } else if (slowMoProgressNotifier.value != 0.0) {
      slowMoProgressNotifier.value = 0.0;
    }

    // Update Armor timer
    if (_armorTimer > 0) {
      _armorTimer = max(0.0, _armorTimer - dt);
      armorProgressNotifier.value =
          _armorTimer / GameConstants.armorDuration;
    } else if (armorProgressNotifier.value != 0.0) {
      armorProgressNotifier.value = 0.0;
    }

    // Track upward travel to spawn new platforms at fixed intervals
    _distanceSinceLastSpawn += effectiveScrollSpeed * dt;
    while (_distanceSinceLastSpawn >= GameConstants.verticalPlatformSpacing) {
      _distanceSinceLastSpawn -= GameConstants.verticalPlatformSpacing;
      _spawnPlatformAt(size.y + GameConstants.platformHeight);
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

  /// Increments the player's score by 1 floor.
  void incrementScore([int amount = 1]) {
    if (!isPlaying) return;
    scoreNotifier.value += amount;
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
  }

  /// Activates or refreshes the Armor effect so spike platforms act like normal ones.
  void activateArmor(double durationSeconds) {
    if (!isPlaying) return;
    _armorTimer = durationSeconds;
    armorProgressNotifier.value = 1.0;
  }

  /// Called when the ball drops below the bottom of the screen.
  void handleBallOutOfBounds() {
    if (!isPlaying) return;
    _loseLife(respawnNeeded: true);
  }

  /// Called when the ball hits a spike platform or ceiling hazard.
  void handleHazardCollision({required bool respawnNeeded}) {
    if (!isPlaying) return;
    _loseLife(respawnNeeded: respawnNeeded);
  }

  void _loseLife({required bool respawnNeeded}) {
    final nextLives = max(0, livesNotifier.value - 1);
    livesNotifier.value = nextLives;

    if (nextLives <= 0) {
      _triggerGameOver();
      return;
    }

    soundService.playHurt();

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
    _state = GameState.gameOver;
    _leftPressed = false;
    _rightPressed = false;
    ball.moveDirection = 0.0;
    _slowMoTimer = 0.0;
    _armorTimer = 0.0;
    slowMoProgressNotifier.value = 0.0;
    armorProgressNotifier.value = 0.0;

    final finalScore = scoreNotifier.value;
    final currentBest = storageService.getBestScore();
    final isNewBest = finalScore > currentBest;
    if (isNewBest) {
      bestScoreNotifier.value = finalScore;
      soundService.playWin();
    } else {
      soundService.playGameOver();
    }
    isNewBestNotifier.value = isNewBest;

    _setOverlays(
      add: GameConstants.gameOverOverlay,
      remove: const [
        GameConstants.hudOverlay,
        GameConstants.pauseOverlay,
      ],
    );

    await storageService.saveBestScoreIfHigher(finalScore);
  }
}
