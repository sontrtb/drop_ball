import 'dart:math';
import 'package:flutter/material.dart';

import '../../../core/constants/game_constants.dart';
import '../../drop_ball_game.dart';

/// Base contract for all collectible items in DROP BALL.
/// New item types can be added in the future by extending [GameItemEffect]
/// and registering them in [ItemRegistry].
abstract class GameItemEffect {
  const GameItemEffect();

  String get id;
  String get label;
  Color get primaryColor;
  double get spawnWeight => 1.0;

  /// Whether this item is eligible to spawn in the current game state.
  bool canSpawn(DropBallGame game) => true;

  /// Applies the item's gameplay effect when collected by the ball.
  void apply(DropBallGame game);

  /// Renders the custom vector icon inside the item orb of [radius].
  void renderIcon(Canvas canvas, double radius);
}

/// Restores +1 life, capped at [GameConstants.maxLives] (5).
class HeartItemEffect extends GameItemEffect {
  const HeartItemEffect();

  @override
  String get id => 'heart';

  @override
  String get label => '+1 LIFE';

  @override
  Color get primaryColor => GameConstants.heartItemColor;

  @override
  double get spawnWeight => 1.0;

  @override
  void apply(DropBallGame game) {
    game.gainLife(1);
  }

  @override
  void renderIcon(Canvas canvas, double radius) {
    final s = radius * 0.55;
    final path = Path()
      ..moveTo(0, s * 0.75)
      ..cubicTo(-s * 1.35, -s * 0.1, -s * 0.7, -s * 1.05, 0, -s * 0.35)
      ..cubicTo(s * 0.7, -s * 1.05, s * 1.35, -s * 0.1, 0, s * 0.75)
      ..close();

    final paint = Paint()
      ..color = Colors.white
      ..style = PaintingStyle.fill;
    canvas.drawPath(path, paint);
  }
}

/// Temporarily slows down the game speed for a fixed duration.
class SlowMotionItemEffect extends GameItemEffect {
  const SlowMotionItemEffect();

  @override
  String get id => 'slow_motion';

  @override
  String get label => 'SLOW-MO';

  @override
  Color get primaryColor => GameConstants.slowMoItemColor;

  @override
  double get spawnWeight => 1.1;

  @override
  void apply(DropBallGame game) {
    game.activateSlowMotion(GameConstants.slowMotionDuration);
  }

  @override
  void renderIcon(Canvas canvas, double radius) {
    final r = radius * 0.48;
    final strokePaint = Paint()
      ..color = Colors.white
      ..style = PaintingStyle.stroke
      ..strokeWidth = 2.0
      ..strokeCap = StrokeCap.round;

    canvas.drawCircle(Offset.zero, r, strokePaint);
    // Clock hands
    canvas.drawLine(Offset.zero, Offset(0, -r * 0.6), strokePaint);
    canvas.drawLine(Offset.zero, Offset(r * 0.5, r * 0.2), strokePaint);
  }
}

/// Temporarily grants armor so hazard platforms act like normal platforms.
class ArmorItemEffect extends GameItemEffect {
  const ArmorItemEffect();

  @override
  String get id => 'armor';

  @override
  String get label => 'ARMOR';

  @override
  Color get primaryColor => GameConstants.armorItemColor;

  @override
  double get spawnWeight => 1.0;

  @override
  void apply(DropBallGame game) {
    game.activateArmor(GameConstants.armorDuration);
  }

  @override
  void renderIcon(Canvas canvas, double radius) {
    final s = radius * 0.52;
    final path = Path()
      ..moveTo(0, -s * 0.95)
      ..lineTo(s * 0.85, -s * 0.55)
      ..lineTo(s * 0.85, s * 0.05)
      ..quadraticBezierTo(s * 0.85, s * 0.72, 0, s * 1.05)
      ..quadraticBezierTo(-s * 0.85, s * 0.72, -s * 0.85, s * 0.05)
      ..lineTo(-s * 0.85, -s * 0.55)
      ..close();

    final paint = Paint()
      ..color = Colors.white
      ..style = PaintingStyle.fill;
    canvas.drawPath(path, paint);
  }
}

/// Registry that manages available item effects and weighted random selection.
class ItemRegistry {
  ItemRegistry({List<GameItemEffect>? effects})
    : _effects =
          effects ??
          const [
            HeartItemEffect(),
            SlowMotionItemEffect(),
            ArmorItemEffect(),
          ];

  final List<GameItemEffect> _effects;

  List<GameItemEffect> get effects => List.unmodifiable(_effects);

  void register(GameItemEffect effect) {
    _effects.add(effect);
  }

  GameItemEffect? pickRandom(DropBallGame game, Random random) {
    final eligible = _effects.where((e) => e.canSpawn(game)).toList();
    if (eligible.isEmpty) return null;

    final totalWeight = eligible.fold<double>(
      0,
      (sum, item) => sum + item.spawnWeight,
    );
    if (totalWeight <= 0) return eligible.first;

    var roll = random.nextDouble() * totalWeight;
    for (final effect in eligible) {
      roll -= effect.spawnWeight;
      if (roll <= 0) {
        return effect;
      }
    }
    return eligible.last;
  }
}
