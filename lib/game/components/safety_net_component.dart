import 'dart:math';
import 'package:flame/components.dart';
import 'package:flutter/material.dart';

import '../../core/constants/game_constants.dart';
import '../drop_ball_game.dart';

/// Energy barrier rendered along the bottom edge when Safety Net is active.
/// Saves the ball once from falling out of bounds.
class SafetyNetComponent extends PositionComponent
    with HasGameReference<DropBallGame> {
  SafetyNetComponent() : super(priority: 15);

  double _pulseTimer = 0.0;

  @override
  void onGameResize(Vector2 size) {
    super.onGameResize(size);
    this.size = Vector2(size.x, 8.0);
    position = Vector2(0, size.y - GameConstants.safetyNetBottomOffset);
  }

  @override
  void update(double dt) {
    super.update(dt);
    if (!game.isPlaying || !game.hasSafetyNet) return;
    _pulseTimer += dt * 5.0;
  }

  @override
  void render(Canvas canvas) {
    super.render(canvas);
    if (!game.hasSafetyNet || size.x <= 0) return;

    final pulse = 0.7 + 0.3 * sin(_pulseTimer);
    final glowPaint = Paint()
      ..color = GameConstants.safetyNetItemColor.withValues(alpha: 0.35 * pulse)
      ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 8);

    final barPaint = Paint()
      ..color = GameConstants.safetyNetItemColor.withValues(alpha: 0.9 * pulse)
      ..style = PaintingStyle.fill;

    final corePaint = Paint()
      ..color = Colors.white.withValues(alpha: 0.75 * pulse)
      ..style = PaintingStyle.fill;

    final rect = Rect.fromLTWH(8, 2, size.x - 16, 4);
    final rrect = RRect.fromRectAndRadius(rect, const Radius.circular(3));

    canvas.drawRRect(rrect.inflate(2), glowPaint);
    canvas.drawRRect(rrect, barPaint);
    canvas.drawRRect(
      RRect.fromRectAndRadius(
        Rect.fromLTWH(12, 3, size.x - 24, 1.5),
        const Radius.circular(1),
      ),
      corePaint,
    );
  }
}
