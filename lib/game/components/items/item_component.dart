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

  late final Paint _glowPaint;
  late final Paint _orbPaint;
  late final Paint _borderPaint;

  @override
  Future<void> onLoad() async {
    await super.onLoad();

    _glowPaint = Paint()
      ..color = effect.primaryColor.withValues(alpha: 0.32)
      ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 8);

    _orbPaint = Paint()
      ..color = effect.primaryColor
      ..style = PaintingStyle.fill;

    _borderPaint = Paint()
      ..color = Colors.white.withValues(alpha: 0.75)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.6;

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
    final center = Offset(radius, radius + sin(_bobTimer) * 3.0);

    canvas.drawCircle(center, radius * 1.28, _glowPaint);
    canvas.drawCircle(center, radius, _orbPaint);
    canvas.drawCircle(center, radius, _borderPaint);

    canvas.save();
    canvas.translate(center.dx, center.dy);
    effect.renderIcon(canvas, radius);
    canvas.restore();
  }
}
