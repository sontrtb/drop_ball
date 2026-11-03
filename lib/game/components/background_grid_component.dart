import 'package:flame/components.dart';
import 'package:flutter/material.dart';

import '../../core/constants/game_constants.dart';
import '../drop_ball_game.dart';

/// Renders a clean, minimalist gradient background with subtle scrolling
/// grid lines to give a sense of upward velocity.
class BackgroundGridComponent extends Component
    with HasGameReference<DropBallGame> {
  BackgroundGridComponent() : super(priority: -10);

  static const double _gridSpacing = 64.0;
  double _scrollOffset = 0.0;

  Rect _screenRect = Rect.zero;
  Paint _bgPaint = Paint();
  final Paint _linePaint = Paint()
    ..color = GameConstants.gridLineColor
    ..strokeWidth = 1.0;

  @override
  void onGameResize(Vector2 size) {
    super.onGameResize(size);
    _screenRect = Rect.fromLTWH(0, 0, size.x, size.y);
    _bgPaint = Paint()
      ..shader = const LinearGradient(
        begin: Alignment.topCenter,
        end: Alignment.bottomCenter,
        colors: [
          GameConstants.backgroundTop,
          GameConstants.backgroundBottom,
        ],
      ).createShader(_screenRect);
  }

  @override
  void update(double dt) {
    super.update(dt);
    if (!game.isPlaying) return;

    _scrollOffset =
        (_scrollOffset + game.effectiveScrollSpeed * 0.35 * dt) % _gridSpacing;
  }

  @override
  void render(Canvas canvas) {
    canvas.drawRect(_screenRect, _bgPaint);

    final width = _screenRect.width;
    final height = _screenRect.height;

    // Vertical lines
    for (var x = _gridSpacing / 2; x < width; x += _gridSpacing) {
      canvas.drawLine(Offset(x, 0), Offset(x, height), _linePaint);
    }

    // Scrolling horizontal lines
    for (var y = -_scrollOffset; y < height; y += _gridSpacing) {
      if (y >= 0) {
        canvas.drawLine(Offset(0, y), Offset(width, y), _linePaint);
      }
    }
  }
}
