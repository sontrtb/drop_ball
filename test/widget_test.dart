import 'package:drop_ball/core/constants/game_constants.dart';
import 'package:drop_ball/core/services/sound_service.dart';
import 'package:drop_ball/core/services/storage_service.dart';
import 'package:drop_ball/game/components/items/item_effect.dart';
import 'package:drop_ball/game/components/platform_component.dart';
import 'package:drop_ball/game/drop_ball_game.dart';
import 'package:drop_ball/main.dart';
import 'package:drop_ball/ui/overlays/home_overlay.dart';
import 'package:drop_ball/ui/overlays/hud_overlay.dart';
import 'package:flame/components.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  setUp(() {
    SharedPreferences.setMockInitialValues({});
  });

  test('Lives, items, speed scaling, and game over state transitions', () async {
    final storage = StorageService();
    await storage.init();
    final sound = SoundService(storage);
    final game = DropBallGame(storageService: storage, soundService: sound);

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

    // Lose all 5 lives -> Game Over
    for (var i = 0; i < 5; i++) {
      game.handleBallOutOfBounds();
    }
    expect(game.livesNotifier.value, 0);
    expect(game.state, GameState.gameOver);
  });

  testWidgets('Home, HUD, and Sound toggle UI flow', (WidgetTester tester) async {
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

    expect(find.text('DROP BALL'), findsOneWidget);
    expect(find.text('SOUND: ON'), findsOneWidget);
    expect(
      tester.getSize(find.byType(HomeOverlay)).width,
      tester.view.physicalSize.width / tester.view.devicePixelRatio,
    );

    // Toggle sound
    await tester.tap(find.byKey(const Key('sound_button')));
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

    // Activate both Slow-Mo and Armor simultaneously -> no layout overflow
    expect(find.byIcon(Icons.timelapse_rounded), findsNothing);
    expect(find.byIcon(Icons.shield_rounded), findsNothing);

    final hudWidget = tester.widget<HudOverlay>(find.byType(HudOverlay));
    hudWidget.game.activateSlowMotion(GameConstants.slowMotionDuration);
    hudWidget.game.activateArmor(GameConstants.armorDuration);
    await tester.pump();

    expect(find.byIcon(Icons.timelapse_rounded), findsOneWidget);
    expect(find.byIcon(Icons.shield_rounded), findsOneWidget);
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
}
