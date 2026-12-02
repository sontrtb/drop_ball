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
/// Only spawns when the player has fewer than max lives.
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
  bool canSpawn(DropBallGame game) =>
      game.livesNotifier.value < GameConstants.maxLives;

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

/// Temporarily slows down the game scroll speed for a fixed duration.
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

/// Doubles floor score earned for a fixed duration.
class DoubleScoreItemEffect extends GameItemEffect {
  const DoubleScoreItemEffect();

  @override
  String get id => 'double_score';

  @override
  String get label => '2X SCORE';

  @override
  Color get primaryColor => GameConstants.doubleScoreItemColor;

  @override
  double get spawnWeight => 1.0;

  @override
  void apply(DropBallGame game) {
    game.activateDoubleScore(GameConstants.doubleScoreDuration);
  }

  @override
  void renderIcon(Canvas canvas, double radius) {
    final painter = TextPainter(
      text: TextSpan(
        text: '2X',
        style: TextStyle(
          fontFamily: GameConstants.fontFamily,
          color: Colors.white,
          fontSize: radius * 0.9,
          fontWeight: FontWeight.w900,
          height: 1.0,
        ),
      ),
      textDirection: TextDirection.ltr,
    )..layout();

    painter.paint(
      canvas,
      Offset(-painter.width / 2, -painter.height / 2),
    );
  }
}

/// Instantly grants bonus floors to the player's score.
class BonusGemItemEffect extends GameItemEffect {
  const BonusGemItemEffect();

  @override
  String get id => 'bonus_gem';

  @override
  String get label => '+${GameConstants.bonusGemScore} FLOORS';

  @override
  Color get primaryColor => GameConstants.bonusGemItemColor;

  @override
  double get spawnWeight => 0.85;

  @override
  void apply(DropBallGame game) {
    game.collectBonusGem();
  }

  @override
  void renderIcon(Canvas canvas, double radius) {
    final s = radius * 0.55;
    final path = Path()
      ..moveTo(0, -s * 0.95)
      ..lineTo(s * 0.8, 0)
      ..lineTo(0, s * 0.95)
      ..lineTo(-s * 0.8, 0)
      ..close();

    final paint = Paint()
      ..color = Colors.white
      ..style = PaintingStyle.fill;
    canvas.drawPath(path, paint);
  }
}

/// Grants a one-time bottom energy barrier that bounces the ball back up
/// if it falls off the bottom of the screen.
class SafetyNetItemEffect extends GameItemEffect {
  const SafetyNetItemEffect();

  @override
  String get id => 'safety_net';

  @override
  String get label => 'SAFETY NET';

  @override
  Color get primaryColor => GameConstants.safetyNetItemColor;

  @override
  double get spawnWeight => 0.8;

  @override
  bool canSpawn(DropBallGame game) => !game.hasSafetyNet;

  @override
  void apply(DropBallGame game) {
    game.activateSafetyNet();
  }

  @override
  void renderIcon(Canvas canvas, double radius) {
    final s = radius * 0.52;
    final strokePaint = Paint()
      ..color = Colors.white
      ..style = PaintingStyle.stroke
      ..strokeWidth = 2.0
      ..strokeCap = StrokeCap.round
      ..strokeJoin = StrokeJoin.round;

    // Upward bounce chevron above a horizontal net bar
    final chevron = Path()
      ..moveTo(-s * 0.55, -s * 0.05)
      ..lineTo(0, -s * 0.65)
      ..lineTo(s * 0.55, -s * 0.05);
    canvas.drawPath(chevron, strokePaint);
    canvas.drawLine(
      Offset(-s * 0.8, s * 0.55),
      Offset(s * 0.8, s * 0.55),
      strokePaint,
    );
  }
}

/// Instantly converts all hazard platforms currently on screen into safe ones.
class PurifyItemEffect extends GameItemEffect {
  const PurifyItemEffect();

  @override
  String get id => 'purify';

  @override
  String get label => 'PURIFY';

  @override
  Color get primaryColor => GameConstants.purifyItemColor;

  @override
  double get spawnWeight => 0.85;

  @override
  bool canSpawn(DropBallGame game) => game.hasHazardPlatformsOnScreen;

  @override
  void apply(DropBallGame game) {
    game.purifyHazardPlatforms();
  }

  @override
  void renderIcon(Canvas canvas, double radius) {
    final s = radius * 0.58;
    // 4-point star sparkle
    final path = Path()
      ..moveTo(0, -s)
      ..quadraticBezierTo(0, 0, s, 0)
      ..quadraticBezierTo(0, 0, 0, s)
      ..quadraticBezierTo(0, 0, -s, 0)
      ..quadraticBezierTo(0, 0, 0, -s)
      ..close();

    final paint = Paint()
      ..color = Colors.white
      ..style = PaintingStyle.fill;
    canvas.drawPath(path, paint);
  }
}

/// Temporarily pulls nearby collectible items toward the ball.
class MagnetItemEffect extends GameItemEffect {
  const MagnetItemEffect();

  @override
  String get id => 'magnet';

  @override
  String get label => 'MAGNET';

  @override
  Color get primaryColor => GameConstants.magnetItemColor;

  @override
  double get spawnWeight => 0.95;

  @override
  void apply(DropBallGame game) {
    game.activateMagnet(GameConstants.magnetDuration);
  }

  @override
  void renderIcon(Canvas canvas, double radius) {
    final s = radius * 0.48;
    final strokePaint = Paint()
      ..color = Colors.white
      ..style = PaintingStyle.stroke
      ..strokeWidth = 2.2
      ..strokeCap = StrokeCap.round;

    // U-shaped magnet
    final path = Path()
      ..moveTo(-s * 0.72, -s * 0.65)
      ..lineTo(-s * 0.72, s * 0.1)
      ..arcToPoint(
        Offset(s * 0.72, s * 0.1),
        radius: Radius.circular(s * 0.72),
        clockwise: false,
      )
      ..lineTo(s * 0.72, -s * 0.65);
    canvas.drawPath(path, strokePaint);
  }
}

/// Temporarily boosts horizontal steering speed and reduces max fall speed.
class SwiftItemEffect extends GameItemEffect {
  const SwiftItemEffect();

  @override
  String get id => 'swift';

  @override
  String get label => 'SWIFT';

  @override
  Color get primaryColor => GameConstants.swiftItemColor;

  @override
  double get spawnWeight => 0.95;

  @override
  void apply(DropBallGame game) {
    game.activateSwift(GameConstants.swiftDuration);
  }

  @override
  void renderIcon(Canvas canvas, double radius) {
    final s = radius * 0.56;
    // Lightning bolt
    final path = Path()
      ..moveTo(s * 0.18, -s * 0.95)
      ..lineTo(-s * 0.62, s * 0.08)
      ..lineTo(-s * 0.05, s * 0.08)
      ..lineTo(-s * 0.22, s * 0.95)
      ..lineTo(s * 0.62, -s * 0.1)
      ..lineTo(s * 0.05, -s * 0.1)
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
            DoubleScoreItemEffect(),
            BonusGemItemEffect(),
            SafetyNetItemEffect(),
            PurifyItemEffect(),
            MagnetItemEffect(),
            SwiftItemEffect(),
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
