import 'dart:convert';

/// Serializable snapshot of a single platform on screen.
class SavedPlatform {
  const SavedPlatform({
    required this.x,
    required this.y,
    required this.width,
    required this.height,
    required this.isHazard,
    required this.isScored,
  });

  final double x;
  final double y;
  final double width;
  final double height;
  final bool isHazard;
  final bool isScored;

  Map<String, dynamic> toJson() => {
    'x': x,
    'y': y,
    'w': width,
    'h': height,
    'hz': isHazard,
    'sc': isScored,
  };

  factory SavedPlatform.fromJson(Map<String, dynamic> json) {
    return SavedPlatform(
      x: (json['x'] as num).toDouble(),
      y: (json['y'] as num).toDouble(),
      width: (json['w'] as num).toDouble(),
      height: (json['h'] as num).toDouble(),
      isHazard: json['hz'] as bool? ?? false,
      isScored: json['sc'] as bool? ?? false,
    );
  }
}

/// Serializable snapshot of a collectible item on screen.
class SavedItem {
  const SavedItem({
    required this.effectId,
    required this.x,
    required this.y,
  });

  final String effectId;
  final double x;
  final double y;

  Map<String, dynamic> toJson() => {
    'id': effectId,
    'x': x,
    'y': y,
  };

  factory SavedItem.fromJson(Map<String, dynamic> json) {
    return SavedItem(
      effectId: json['id'] as String,
      x: (json['x'] as num).toDouble(),
      y: (json['y'] as num).toDouble(),
    );
  }
}

/// Complete serializable snapshot of an in-progress DROP BALL session.
class SavedGameState {
  const SavedGameState({
    this.version = currentVersion,
    required this.score,
    required this.lives,
    required this.baseScrollSpeed,
    required this.distanceSinceLastSpawn,
    required this.consecutiveHazards,
    required this.slowMoTimer,
    required this.armorTimer,
    required this.doubleScoreTimer,
    required this.magnetTimer,
    required this.swiftTimer,
    required this.hasSafetyNet,
    required this.ballX,
    required this.ballY,
    required this.ballVelocityY,
    required this.ballInvulnerableTimer,
    required this.screenWidth,
    required this.screenHeight,
    required this.platforms,
    required this.items,
  });

  static const int currentVersion = 1;

  final int version;
  final int score;
  final int lives;
  final double baseScrollSpeed;
  final double distanceSinceLastSpawn;
  final int consecutiveHazards;

  final double slowMoTimer;
  final double armorTimer;
  final double doubleScoreTimer;
  final double magnetTimer;
  final double swiftTimer;
  final bool hasSafetyNet;

  final double ballX;
  final double ballY;
  final double ballVelocityY;
  final double ballInvulnerableTimer;

  final double screenWidth;
  final double screenHeight;

  final List<SavedPlatform> platforms;
  final List<SavedItem> items;

  Map<String, dynamic> toJson() => {
    'v': version,
    'score': score,
    'lives': lives,
    'speed': baseScrollSpeed,
    'dist': distanceSinceLastSpawn,
    'hazards': consecutiveHazards,
    'slowMo': slowMoTimer,
    'armor': armorTimer,
    'doubleScore': doubleScoreTimer,
    'magnet': magnetTimer,
    'swift': swiftTimer,
    'safetyNet': hasSafetyNet,
    'ballX': ballX,
    'ballY': ballY,
    'ballVy': ballVelocityY,
    'ballInv': ballInvulnerableTimer,
    'screenW': screenWidth,
    'screenH': screenHeight,
    'platforms': platforms.map((p) => p.toJson()).toList(),
    'items': items.map((i) => i.toJson()).toList(),
  };

  String toJsonString() => jsonEncode(toJson());

  static SavedGameState? tryParse(String? raw) {
    if (raw == null || raw.isEmpty) return null;
    try {
      final decoded = jsonDecode(raw);
      if (decoded is! Map<String, dynamic>) return null;
      final version = decoded['v'] as int?;
      if (version != currentVersion) return null;

      final lives = (decoded['lives'] as num).toInt();
      if (lives <= 0) return null;

      final platformsRaw = decoded['platforms'] as List<dynamic>? ?? const [];
      final itemsRaw = decoded['items'] as List<dynamic>? ?? const [];

      return SavedGameState(
        version: version!,
        score: (decoded['score'] as num).toInt(),
        lives: lives,
        baseScrollSpeed: (decoded['speed'] as num).toDouble(),
        distanceSinceLastSpawn: (decoded['dist'] as num).toDouble(),
        consecutiveHazards: (decoded['hazards'] as num?)?.toInt() ?? 0,
        slowMoTimer: (decoded['slowMo'] as num?)?.toDouble() ?? 0.0,
        armorTimer: (decoded['armor'] as num?)?.toDouble() ?? 0.0,
        doubleScoreTimer: (decoded['doubleScore'] as num?)?.toDouble() ?? 0.0,
        magnetTimer: (decoded['magnet'] as num?)?.toDouble() ?? 0.0,
        swiftTimer: (decoded['swift'] as num?)?.toDouble() ?? 0.0,
        hasSafetyNet: decoded['safetyNet'] as bool? ?? false,
        ballX: (decoded['ballX'] as num).toDouble(),
        ballY: (decoded['ballY'] as num).toDouble(),
        ballVelocityY: (decoded['ballVy'] as num?)?.toDouble() ?? 0.0,
        ballInvulnerableTimer: (decoded['ballInv'] as num?)?.toDouble() ?? 0.0,
        screenWidth: (decoded['screenW'] as num).toDouble(),
        screenHeight: (decoded['screenH'] as num).toDouble(),
        platforms: platformsRaw
            .whereType<Map<String, dynamic>>()
            .map(SavedPlatform.fromJson)
            .toList(),
        items: itemsRaw
            .whereType<Map<String, dynamic>>()
            .map(SavedItem.fromJson)
            .toList(),
      );
    } catch (_) {
      return null;
    }
  }
}
