import 'package:flame/collisions.dart';
import 'package:flame/components.dart';
import 'package:flutter/material.dart';

import '../../core/constants/game_constants.dart';
import '../drop_ball_game.dart';

/// Top spiked ceiling boundary. Colliding with it costs 1 life.
class CeilingHazardComponent extends PositionComponent
    with HasGameReference<DropBallGame> {
  CeilingHazardComponent()
    : super(
        position: Vector2(0, GameConstants.ceilingHeight),
        anchor: Anchor.topLeft,
        priority: 15,
      );

  static const double spikeHeight = 8.0;
  Path _spikesPath = Path();
  RectangleHitbox? _hitbox;

  final Paint _spikePaint = Paint()
    ..color = GameConstants.hazardPlatformColor.withValues(alpha: 0.9)
    ..style = PaintingStyle.fill;

  final Paint _barPaint = Paint()
    ..color = GameConstants.hazardPlatformColor.withValues(alpha: 0.35)
    ..style = PaintingStyle.fill;

  @override
  Future<void> onLoad() async {
    await super.onLoad();
    _rebuildGeometry(game.size.x);
    _hitbox = RectangleHitbox(
      size: size,
      collisionType: CollisionType.passive,
    );
    add(_hitbox!);
  }

  @override
  void onGameResize(Vector2 size) {
    super.onGameResize(size);
    _rebuildGeometry(size.x);
    _hitbox?.size.setFrom(this.size);
  }

  void _rebuildGeometry(double width) {
    if (width <= 0) return;
    size = Vector2(width, spikeHeight + 4);
    final path = Path();
    const spikeWidth = 12.0;
    final count = (width / spikeWidth).ceil();

    for (var i = 0; i < count; i++) {
      final sx = i * spikeWidth;
      path
        ..moveTo(sx, 4)
        ..lineTo(sx + spikeWidth / 2, 4 + spikeHeight)
        ..lineTo(sx + spikeWidth, 4)
        ..close();
    }
    _spikesPath = path;
  }

  @override
  void render(Canvas canvas) {
    super.render(canvas);
    canvas.drawRect(Rect.fromLTWH(0, 0, size.x, 4), _barPaint);
    canvas.drawPath(_spikesPath, _spikePaint);
  }
}
