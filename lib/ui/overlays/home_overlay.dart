import 'package:flutter/material.dart';

import '../../core/constants/game_constants.dart';
import '../../game/drop_ball_game.dart';

/// Home screen overlay with Play, Best Score, and Sound toggle.
class HomeOverlay extends StatelessWidget {
  const HomeOverlay({super.key, required this.game});

  final DropBallGame game;

  @override
  Widget build(BuildContext context) {
    return SizedBox.expand(
      child: Container(
        width: double.infinity,
        height: double.infinity,
        decoration: BoxDecoration(
          color: GameConstants.backgroundTop.withValues(alpha: 0.78),
        ),
        child: SafeArea(
          child: SizedBox.expand(
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 24),
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                crossAxisAlignment: CrossAxisAlignment.center,
                children: [
              const Spacer(flex: 2),
              // Glowing ball emblem
              Container(
                width: 68,
                height: 68,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  color: GameConstants.ballColor.withValues(alpha: 0.15),
                  border: Border.all(
                    color: GameConstants.ballColor.withValues(alpha: 0.6),
                    width: 2,
                  ),
                  boxShadow: const [
                    BoxShadow(
                      color: GameConstants.ballGlowColor,
                      blurRadius: 24,
                      spreadRadius: 2,
                    ),
                  ],
                ),
                child: Center(
                  child: Container(
                    width: 30,
                    height: 30,
                    decoration: const BoxDecoration(
                      shape: BoxShape.circle,
                      color: GameConstants.ballColor,
                    ),
                  ),
                ),
              ),
              const SizedBox(height: 22),
              const Text(
                'DROP BALL',
                style: TextStyle(
                  color: Colors.white,
                  fontSize: 38,
                  fontWeight: FontWeight.w900,
                  letterSpacing: 4.0,
                ),
              ),
              const SizedBox(height: 8),
              Text(
                'ARCADE DESCENT',
                style: TextStyle(
                  color: Colors.white.withValues(alpha: 0.55),
                  fontSize: 12,
                  fontWeight: FontWeight.w600,
                  letterSpacing: 3.2,
                ),
              ),
              const SizedBox(height: 40),

              // Best Score Card
              ValueListenableBuilder<int>(
                valueListenable: game.bestScoreNotifier,
                builder: (context, bestScore, _) {
                  return Container(
                    width: double.infinity,
                    constraints: const BoxConstraints(maxWidth: 420),
                    padding: const EdgeInsets.symmetric(
                      vertical: 18,
                      horizontal: 24,
                    ),
                    decoration: BoxDecoration(
                      color: Colors.white.withValues(alpha: 0.06),
                      borderRadius: BorderRadius.circular(20),
                      border: Border.all(
                        color: Colors.white.withValues(alpha: 0.12),
                      ),
                    ),
                    child: Column(
                      children: [
                        Text(
                          'BEST SCORE',
                          style: TextStyle(
                            color: Colors.white.withValues(alpha: 0.6),
                            fontSize: 11,
                            fontWeight: FontWeight.w700,
                            letterSpacing: 2.0,
                          ),
                        ),
                        const SizedBox(height: 6),
                        Text(
                          '$bestScore',
                          style: const TextStyle(
                            color: Colors.white,
                            fontSize: 36,
                            fontWeight: FontWeight.w800,
                          ),
                        ),
                      ],
                    ),
                  );
                },
              ),
              const SizedBox(height: 32),

              // Play Button
              ConstrainedBox(
                constraints: const BoxConstraints(
                  maxWidth: 420,
                  minHeight: 58,
                ),
                child: SizedBox(
                  width: double.infinity,
                  child: ElevatedButton.icon(
                    key: const Key('play_button'),
                    onPressed: game.startGame,
                    style: ElevatedButton.styleFrom(
                      backgroundColor: GameConstants.ballColor,
                      foregroundColor: GameConstants.backgroundTop,
                      elevation: 0,
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(18),
                      ),
                    ),
                    icon: const Icon(Icons.play_arrow_rounded, size: 28),
                    label: const Text(
                      'PLAY',
                      style: TextStyle(
                        fontSize: 18,
                        fontWeight: FontWeight.w900,
                        letterSpacing: 2.0,
                      ),
                    ),
                  ),
                ),
              ),
              const SizedBox(height: 16),

              // Sound Toggle Button
              ValueListenableBuilder<bool>(
                valueListenable: game.soundService.soundEnabledNotifier,
                builder: (context, soundEnabled, _) {
                  return ConstrainedBox(
                    constraints: const BoxConstraints(
                      maxWidth: 420,
                      minHeight: 50,
                    ),
                    child: SizedBox(
                      width: double.infinity,
                      child: OutlinedButton.icon(
                        key: const Key('sound_button'),
                        onPressed: game.soundService.toggleSound,
                        style: OutlinedButton.styleFrom(
                          foregroundColor: Colors.white,
                          side: BorderSide(
                            color: Colors.white.withValues(alpha: 0.2),
                          ),
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(16),
                          ),
                        ),
                        icon: Icon(
                          soundEnabled
                              ? Icons.volume_up_rounded
                              : Icons.volume_off_rounded,
                          size: 20,
                          color: soundEnabled
                              ? GameConstants.ballColor
                              : Colors.white54,
                        ),
                        label: Text(
                          soundEnabled ? 'SOUND: ON' : 'SOUND: OFF',
                          style: const TextStyle(
                            fontSize: 14,
                            fontWeight: FontWeight.w700,
                            letterSpacing: 1.4,
                          ),
                        ),
                      ),
                    ),
                  );
                },
              ),

              const Spacer(flex: 3),
              Text(
                'Hold LEFT or RIGHT at the bottom to steer',
                textAlign: TextAlign.center,
                style: TextStyle(
                  color: Colors.white.withValues(alpha: 0.45),
                  fontSize: 12,
                  fontWeight: FontWeight.w500,
                ),
              ),
              ],
            ),
          ),
        ),
        ),
      ),
    );
  }
}
