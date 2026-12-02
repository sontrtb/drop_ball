import 'dart:collection';
import 'dart:math';
import 'package:flame/collisions.dart';
import 'package:flame/components.dart';
import 'package:flutter/material.dart';

import '../../core/constants/game_constants.dart';
import '../drop_ball_game.dart';
import 'ceiling_hazard_component.dart';
import 'items/item_component.dart';
import 'platform_component.dart';

/// The player-controlled bouncing ball.
class BallComponent extends PositionComponent
    with CollisionCallbacks, HasGameReference<DropBallGame> {
  BallComponent({this.radius = GameConstants.ballRadius})
    : super(
        size: Vector2.all(radius * 2),
        anchor: Anchor.center,
        priority: 10,
      );

  final double radius;

  double velocityY = 0.0;
  double moveDirection = 0.0; // -1.0 (left), 0.0 (none), 1.0 (right)
  double _invulnerableTimer = 0.0;
  double _squashTimer = 0.0;
  PlatformComponent? _lastBouncePlatform;
  double _bounceAmplitude = 0.0;

  final Queue<Vector2> _trailPositions = ListQueue<Vector2>(8);
  double _trailSampleTimer = 0.0;

  late final Paint _ballPaint;
  late final Paint _glowPaint;
  late final Paint _corePaint;
  late final Paint _armorAuraPaint;
  late final Paint _armorRingPaint;
  late final Paint _magnetRingPaint;
  final Paint _trailPaint = Paint()..style = PaintingStyle.fill;

  bool get isInvulnerable => _invulnerableTimer > 0;
  double get invulnerableTimer => _invulnerableTimer;

  @override
  Future<void> onLoad() async {
    await super.onLoad();

    _ballPaint = Paint()
      ..color = GameConstants.ballColor
      ..style = PaintingStyle.fill;

    _glowPaint = Paint()
      ..color = GameConstants.ballGlowColor
      ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 10);

    _corePaint = Paint()
      ..color = Colors.white.withValues(alpha: 0.75)
      ..style = PaintingStyle.fill;

    _armorAuraPaint = Paint()
      ..color = GameConstants.armorItemColor.withValues(alpha: 0.25)
      ..style = PaintingStyle.fill;

    _armorRingPaint = Paint()
      ..color = GameConstants.armorItemColor
      ..style = PaintingStyle.stroke
      ..strokeWidth = 2.2;

    _magnetRingPaint = Paint()
      ..color = GameConstants.magnetItemColor.withValues(alpha: 0.55)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.6;

    add(
      CircleHitbox(
        radius: radius,
        collisionType: CollisionType.active,
      ),
    );
  }

  void resetState(Vector2 spawnPosition, {bool withInvulnerability = false}) {
    position.setFrom(spawnPosition);
    velocityY = 0.0;
    _squashTimer = 0.0;
    _lastBouncePlatform = null;
    _bounceAmplitude = 0.0;
    _trailPositions.clear();
    _invulnerableTimer = withInvulnerability
        ? GameConstants.respawnInvulnerabilityDuration
        : 0.0;
  }

  void restoreState({
    required Vector2 position,
    required double velocityY,
    required double invulnerableTimer,
  }) {
    this.position.setFrom(position);
    this.velocityY = velocityY;
    moveDirection = 0.0;
    _squashTimer = 0.0;
    _lastBouncePlatform = null;
    _bounceAmplitude = 0.0;
    _trailPositions.clear();
    _invulnerableTimer = invulnerableTimer;
  }

  void grantBriefInvulnerability() {
    _invulnerableTimer = GameConstants.respawnInvulnerabilityDuration;
  }

  @override
  void update(double dt) {
    super.update(dt);
    if (!game.isPlaying) return;

    if (_invulnerableTimer > 0) {
      _invulnerableTimer = max(0.0, _invulnerableTimer - dt);
    }
    if (_squashTimer > 0) {
      _squashTimer = max(0.0, _squashTimer - dt * 6.0);
    }

    // Ball speed (horizontal & vertical physics) remains unaffected by slow motion,
    // while Swift boosts horizontal steering and softens max fall speed.
    final horizontalSpeed =
        GameConstants.horizontalSpeed *
        (game.isSwiftActive ? GameConstants.swiftHorizontalMultiplier : 1.0);
    if (moveDirection != 0) {
      position.x += moveDirection * horizontalSpeed * dt;
      position.x = position.x.clamp(radius, game.size.x - radius);
    }

    // Apply gravity & vertical motion
    final maxFallSpeed =
        GameConstants.maxFallSpeed *
        (game.isSwiftActive ? GameConstants.swiftMaxFallMultiplier : 1.0);
    velocityY = min(
      velocityY + GameConstants.gravity * dt,
      maxFallSpeed,
    );
    position.y += velocityY * dt;

    // Clear platform bounce reference once the ball leaves the platform horizontally or drops past it
    if (_lastBouncePlatform != null) {
      final p = _lastBouncePlatform!;
      final offHorizontally =
          position.x < p.position.x - radius * 0.7 ||
          position.x > p.position.x + p.size.x + radius * 0.7;
      if (!p.isMounted ||
          offHorizontally ||
          position.y > p.position.y + p.size.y) {
        _lastBouncePlatform = null;
        _bounceAmplitude = 0.0;
      }
    }

    // Sample trail positions for visual polish
    _trailSampleTimer += dt;
    if (_trailSampleTimer >= 0.022) {
      _trailSampleTimer = 0.0;
      if (_trailPositions.length >= 6) {
        _trailPositions.removeFirst();
      }
      _trailPositions.addLast(position.clone());
    }

    // Check bottom boundary (Safety Net saves the ball once before out-of-bounds)
    final safetyNetY = game.size.y - GameConstants.safetyNetBottomOffset;
    if (game.hasSafetyNet && position.y + radius >= safetyNetY) {
      if (game.tryConsumeSafetyNet()) {
        position.y = safetyNetY - radius - 1.0;
        velocityY = -GameConstants.safetyNetBounceVelocity;
        _squashTimer = 1.0;
        _lastBouncePlatform = null;
        _bounceAmplitude = 0.0;
        grantBriefInvulnerability();
      }
    } else if (position.y - radius > game.size.y) {
      game.handleBallOutOfBounds();
    }
  }

  @override
  void onCollisionStart(
    Set<Vector2> intersectionPoints,
    PositionComponent other,
  ) {
    super.onCollisionStart(intersectionPoints, other);
    if (!game.isPlaying) return;

    if (other is ItemComponent) {
      other.collect();
      return;
    }

    if (other is CeilingHazardComponent) {
      position.y = other.position.y + other.size.y + radius + 2;
      velocityY = max(velocityY, 120.0);
      if (!isInvulnerable) {
        game.handleHazardCollision(respawnNeeded: true);
      }
      return;
    }

    _handlePlatformCollision(other);
  }

  @override
  void onCollision(Set<Vector2> intersectionPoints, PositionComponent other) {
    super.onCollision(intersectionPoints, other);
    if (!game.isPlaying) return;

    if (other is CeilingHazardComponent) {
      position.y = other.position.y + other.size.y + radius + 2;
      velocityY = max(velocityY, 120.0);
      if (!isInvulnerable) {
        game.handleHazardCollision(respawnNeeded: true);
      }
      return;
    }

    _handlePlatformCollision(other);
  }

  void _handlePlatformCollision(PositionComponent other) {
    if (other is! PlatformComponent) return;

    final withinHorizontalBounds =
        position.x >= other.position.x - radius * 0.7 &&
        position.x <= other.position.x + other.size.x + radius * 0.7;

    if (!withinHorizontalBounds) return;

    // Check if the ball is landing on the top surface of the platform
    final isLandingOnTop =
        velocityY >= -game.effectiveScrollSpeed * 0.6 &&
        position.y <= other.position.y + other.size.y * 0.85;

    if (!isLandingOnTop) return;

    if (other.isHazard && !game.isArmorActive && _lastBouncePlatform != other) {
      position.y = other.position.y - radius - 1.0;
      velocityY = -game.effectiveScrollSpeed - 160.0;
      _squashTimer = 0.8;
      _lastBouncePlatform = null;
      _bounceAmplitude = 0.0;
      if (!isInvulnerable) {
        other.removeFromParent();
        game.handleHazardCollision(respawnNeeded: false);
      }
      return;
    }

    // Normal platform: damped bounce that decays and settles on the bar
    final isNewPlatformLanding = _lastBouncePlatform != other;
    final impactVelocityY = velocityY;
    if (isNewPlatformLanding) {
      _lastBouncePlatform = other;
      if (velocityY > 110.0) {
        _bounceAmplitude = min(
          GameConstants.maxBounceAmplitude,
          velocityY * GameConstants.bounceRestitution,
        );
      } else {
        _bounceAmplitude = 0.0;
      }
    } else if (_bounceAmplitude >= GameConstants.minBounceAmplitude) {
      _bounceAmplitude *= GameConstants.bounceRestitution;
    }

    if (_bounceAmplitude >= GameConstants.minBounceAmplitude) {
      position.y = other.position.y - radius - 1.0;
      velocityY = -game.effectiveScrollSpeed - _bounceAmplitude;
      _squashTimer = (_bounceAmplitude / GameConstants.maxBounceAmplitude)
          .clamp(0.25, 1.0);
      if (isNewPlatformLanding) {
        game.soundService.playBounce();
      }
    } else {
      // Settle smoothly on the platform without further bouncing
      if (isNewPlatformLanding && impactVelocityY > 25.0) {
        game.soundService.playBounce();
      }
      _bounceAmplitude = 0.0;
      position.y = other.position.y - radius;
      velocityY = 0.0;
    }
  }

  @override
  void render(Canvas canvas) {
    super.render(canvas);

    // Blink effect while invulnerable
    if (isInvulnerable && ((_invulnerableTimer * 14).floor() % 2 == 1)) {
      return;
    }

    final center = Offset(radius, radius);

    // Draw motion trail in local coordinates
    var index = 0;
    for (final trailPos in _trailPositions) {
      index++;
      final progress = index / (_trailPositions.length + 1);
      final localOffset = Offset(
        center.dx + (trailPos.x - position.x),
        center.dy + (trailPos.y - position.y),
      );
      final trailBaseColor = game.isSwiftActive
          ? GameConstants.swiftItemColor
          : GameConstants.ballColor;
      _trailPaint.color = trailBaseColor.withValues(
        alpha: progress * 0.24,
      );
      canvas.drawCircle(localOffset, radius * (0.45 + progress * 0.35), _trailPaint);
    }

    // Subtle squash & stretch when bouncing
    canvas.save();
    canvas.translate(center.dx, center.dy);
    if (_squashTimer > 0) {
      final s = sin(_squashTimer * pi) * 0.22;
      canvas.scale(1.0 + s, 1.0 - s);
    }

    canvas.drawCircle(Offset.zero, radius * 1.25, _glowPaint);
    canvas.drawCircle(Offset.zero, radius, _ballPaint);
    canvas.drawCircle(
      Offset(-radius * 0.28, -radius * 0.28),
      radius * 0.34,
      _corePaint,
    );
    if (game.isArmorActive) {
      canvas.drawCircle(Offset.zero, radius * 1.38, _armorAuraPaint);
      canvas.drawCircle(Offset.zero, radius * 1.38, _armorRingPaint);
    }
    if (game.isMagnetActive) {
      canvas.drawCircle(Offset.zero, radius * 1.68, _magnetRingPaint);
    }
    canvas.restore();
  }
}
