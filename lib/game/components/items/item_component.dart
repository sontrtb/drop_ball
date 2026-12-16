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
  final Vector2 _renderPosition = Vector2.zero();
  late final Vector2 _renderSize = Vector2.all(radius * 2.5);
  final Vector2 _toBall = Vector2.zero();

  @override
  Future<void> onLoad() async {
    await super.onLoad();

    final glowRadius = radius * 1.75;
    _glowPaint = Paint()
      ..shader = RadialGradient(
        colors: [
          effect.primaryColor.withValues(alpha: 0.42),
          effect.primaryColor.withValues(alpha: 0.14),
          effect.primaryColor.withValues(alpha: 0.0),
        ],
        stops: const [0.0, 0.55, 1.0],
      ).createShader(Rect.fromCircle(center: Offset.zero, radius: glowRadius));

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
      _toBall
        ..setFrom(game.ball.position)
        ..sub(position);
      final dist = _toBall.length;
      if (dist > 1.0 && dist <= GameConstants.magnetRange) {
        _toBall.scale(GameConstants.magnetPullSpeed * dt / dist);
        position.add(_toBall);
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
    final centerDx = radius;
    final centerDy = radius + bobOffset;

    canvas.save();
    canvas.translate(centerDx, centerDy);
    canvas.drawCircle(Offset.zero, radius * 1.75, _glowPaint);
    canvas.restore();

    final sprite = _sprite;
    if (sprite != null) {
      _renderPosition.setValues(centerDx, centerDy);
      sprite.render(
        canvas,
        position: _renderPosition,
        size: _renderSize,
        anchor: Anchor.center,
      );
    } else {
      canvas.drawCircle(Offset(centerDx, centerDy), radius, _fallbackOrbPaint);
    }
  }
}
