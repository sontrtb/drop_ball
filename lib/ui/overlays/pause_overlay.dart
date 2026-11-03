import 'package:flutter/material.dart';

import '../../core/constants/game_constants.dart';
import '../../game/drop_ball_game.dart';

/// Pause menu overlay with Resume, Restart, Sound toggle, and Home buttons.
class PauseOverlay extends StatelessWidget {
  const PauseOverlay({super.key, required this.game});

  final DropBallGame game;

  @override
  Widget build(BuildContext context) {
    return SizedBox.expand(
      child: Container(
        width: double.infinity,
        height: double.infinity,
        color: GameConstants.backgroundTop.withValues(alpha: 0.84),
        child: SafeArea(
          child: SizedBox.expand(
            child: Center(
              child: SingleChildScrollView(
                padding: const EdgeInsets.symmetric(
                  horizontal: 24,
                  vertical: 24,
                ),
                child: ConstrainedBox(
                  constraints: const BoxConstraints(maxWidth: 420),
                  child: SizedBox(
                    width: double.infinity,
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Container(
                          padding: const EdgeInsets.all(16),
                          decoration: BoxDecoration(
                            shape: BoxShape.circle,
                            color: GameConstants.ballColor.withValues(
                              alpha: 0.14,
                            ),
                          ),
                          child: const Icon(
                            Icons.pause_rounded,
                            size: 36,
                            color: GameConstants.ballColor,
                          ),
                        ),
                        const SizedBox(height: 16),
                        const Text(
                          'PAUSED',
                          style: TextStyle(
                            color: Colors.white,
                            fontSize: 32,
                            fontWeight: FontWeight.w900,
                            letterSpacing: 3.0,
                          ),
                        ),
                        const SizedBox(height: 24),

                        // Current Score Card
                        Container(
                          width: double.infinity,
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
                                'CURRENT SCORE',
                                style: TextStyle(
                                  color: Colors.white.withValues(alpha: 0.55),
                                  fontSize: 11,
                                  fontWeight: FontWeight.w700,
                                  letterSpacing: 2.0,
                                ),
                              ),
                              const SizedBox(height: 4),
                              ValueListenableBuilder<int>(
                                valueListenable: game.scoreNotifier,
                                builder: (context, score, _) {
                                  return Text(
                                    '$score',
                                    style: const TextStyle(
                                      color: Colors.white,
                                      fontSize: 38,
                                      fontWeight: FontWeight.w900,
                                    ),
                                  );
                                },
                              ),
                            ],
                          ),
                        ),
                        const SizedBox(height: 28),

                        // Resume Button
                        SizedBox(
                          width: double.infinity,
                          height: 56,
                          child: ElevatedButton.icon(
                            key: const Key('resume_button'),
                            onPressed: game.resumeGame,
                            style: ElevatedButton.styleFrom(
                              backgroundColor: GameConstants.ballColor,
                              foregroundColor: GameConstants.backgroundTop,
                              elevation: 0,
                              shape: RoundedRectangleBorder(
                                borderRadius: BorderRadius.circular(18),
                              ),
                            ),
                            icon: const Icon(
                              Icons.play_arrow_rounded,
                              size: 26,
                            ),
                            label: const Text(
                              'RESUME',
                              style: TextStyle(
                                fontSize: 16,
                                fontWeight: FontWeight.w900,
                                letterSpacing: 1.8,
                              ),
                            ),
                          ),
                        ),
                        const SizedBox(height: 12),

                        // Restart Button
                        SizedBox(
                          width: double.infinity,
                          height: 50,
                          child: OutlinedButton.icon(
                            key: const Key('pause_restart_button'),
                            onPressed: game.startGame,
                            style: OutlinedButton.styleFrom(
                              foregroundColor: Colors.white,
                              side: BorderSide(
                                color: Colors.white.withValues(alpha: 0.2),
                              ),
                              shape: RoundedRectangleBorder(
                                borderRadius: BorderRadius.circular(16),
                              ),
                            ),
                            icon: const Icon(Icons.refresh_rounded, size: 20),
                            label: const Text(
                              'RESTART',
                              style: TextStyle(
                                fontSize: 14,
                                fontWeight: FontWeight.w700,
                                letterSpacing: 1.6,
                              ),
                            ),
                          ),
                        ),
                        const SizedBox(height: 12),

                        // Sound Toggle Button
                        ValueListenableBuilder<bool>(
                          valueListenable:
                              game.soundService.soundEnabledNotifier,
                          builder: (context, soundEnabled, _) {
                            return SizedBox(
                              width: double.infinity,
                              height: 50,
                              child: OutlinedButton.icon(
                                key: const Key('pause_sound_button'),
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
                            );
                          },
                        ),
                        const SizedBox(height: 12),

                        // Home Button
                        SizedBox(
                          width: double.infinity,
                          height: 50,
                          child: OutlinedButton.icon(
                            key: const Key('pause_home_button'),
                            onPressed: game.returnToHome,
                            style: OutlinedButton.styleFrom(
                              foregroundColor: Colors.white70,
                              side: BorderSide(
                                color: Colors.white.withValues(alpha: 0.14),
                              ),
                              shape: RoundedRectangleBorder(
                                borderRadius: BorderRadius.circular(16),
                              ),
                            ),
                            icon: const Icon(Icons.home_rounded, size: 20),
                            label: const Text(
                              'HOME',
                              style: TextStyle(
                                fontSize: 14,
                                fontWeight: FontWeight.w700,
                                letterSpacing: 1.6,
                              ),
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
