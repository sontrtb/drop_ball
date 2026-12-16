import 'package:flame/collisions.dart';
import 'package:flame/components.dart';
import 'package:flutter/material.dart';

import '../../core/constants/game_constants.dart';
import '../drop_ball_game.dart';

enum PlatformType { normal, hazard }

/// Horizontal bar (floor segment) that moves upward continuously.
class PlatformComponent extends PositionComponent
    with HasGameReference<DropBallGame> {
  PlatformComponent({
    required Vector2 position,
    required Vector2 size,
    this.type = PlatformType.normal,
    this.isScored = false,
  }) : _previousY = position.y,
       super(
         position: position,
         size: size,
         anchor: Anchor.topLeft,
       );

  PlatformType type;
  bool isScored;
  double _previousY;

  double get previousY => _previousY;

  late final RRect _bodyRRect;
  late final RRect _highlightRRect;
  Path? _spikesPath;

  static final Paint _normalPaint = Paint()
    ..color = GameConstants.normalPlatformColor
    ..style = PaintingStyle.fill;

  static final Paint _normalHighlightPaint = Paint()
    ..color = Colors.white
    ..style = PaintingStyle.fill;

  static final Paint _hazardPaint = Paint()
    ..color = GameConstants.hazardPlatformColor
    ..style = PaintingStyle.fill;

  static final Paint _spikePaint = Paint()
    ..color = GameConstants.hazardSpikeColor
    ..style = PaintingStyle.fill;

  bool get isHazard => type == PlatformType.hazard;

  /// Converts a hazard platform into a safe normal platform (used by Purify).
  void purify() {
    if (!isHazard) return;
    type = PlatformType.normal;
    _spikesPath = null;
  }

  @override
  Future<void> onLoad() async {
    await super.onLoad();

    final radius = Radius.circular(size.y * 0.45);
    _bodyRRect = RRect.fromRectAndRadius(
      Rect.fromLTWH(0, 0, size.x, size.y),
      radius,
    );
    _highlightRRect = RRect.fromRectAndRadius(
      Rect.fromLTWH(4, 1.2, size.x - 8, (size.y * 0.25).clamp(1.2, 2.5)),
      radius,
    );

    if (isHazard) {
      final path = Path();
      const spikeWidth = 8.0;
      const spikeHeight = 5.0;
      final count = (size.x / spikeWidth).floor();
      final startX = (size.x - count * spikeWidth) / 2;

      for (var i = 0; i < count; i++) {
        final sx = startX + i * spikeWidth;
        path
          ..moveTo(sx, 2)
          ..lineTo(sx + spikeWidth / 2, -spikeHeight)
          ..lineTo(sx + spikeWidth, 2)
          ..close();
      }
      _spikesPath = path;
    }

    add(
      RectangleHitbox(
        collisionType: CollisionType.passive,
      ),
    );
  }

  @override
  void update(double dt) {
    super.update(dt);
    if (!game.isPlaying) return;

    _previousY = position.y;
    position.y -= game.effectiveScrollSpeed * dt;

    // Score a point when the ball passes below this platform floor
    if (!isScored && game.ball.isMounted) {
      if (position.y + size.y < game.ball.position.y - game.ball.radius) {
        isScored = true;
        game.incrementScore();
      }
    }

    // Remove platform once it scrolls above the ceiling
    if (position.y + size.y < 0) {
      removeFromParent();
    }
  }

  @override
  void render(Canvas canvas) {
    super.render(canvas);
    if (isHazard) {
      if (_spikesPath != null) {
        canvas.drawPath(_spikesPath!, _spikePaint);
      }
      canvas.drawRRect(_bodyRRect, _hazardPaint);
    } else {
      canvas.drawRRect(_bodyRRect, _normalPaint);
      canvas.drawRRect(_highlightRRect, _normalHighlightPaint);
    }
  }
}
