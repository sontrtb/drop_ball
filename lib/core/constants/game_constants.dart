import 'package:flutter/material.dart';

/// Central configuration and tuning parameters for DROP BALL.
abstract final class GameConstants {
  // Overlay identifiers
  static const String hudOverlay = 'HudOverlay';
  static const String pauseOverlay = 'PauseOverlay';
  static const String gameOverOverlay = 'GameOverOverlay';

  // Typography
  static const String fontFamily = 'Fredoka';

  // Audio asset filenames (relative to assets/audios/)
  static const String ballTapSound = 'ball-tap.mp3';
  static const String skillPickupSound = 'skill-pickup.wav';
  static const String ballDropSound = 'ball_drop.mp3';
  static const String gameOverSound = 'game_over.mp3';

  // Icon asset paths
  static const String musicIconAsset = 'assets/icons/music.svg';
  static const String noMusicIconAsset = 'assets/icons/no-music.svg';
  static const String changeIconAsset = 'assets/icons/change.svg';
  static const String settingsIconAsset = 'assets/icons/settings.svg';
  static const String cupIconAsset = 'assets/icons/cup.png';

  // Booster item image asset paths
  static const String heartItemImage = 'assets/images/items/heart.png';
  static const String slowMoItemImage = 'assets/images/items/slow_motion.png';
  static const String armorItemImage = 'assets/images/items/armor.png';
  static const String doubleScoreItemImage =
      'assets/images/items/double_score.png';
  static const String bonusGemItemImage = 'assets/images/items/bonus_gem.png';
  static const String safetyNetItemImage =
      'assets/images/items/safety_net.png';
  static const String purifyItemImage = 'assets/images/items/purify.png';
  static const String magnetItemImage = 'assets/images/items/magnet.png';
  static const String swiftItemImage = 'assets/images/items/swift.png';

  // Lives system
  static const int initialLives = 3;
  static const int maxLives = 5;

  // Ball physics
  static const double maxUpdateDt = 0.05;
  static const double ballRadius = 9.0;
  static const double gravity = 1080.0;
  static const double bounceVelocity = -340.0;
  static const double bounceRestitution = 0.48;
  static const double maxBounceAmplitude = 190.0;
  static const double minBounceAmplitude = 50.0;
  static const double maxFallSpeed = 650.0;
  static const double horizontalSpeed = 440.0;
  static const double respawnInvulnerabilityDuration = 1.4;

  // Platform & scrolling speeds
  static const double initialScrollSpeed = 110.0;
  static const double maxScrollSpeed = 340.0;
  static const double scrollAccelerationPerSecond = 1.5;
  static const double platformHeight = 7.0;
  static const double verticalPlatformSpacing = 92.0;
  static const double minPlatformWidthRatio = 0.17;
  static const double maxPlatformWidthRatio = 0.30;

  // Ceiling & bottom boundaries
  static const double ceilingHeight = 58.0;
  static const double controlZoneHeight = 130.0;

  // Hazard generation
  static const double baseHazardChance = 0.16;
  static const double maxHazardChance = 0.34;
  static const int maxConsecutiveHazards = 2;

  // Item system
  static const double itemSpawnChance = 0.24;
  static const double itemRadius = 10.0;
  static const double slowMotionMultiplier = 0.52;
  static const double slowMotionDuration = 6.0;
  static const double armorDuration = 6.0;
  static const double doubleScoreDuration = 8.0;
  static const int bonusGemScore = 5;
  static const double magnetDuration = 7.0;
  static const double magnetRange = 185.0;
  static const double magnetPullSpeed = 380.0;
  static const double swiftDuration = 7.0;
  static const double swiftHorizontalMultiplier = 1.35;
  static const double swiftMaxFallMultiplier = 0.72;
  static const double safetyNetBounceVelocity = 560.0;
  static const double safetyNetBottomOffset = 10.0;

  // Minimalist modern color palette
  static const Color backgroundTop = Color(0xFF0F172A);
  static const Color backgroundBottom = Color(0xFF1E293B);
  static const Color gridLineColor = Color(0x1494A3B8);

  static const Color ballColor = Color(0xFF38BDF8);
  static const Color ballGlowColor = Color(0x6638BDF8);

  static const Color normalPlatformColor = Color(0xFFE2E8F0);
  static const Color normalPlatformAccent = Color(0xFF94A3B8);

  static const Color hazardPlatformColor = Color(0xFFF43F5E);
  static const Color hazardSpikeColor = Color(0xFFFB7185);

  static const Color heartItemColor = Color(0xFFEC4899);
  static const Color slowMoItemColor = Color(0xFFA855F7);
  static const Color armorItemColor = Color(0xFFF59E0B);
  static const Color doubleScoreItemColor = Color(0xFF10B981);
  static const Color bonusGemItemColor = Color(0xFF06B6D4);
  static const Color safetyNetItemColor = Color(0xFF3B82F6);
  static const Color purifyItemColor = Color(0xFF2DD4BF);
  static const Color magnetItemColor = Color(0xFFF97316);
  static const Color swiftItemColor = Color(0xFF84CC16);
}
