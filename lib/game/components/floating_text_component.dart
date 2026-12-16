import 'package:flame/components.dart';
import 'package:flutter/material.dart';

import '../../core/constants/game_constants.dart';
import '../drop_ball_game.dart';

/// Ephemeral floating text pop-up shown when collecting items or triggering
/// special effects (e.g. "+1 LIFE", "2X SCORE", "SAVED!").
class FloatingTextComponent extends PositionComponent
    with HasGameReference<DropBallGame> {
  FloatingTextComponent({
    required this.text,
    required this.color,
    required Vector2 position,
    this.duration = 0.85,
  }) : super(
         position: position,
         anchor: Anchor.center,
         priority: 25,
       );

  final String text;
  final Color color;
  final double duration;

  double _elapsed = 0.0;
  TextPainter? _textPainter;
  Offset _paintOffset = Offset.zero;
  Rect _layerRect = Rect.zero;
  final Paint _fadePaint = Paint();

  TextPainter _ensurePainter() {
    final existing = _textPainter;
    if (existing != null) return existing;

    final style = TextStyle(
      fontFamily: GameConstants.fontFamily,
      fontSize: 13,
      fontWeight: FontWeight.w800,
      letterSpacing: 0.8,
      color: color,
      shadows: [
        Shadow(
          color: Colors.black.withValues(alpha: 0.75),
          blurRadius: 4,
          offset: const Offset(0, 1),
        ),
      ],
    );

    final painter = TextPainter(
      text: TextSpan(text: text, style: style),
      textDirection: TextDirection.ltr,
    )..layout();

    _paintOffset = Offset(-painter.width / 2, -painter.height / 2);
    _layerRect = Rect.fromLTWH(
      _paintOffset.dx,
      _paintOffset.dy,
      painter.width,
      painter.height,
    ).inflate(8.0);
    _textPainter = painter;
    return painter;
  }

  @override
  Future<void> onLoad() async {
    await super.onLoad();
    _ensurePainter();
  }

  @override
  void onRemove() {
    _textPainter?.dispose();
    _textPainter = null;
    super.onRemove();
  }

  @override
  void update(double dt) {
    super.update(dt);
    if (!game.isPlaying) return;

    _elapsed += dt;
    position.y -= 48.0 * dt;

    if (_elapsed >= duration) {
      removeFromParent();
    }
  }

  @override
  void render(Canvas canvas) {
    super.render(canvas);
    final painter = _ensurePainter();
    final progress = (_elapsed / duration).clamp(0.0, 1.0);
    final opacity = (1.0 - progress * progress).clamp(0.0, 1.0);

    if (opacity < 0.99) {
      _fadePaint.color = Colors.white.withValues(alpha: opacity);
      canvas.saveLayer(_layerRect, _fadePaint);
      painter.paint(canvas, _paintOffset);
      canvas.restore();
    } else {
      painter.paint(canvas, _paintOffset);
    }
  }
}
