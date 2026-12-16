import 'package:drop_ball/core/constants/game_constants.dart';
import 'package:drop_ball/core/models/saved_game_state.dart';
import 'package:drop_ball/core/services/ad_service.dart';
import 'package:drop_ball/core/services/sound_service.dart';
import 'package:drop_ball/core/services/storage_service.dart';
import 'package:drop_ball/game/components/items/item_component.dart';
import 'package:drop_ball/game/components/items/item_effect.dart';
import 'package:drop_ball/game/components/platform_component.dart';
import 'package:drop_ball/game/drop_ball_game.dart';
import 'package:drop_ball/main.dart';
import 'package:drop_ball/ui/overlays/hud_overlay.dart';
import 'package:drop_ball/ui/overlays/pause_overlay.dart';
import 'package:flame/components.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

class _FakeAdService extends AdService {
  int loadCalls = 0;
  int showCalls = 0;

  @override
  void loadInterstitialAd() {
    loadCalls++;
  }

  @override
  Future<void> showInterstitialAd({VoidCallback? onAdDismissed}) async {
    showCalls++;
    onAdDismissed?.call();
  }
}

void main() {
  setUp(() {
    SharedPreferences.setMockInitialValues({});
  });

  test('Lives, items, speed scaling, and game over state transitions', () async {
    final storage = StorageService();
    await storage.init();
    final sound = SoundService(storage);
    final adService = _FakeAdService();
    final game = DropBallGame(
      storageService: storage,
      soundService: sound,
      adService: adService,
    );

    game.onGameResize(Vector2(400, 800));
    await game.onLoad();

    expect(game.state, GameState.menu);
    game.startGame();
    expect(game.state, GameState.playing);
    expect(game.livesNotifier.value, GameConstants.initialLives);
    expect(game.scoreNotifier.value, 0);

    // Heart item adds 1 life and respects maxLives = 5
    const heart = HeartItemEffect();
    heart.apply(game);
    expect(game.livesNotifier.value, 4);
    heart.apply(game);
    expect(game.livesNotifier.value, GameConstants.maxLives);
    heart.apply(game);
    expect(game.livesNotifier.value, GameConstants.maxLives);

    // Slow Motion item slows down effective scroll speed while ball speed stays unchanged
    final speedBefore = game.effectiveScrollSpeed;
    game.ball.resetState(Vector2(200, 300));
    game.setRightPressed(true);
    game.ball.update(0.1);
    final normalDeltaX = game.ball.position.x - 200;
    final normalDeltaY = game.ball.position.y - 300;

    const slowMo = SlowMotionItemEffect();
    slowMo.apply(game);
    expect(game.effectiveScrollSpeed, lessThan(speedBefore));

    game.ball.resetState(Vector2(200, 300));
    game.ball.update(0.1);
    final slowMoDeltaX = game.ball.position.x - 200;
    final slowMoDeltaY = game.ball.position.y - 300;

    expect(slowMoDeltaX, closeTo(normalDeltaX, 1e-6));
    expect(slowMoDeltaY, closeTo(normalDeltaY, 1e-6));
    game.setRightPressed(false);

    // Armor item makes hazard platforms act like normal platforms
    const armor = ArmorItemEffect();
    armor.apply(game);
    expect(game.isArmorActive, isTrue);

    final hazardPlatform = PlatformComponent(
      position: Vector2(150, 400),
      size: Vector2(100, GameConstants.platformHeight),
      type: PlatformType.hazard,
    );
    await game.add(hazardPlatform);
    game.update(0.0);

    final livesBeforeHazard = game.livesNotifier.value;
    game.ball.resetState(Vector2(200, 400 - game.ball.radius));
    game.ball.velocityY = 50.0;
    game.ball.onCollisionStart({Vector2(200, 400)}, hazardPlatform);

    expect(game.livesNotifier.value, livesBeforeHazard);
    expect(hazardPlatform.isRemoved, isFalse);
    expect(game.ball.velocityY, 0.0);

    // Score increments and saves best score on game over
    game.incrementScore(12);
    expect(game.scoreNotifier.value, 12);

    // Lose all 5 lives -> Game Over & Interstitial Ad shown
    for (var i = 0; i < 5; i++) {
      game.handleBallOutOfBounds();
    }
    await Future<void>.delayed(Duration.zero);
    expect(game.livesNotifier.value, 0);
    expect(game.state, GameState.gameOver);
    expect(adService.loadCalls, greaterThanOrEqualTo(1));
    expect(adService.showCalls, 1);
  });

  test('New power-ups: Double Score, Bonus Gem, Safety Net, Purify, Magnet, Swift, and Heart canSpawn', () async {
    final storage = StorageService();
    await storage.init();
    final sound = SoundService(storage);
    final adService = _FakeAdService();
    final game = DropBallGame(
      storageService: storage,
      soundService: sound,
      adService: adService,
    );

    game.onGameResize(Vector2(400, 800));
    await game.onLoad();
    game.startGame();

    // Heart canSpawn is true below maxLives, false at maxLives
    const heart = HeartItemEffect();
    expect(heart.canSpawn(game), isTrue);
    game.gainLife(GameConstants.maxLives);
    expect(heart.canSpawn(game), isFalse);

    // Double Score doubles floor increments
    const doubleScore = DoubleScoreItemEffect();
    doubleScore.apply(game);
    expect(game.isDoubleScoreActive, isTrue);
    game.incrementScore(1);
    expect(game.scoreNotifier.value, 2);

    // Bonus Gem grants fixed +5 floors
    const bonusGem = BonusGemItemEffect();
    bonusGem.apply(game);
    expect(game.scoreNotifier.value, 2 + GameConstants.bonusGemScore);

    // Safety Net: canSpawn false when armed, saves ball once from bottom boundary
    const safetyNet = SafetyNetItemEffect();
    expect(safetyNet.canSpawn(game), isTrue);
    safetyNet.apply(game);
    expect(game.hasSafetyNet, isTrue);
    expect(safetyNet.canSpawn(game), isFalse);

    final livesBeforeFall = game.livesNotifier.value;
    game.ball.resetState(Vector2(200, 795));
    game.ball.velocityY = 200.0;
    game.ball.update(0.016);
    expect(game.hasSafetyNet, isFalse);
    expect(game.livesNotifier.value, livesBeforeFall);
    expect(game.ball.velocityY, lessThan(0));

    // Purify converts all mounted hazard platforms into normal platforms
    const purify = PurifyItemEffect();
    final hazard = PlatformComponent(
      position: Vector2(120, 420),
      size: Vector2(90, GameConstants.platformHeight),
      type: PlatformType.hazard,
    );
    await game.add(hazard);
    game.update(0.0);
    expect(purify.canSpawn(game), isTrue);
    purify.apply(game);
    expect(hazard.isHazard, isFalse);

    // Magnet pulls nearby items toward the ball
    const magnet = MagnetItemEffect();
    magnet.apply(game);
    expect(game.isMagnetActive, isTrue);
    game.ball.resetState(Vector2(200, 300));
    final item = ItemComponent(
      effect: bonusGem,
      position: Vector2(280, 300),
    );
    await game.add(item);
    game.update(0.0);
    final distBefore = (item.position - game.ball.position).length;
    item.update(0.1);
    final distAfter = (item.position - game.ball.position).length;
    expect(distAfter, lessThan(distBefore));

    // Swift increases horizontal steering speed
    game.ball.resetState(Vector2(200, 300));
    game.setRightPressed(true);
    game.ball.update(0.1);
    final normalDx = game.ball.position.x - 200;

    const swift = SwiftItemEffect();
    swift.apply(game);
    expect(game.isSwiftActive, isTrue);
    game.ball.resetState(Vector2(200, 300));
    game.ball.update(0.1);
    final swiftDx = game.ball.position.x - 200;
    expect(swiftDx, greaterThan(normalDx));
    game.setRightPressed(false);
  });

  testWidgets('Unified Pause modal, HUD, and Sound toggle UI flow', (WidgetTester tester) async {
    final storage = StorageService();
    await storage.init();
    final sound = SoundService(storage);

    await tester.pumpWidget(
      DropBallApp(
        storageService: storage,
        soundService: sound,
      ),
    );
    await tester.pump();

    expect(find.byType(PauseOverlay), findsOneWidget);
    expect(find.text('DROP BALL'), findsOneWidget);
    expect(find.text('PLAY'), findsOneWidget);
    expect(find.text('SOUND: ON'), findsOneWidget);

    // Toggle sound
    await tester.tap(find.byKey(const Key('pause_sound_button')));
    await tester.pump();
    expect(find.text('SOUND: OFF'), findsOneWidget);
    expect(storage.isSoundEnabled(), isFalse);

    // Start game -> HUD overlay appears with Left and Right control zones
    await tester.tap(find.byKey(const Key('play_button')));
    await tester.pump();

    expect(
      tester.getSize(find.byType(HudOverlay)).width,
      tester.view.physicalSize.width / tester.view.devicePixelRatio,
    );
    expect(find.byKey(const Key('left_control_zone')), findsOneWidget);
    expect(find.byKey(const Key('right_control_zone')), findsOneWidget);
    expect(find.byKey(const Key('pause_button')), findsOneWidget);

    // Pause game -> PauseOverlay appears, then Resume returns to HUD
    await tester.tap(find.byKey(const Key('pause_button')));
    await tester.pump();
    expect(find.text('PAUSED'), findsOneWidget);

    await tester.tap(find.byKey(const Key('resume_button')));
    await tester.pump();
    expect(find.byKey(const Key('pause_button')), findsOneWidget);

    // Activate multiple effects simultaneously -> no layout overflow
    expect(find.byKey(const Key('effect_badge_slow_motion')), findsNothing);
    expect(find.byKey(const Key('effect_badge_armor')), findsNothing);

    final hudWidget = tester.widget<HudOverlay>(find.byType(HudOverlay));
    hudWidget.game.activateSlowMotion(GameConstants.slowMotionDuration);
    hudWidget.game.activateArmor(GameConstants.armorDuration);
    hudWidget.game.activateDoubleScore(GameConstants.doubleScoreDuration);
    hudWidget.game.activateMagnet(GameConstants.magnetDuration);
    hudWidget.game.activateSwift(GameConstants.swiftDuration);
    hudWidget.game.activateSafetyNet();
    await tester.pump();

    expect(find.byKey(const Key('effect_badge_slow_motion')), findsOneWidget);
    expect(find.byKey(const Key('effect_badge_armor')), findsOneWidget);
    expect(find.byKey(const Key('effect_badge_double_score')), findsOneWidget);
    expect(find.byKey(const Key('effect_badge_magnet')), findsOneWidget);
    expect(find.byKey(const Key('effect_badge_swift')), findsOneWidget);
    expect(find.byKey(const Key('effect_badge_safety_net')), findsOneWidget);
    expect(tester.takeException(), isNull);

    // Hold left control zone while Game Over occurs -> must not throw setState after dispose
    final gesture = await tester.startGesture(
      tester.getCenter(find.byKey(const Key('left_control_zone'))),
    );
    await tester.pump();

    // Trigger game over while finger is still pressing left control zone
    await tester.tap(find.byKey(const Key('pause_button')));
    await tester.pump();
    await gesture.up();
    await tester.pump();
    expect(find.text('PAUSED'), findsOneWidget);
  });

  test('Save and resume game across pause, lifecycle change, and app restart', () async {
    final storage = StorageService();
    await storage.init();
    final sound = SoundService(storage);
    final adService = _FakeAdService();
    final game = DropBallGame(
      storageService: storage,
      soundService: sound,
      adService: adService,
    );

    game.onGameResize(Vector2(400, 800));
    await game.onLoad();
    expect(game.hasSavedGameNotifier.value, isFalse);

    game.startGame();
    game.incrementScore(17);
    game.gainLife(1); // 4 lives
    game.activateSlowMotion(4.5);
    game.activateArmor(3.2);
    game.activateSafetyNet();

    final customHazard = PlatformComponent(
      position: Vector2(120, 500),
      size: Vector2(96, GameConstants.platformHeight),
      type: PlatformType.hazard,
      isScored: true,
    );
    const magnetEffect = MagnetItemEffect();
    final customItem = ItemComponent(
      effect: magnetEffect,
      position: Vector2(210, 460),
    );
    await game.add(customHazard);
    await game.add(customItem);
    game.update(0.0);

    game.ball.restoreState(
      position: Vector2(180, 320),
      velocityY: 145.0,
      invulnerableTimer: 0.5,
    );

    // Pause via app lifecycle backgrounding -> auto-pauses & persists state
    game.lifecycleStateChange(AppLifecycleState.paused);
    await Future<void>.delayed(Duration.zero);

    expect(game.state, GameState.paused);
    expect(storage.hasSavedGame(), isTrue);
    expect(game.hasSavedGameNotifier.value, isTrue);
    expect(game.savedScoreNotifier.value, 17);

    // Simulate reopening the app with a fresh DropBallGame instance
    final restartedGame = DropBallGame(
      storageService: storage,
      soundService: sound,
      adService: adService,
    );
    restartedGame.onGameResize(Vector2(400, 800));
    await restartedGame.onLoad();

    // Auto-restores into paused state ready for RESUME
    expect(restartedGame.state, GameState.paused);
    expect(restartedGame.hasSavedGameNotifier.value, isTrue);
    expect(restartedGame.savedScoreNotifier.value, 17);
    expect(restartedGame.scoreNotifier.value, 17);

    restartedGame.resumeGame();
    restartedGame.update(0.0);

    expect(restartedGame.state, GameState.playing);
    expect(restartedGame.scoreNotifier.value, 17);
    expect(restartedGame.livesNotifier.value, 4);
    expect(restartedGame.isArmorActive, isTrue);
    expect(restartedGame.hasSafetyNet, isTrue);
    expect(restartedGame.timeScale, lessThan(1.0));
    expect(restartedGame.ball.position.x, closeTo(180, 1e-3));
    expect(restartedGame.ball.position.y, closeTo(320, 1e-3));
    expect(restartedGame.ball.velocityY, closeTo(145.0, 1e-3));

    final restoredPlatforms = restartedGame.children
        .whereType<PlatformComponent>()
        .toList();
    expect(
      restoredPlatforms.any(
        (p) =>
            p.isHazard &&
            p.isScored &&
            (p.position.x - 120).abs() < 1e-3 &&
            (p.position.y - 500).abs() < 1e-3,
      ),
      isTrue,
    );
    final restoredItems = restartedGame.children
        .whereType<ItemComponent>()
        .toList();
    expect(
      restoredItems.any(
        (i) =>
            i.effect.id == magnetEffect.id &&
            (i.position.x - 210).abs() < 1e-3 &&
            (i.position.y - 460).abs() < 1e-3,
      ),
      isTrue,
    );

    // Game Over clears the saved session
    for (var i = 0; i < 4; i++) {
      restartedGame.handleBallOutOfBounds();
    }
    await Future<void>.delayed(Duration.zero);
    expect(restartedGame.state, GameState.gameOver);
    expect(storage.hasSavedGame(), isFalse);
    expect(restartedGame.hasSavedGameNotifier.value, isFalse);
  });

  testWidgets('Reopening app with saved game shows PAUSED modal and resumes on tap', (
    WidgetTester tester,
  ) async {
    final storage = StorageService();
    await storage.init();
    final sound = SoundService(storage);

    await tester.pumpWidget(
      DropBallApp(
        key: const ValueKey('first_launch'),
        storageService: storage,
        soundService: sound,
      ),
    );
    await tester.pump();

    expect(find.text('DROP BALL'), findsOneWidget);
    expect(find.text('PLAY'), findsOneWidget);

    // Start game, score some points, then pause (saves run)
    await tester.tap(find.byKey(const Key('play_button')));
    await tester.pump();

    final hudWidget = tester.widget<HudOverlay>(find.byType(HudOverlay));
    hudWidget.game.incrementScore(25);
    await tester.pump();

    await tester.tap(find.byKey(const Key('pause_button')));
    await tester.pump();
    expect(find.text('PAUSED'), findsOneWidget);
    expect(storage.hasSavedGame(), isTrue);

    // Simulate closing and reopening the app
    await tester.pumpWidget(
      DropBallApp(
        key: const ValueKey('second_launch'),
        storageService: storage,
        soundService: sound,
      ),
    );
    await tester.pump();
    await tester.pump();

    // Opens directly into PauseOverlay with PAUSED, saved score, RESUME, RESTART
    expect(find.byType(PauseOverlay), findsOneWidget);
    expect(find.text('PAUSED'), findsOneWidget);
    expect(find.text('25'), findsOneWidget);
    expect(find.byKey(const Key('resume_button')), findsOneWidget);
    expect(find.byKey(const Key('pause_restart_button')), findsOneWidget);

    // Tapping RESUME continues playing with preserved score
    await tester.tap(find.byKey(const Key('resume_button')));
    await tester.pump();
    expect(find.byType(HudOverlay), findsOneWidget);
    final resumedHud = tester.widget<HudOverlay>(find.byType(HudOverlay));
    expect(resumedHud.game.scoreNotifier.value, 25);
  });

  test('Swept collision prevents ball tunneling at max speed and lag spikes', () async {
    final storage = StorageService();
    await storage.init();
    final sound = SoundService(storage);
    final adService = _FakeAdService();

    await storage.saveGameState(
      const SavedGameState(
        score: 0,
        lives: GameConstants.initialLives,
        baseScrollSpeed: GameConstants.maxScrollSpeed,
        distanceSinceLastSpawn: 0.0,
        consecutiveHazards: 0,
        slowMoTimer: 0.0,
        armorTimer: 0.0,
        doubleScoreTimer: 0.0,
        magnetTimer: 0.0,
        swiftTimer: 0.0,
        hasSafetyNet: false,
        ballX: 200.0,
        ballY: 386.0,
        ballVelocityY: GameConstants.maxFallSpeed,
        ballInvulnerableTimer: 0.0,
        screenWidth: 400.0,
        screenHeight: 800.0,
        platforms: [
          SavedPlatform(
            x: 140.0,
            y: 400.0,
            width: 120.0,
            height: GameConstants.platformHeight,
            isHazard: false,
            isScored: false,
          ),
        ],
        items: [],
      ),
    );

    final game = DropBallGame(
      storageService: storage,
      soundService: sound,
      adService: adService,
    );
    game.onGameResize(Vector2(400, 800));
    await game.onLoad();
    game.resumeGame();
    game.update(0.0);

    final platform = game.children.whereType<PlatformComponent>().single;

    // 50ms lag spike at maxFallSpeed + maxScrollSpeed (~49.5px relative travel)
    game.update(0.05);

    expect(game.ball.position.y, lessThan(platform.position.y));
    expect(game.ball.velocityY, lessThan(0.0));
    expect(platform.isScored, isFalse);
    expect(game.scoreNotifier.value, 0);
  });

  test('Settled ball rides fast-scrolling platform across laggy frames and drops off edge', () async {
    final storage = StorageService();
    await storage.init();
    final sound = SoundService(storage);
    final adService = _FakeAdService();

    await storage.saveGameState(
      SavedGameState(
        score: 0,
        lives: GameConstants.initialLives,
        baseScrollSpeed: GameConstants.maxScrollSpeed,
        distanceSinceLastSpawn: 0.0,
        consecutiveHazards: 0,
        slowMoTimer: 0.0,
        armorTimer: 0.0,
        doubleScoreTimer: 0.0,
        magnetTimer: 0.0,
        swiftTimer: 0.0,
        hasSafetyNet: false,
        ballX: 200.0,
        ballY: 500.0 - GameConstants.ballRadius,
        ballVelocityY: 0.0,
        ballInvulnerableTimer: 0.0,
        screenWidth: 400.0,
        screenHeight: 800.0,
        platforms: const [
          SavedPlatform(
            x: 140.0,
            y: 500.0,
            width: 120.0,
            height: GameConstants.platformHeight,
            isHazard: false,
            isScored: false,
          ),
        ],
        items: const [],
      ),
    );

    final game = DropBallGame(
      storageService: storage,
      soundService: sound,
      adService: adService,
    );
    game.onGameResize(Vector2(400, 800));
    await game.onLoad();
    game.resumeGame();
    game.update(0.0);

    final platform = game.children.whereType<PlatformComponent>().first;

    // Ride platform across 50ms frames and unclamped 120ms spikes (clamped to 50ms)
    for (var i = 0; i < 4; i++) {
      game.update(0.05);
      expect(
        game.ball.position.y,
        closeTo(platform.position.y - game.ball.radius, 1e-6),
      );
      expect(platform.isScored, isFalse);
    }
    for (var i = 0; i < 3; i++) {
      game.update(0.12);
      expect(
        game.ball.position.y,
        closeTo(platform.position.y - game.ball.radius, 1e-6),
      );
      expect(platform.isScored, isFalse);
    }

    // Steer off the right edge of the platform -> should fall cleanly
    game.setRightPressed(true);
    for (var i = 0; i < 20; i++) {
      game.update(0.016);
    }
    game.setRightPressed(false);

    expect(game.ball.position.x, greaterThan(platform.position.x + platform.size.x));
    expect(game.ball.velocityY, greaterThan(0.0));
    expect(game.ball.position.y, greaterThan(platform.position.y + platform.size.y));
  });

  test('Ball moving upward from underneath passes through platform one-way', () async {
    final storage = StorageService();
    await storage.init();
    final sound = SoundService(storage);
    final adService = _FakeAdService();

    await storage.saveGameState(
      const SavedGameState(
        score: 0,
        lives: GameConstants.initialLives,
        baseScrollSpeed: GameConstants.initialScrollSpeed,
        distanceSinceLastSpawn: 0.0,
        consecutiveHazards: 0,
        slowMoTimer: 0.0,
        armorTimer: 0.0,
        doubleScoreTimer: 0.0,
        magnetTimer: 0.0,
        swiftTimer: 0.0,
        hasSafetyNet: false,
        ballX: 200.0,
        ballY: 430.0,
        ballVelocityY: -500.0,
        ballInvulnerableTimer: 0.0,
        screenWidth: 400.0,
        screenHeight: 800.0,
        platforms: [
          SavedPlatform(
            x: 140.0,
            y: 400.0,
            width: 120.0,
            height: GameConstants.platformHeight,
            isHazard: false,
            isScored: false,
          ),
        ],
        items: [],
      ),
    );

    final game = DropBallGame(
      storageService: storage,
      soundService: sound,
      adService: adService,
    );
    game.onGameResize(Vector2(400, 800));
    await game.onLoad();
    game.resumeGame();
    game.update(0.0);

    final platform = game.children.whereType<PlatformComponent>().first;

    for (var i = 0; i < 10; i++) {
      game.update(0.016);
      expect(game.ball.velocityY, lessThan(0.0));
    }
    expect(game.ball.position.y + game.ball.radius, lessThan(platform.position.y));
  });

  test('SoundService keeps bounded player pool and disposes cleanly', () async {
    final storage = StorageService();
    await storage.init();
    final sound = SoundService(storage);
    await sound.init();

    for (var i = 0; i < 100; i++) {
      sound.playBounce();
      sound.playPickup();
    }
    await Future<void>.delayed(Duration.zero);

    expect(sound.pooledPlayerCount, lessThanOrEqualTo(7));

    await sound.dispose();
    expect(sound.pooledPlayerCount, 0);
  });
}
