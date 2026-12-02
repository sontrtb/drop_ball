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

  /// Full Flutter asset path for this booster's image (e.g. `assets/images/items/heart.png`).
  String get imageAsset;

  /// Relative path under `assets/images/` used by Flame's image cache.
  String get flameImagePath => imageAsset.replaceFirst('assets/images/', '');

  double get spawnWeight => 1.0;

  /// Whether this item is eligible to spawn in the current game state.
  bool canSpawn(DropBallGame game) => true;

  /// Applies the item's gameplay effect when collected by the ball.
  void apply(DropBallGame game);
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
  String get imageAsset => GameConstants.heartItemImage;

  @override
  double get spawnWeight => 1.0;

  @override
  bool canSpawn(DropBallGame game) =>
      game.livesNotifier.value < GameConstants.maxLives;

  @override
  void apply(DropBallGame game) {
    game.gainLife(1);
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
  String get imageAsset => GameConstants.slowMoItemImage;

  @override
  double get spawnWeight => 1.1;

  @override
  void apply(DropBallGame game) {
    game.activateSlowMotion(GameConstants.slowMotionDuration);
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
  String get imageAsset => GameConstants.armorItemImage;

  @override
  double get spawnWeight => 1.0;

  @override
  void apply(DropBallGame game) {
    game.activateArmor(GameConstants.armorDuration);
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
  String get imageAsset => GameConstants.doubleScoreItemImage;

  @override
  double get spawnWeight => 1.0;

  @override
  void apply(DropBallGame game) {
    game.activateDoubleScore(GameConstants.doubleScoreDuration);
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
  String get imageAsset => GameConstants.bonusGemItemImage;

  @override
  double get spawnWeight => 0.85;

  @override
  void apply(DropBallGame game) {
    game.collectBonusGem();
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
  String get imageAsset => GameConstants.safetyNetItemImage;

  @override
  double get spawnWeight => 0.8;

  @override
  bool canSpawn(DropBallGame game) => !game.hasSafetyNet;

  @override
  void apply(DropBallGame game) {
    game.activateSafetyNet();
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
  String get imageAsset => GameConstants.purifyItemImage;

  @override
  double get spawnWeight => 0.85;

  @override
  bool canSpawn(DropBallGame game) => game.hasHazardPlatformsOnScreen;

  @override
  void apply(DropBallGame game) {
    game.purifyHazardPlatforms();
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
  String get imageAsset => GameConstants.magnetItemImage;

  @override
  double get spawnWeight => 0.95;

  @override
  void apply(DropBallGame game) {
    game.activateMagnet(GameConstants.magnetDuration);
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
  String get imageAsset => GameConstants.swiftItemImage;

  @override
  double get spawnWeight => 0.95;

  @override
  void apply(DropBallGame game) {
    game.activateSwift(GameConstants.swiftDuration);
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

  GameItemEffect? findById(String id) {
    for (final effect in _effects) {
      if (effect.id == id) return effect;
    }
    return null;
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
