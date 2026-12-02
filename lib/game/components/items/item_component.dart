import 'dart:math';
import 'package:flame/collisions.dart';
import 'package:flame/components.dart';
import 'package:flutter/material.dart';

import '../../../core/constants/game_constants.dart';
import '../../drop_ball_game.dart';
import 'item_effect.dart';

/// Collectible item component that floats above a platform and moves upward
/// with the game's scroll speed.
class ItemComponent extends PositionComponent
    with HasGameReference<DropBallGame> {
  ItemComponent({
    required this.effect,
    required Vector2 position,
    this.radius = GameConstants.itemRadius,
  }) : super(
         position: position,
         size: Vector2.all(radius * 2),
         anchor: Anchor.center,
       );

  final GameItemEffect effect;
  final double radius;

  double _bobTimer = 0.0;
  bool _collected = false;

  Sprite? _sprite;
  late final Paint _glowPaint;
  late final Paint _fallbackOrbPaint;

  @override
  Future<void> onLoad() async {
    await super.onLoad();

    _glowPaint = Paint()
      ..color = effect.primaryColor.withValues(alpha: 0.34)
      ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 9);

    _fallbackOrbPaint = Paint()
      ..color = effect.primaryColor
      ..style = PaintingStyle.fill;

    try {
      _sprite = await game.loadSprite(effect.flameImagePath);
    } catch (_) {
      // Headless unit tests may not have an active asset bundle.
      _sprite = null;
    }

    add(
      CircleHitbox(
        radius: radius,
        collisionType: CollisionType.passive,
      ),
    );
  }

  void collect() {
    if (_collected) return;
    _collected = true;
    effect.apply(game);
    game.spawnFloatingText(
      effect.label,
      effect.primaryColor,
      position.clone(),
    );
    game.soundService.playPickup();
    removeFromParent();
  }

  @override
  void update(double dt) {
    super.update(dt);
    if (!game.isPlaying) return;

    _bobTimer += dt * 4.2;

    if (game.isMagnetActive) {
      final toBall = game.ball.position - position;
      final dist = toBall.length;
      if (dist > 1.0 && dist <= GameConstants.magnetRange) {
        toBall.normalize();
        position.add(toBall * (GameConstants.magnetPullSpeed * dt));
      } else {
        position.y -= game.effectiveScrollSpeed * dt;
      }
    } else {
      position.y -= game.effectiveScrollSpeed * dt;
    }

    if (position.y + radius < 0) {
      removeFromParent();
    }
  }

  @override
  void render(Canvas canvas) {
    super.render(canvas);
    final bobOffset = sin(_bobTimer) * 3.0;
    final center = Offset(radius, radius + bobOffset);

    canvas.drawCircle(center, radius * 1.25, _glowPaint);

    final sprite = _sprite;
    if (sprite != null) {
      final drawSize = radius * 2.5;
      sprite.render(
        canvas,
        position: Vector2(center.dx, center.dy),
        size: Vector2.all(drawSize),
        anchor: Anchor.center,
      );
    } else {
      canvas.drawCircle(center, radius, _fallbackOrbPaint);
    }
  }
}
