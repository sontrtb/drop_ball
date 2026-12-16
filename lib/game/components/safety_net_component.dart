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
  RRect _barRRect = RRect.zero;
  RRect _glowRRect = RRect.zero;
  RRect _coreRRect = RRect.zero;

  final Paint _glowPaint = Paint()..style = PaintingStyle.fill;
  final Paint _barPaint = Paint()..style = PaintingStyle.fill;
  final Paint _corePaint = Paint()..style = PaintingStyle.fill;

  @override
  void onGameResize(Vector2 size) {
    super.onGameResize(size);
    this.size = Vector2(size.x, 8.0);
    position = Vector2(0, size.y - GameConstants.safetyNetBottomOffset);
    if (size.x > 0) {
      _barRRect = RRect.fromRectAndRadius(
        Rect.fromLTWH(8, 2, size.x - 16, 4),
        const Radius.circular(3),
      );
      _glowRRect = _barRRect.inflate(3);
      _coreRRect = RRect.fromRectAndRadius(
        Rect.fromLTWH(12, 3, size.x - 24, 1.5),
        const Radius.circular(1),
      );
    }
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
    _glowPaint.color =
        GameConstants.safetyNetItemColor.withValues(alpha: 0.25 * pulse);
    _barPaint.color =
        GameConstants.safetyNetItemColor.withValues(alpha: 0.9 * pulse);
    _corePaint.color = Colors.white.withValues(alpha: 0.75 * pulse);

    canvas.drawRRect(_glowRRect, _glowPaint);
    canvas.drawRRect(_barRRect, _barPaint);
    canvas.drawRRect(_coreRRect, _corePaint);
  }
}
