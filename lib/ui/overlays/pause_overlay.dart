import 'package:flutter/material.dart';

import '../../core/constants/game_constants.dart';
import '../../game/drop_ball_game.dart';
import '../widgets/game_button.dart';
import '../widgets/popup_modal.dart';

/// Unified Menu & Pause modal overlay.
/// Shows DROP BALL + PLAY on fresh launch, or PAUSED + RESUME/RESTART
/// when a gameplay session is paused or restored from a saved run.
class PauseOverlay extends StatelessWidget {
  const PauseOverlay({super.key, required this.game});

  final DropBallGame game;

  @override
  Widget build(BuildContext context) {
    return ValueListenableBuilder<GameState>(
      valueListenable: game.stateNotifier,
      builder: (context, state, _) {
        final isPausedRun = state == GameState.paused;
        return PopupModal(
          title: isPausedRun ? 'PAUSED' : 'DROP BALL',
          accentColor: GameConstants.ballColor,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              // Score & Best stat row
              Row(
                children: [
                  if (isPausedRun) ...[
                    Expanded(
                      child: ValueListenableBuilder<int>(
                        valueListenable: game.scoreNotifier,
                        builder: (context, score, _) {
                          return ModalStatBox(
                            label: 'SCORE',
                            value: '$score',
                            accentColor: GameConstants.ballColor,
                          );
                        },
                      ),
                    ),
                    const SizedBox(width: 12),
                  ],
                  Expanded(
                    child: ValueListenableBuilder<int>(
                      valueListenable: game.bestScoreNotifier,
                      builder: (context, bestScore, _) {
                        return ModalStatBox(
                          label: isPausedRun ? 'BEST' : 'BEST SCORE',
                          value: '$bestScore',
                          iconAsset: GameConstants.cupIconAsset,
                          accentColor: GameConstants.ballColor,
                        );
                      },
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 22),

              if (isPausedRun) ...[
                // Resume Button
                GameButton(
                  key: const Key('resume_button'),
                  text: 'RESUME',
                  type: GameButtonType.sky,
                  icon: Icons.play_arrow_rounded,
                  height: 56,
                  fontSize: 16,
                  iconSize: 26,
                  onPressed: game.resumeGame,
                ),
                const SizedBox(height: 12),

                // Restart Button
                GameButton(
                  key: const Key('pause_restart_button'),
                  text: 'RESTART',
                  type: GameButtonType.slate,
                  iconAsset: GameConstants.changeIconAsset,
                  height: 50,
                  fontSize: 14,
                  iconSize: 20,
                  onPressed: game.startGame,
                ),
              ] else ...[
                // Play Button
                GameButton(
                  key: const Key('play_button'),
                  text: 'PLAY',
                  type: GameButtonType.sky,
                  icon: Icons.play_arrow_rounded,
                  height: 56,
                  fontSize: 16,
                  iconSize: 26,
                  onPressed: game.startGame,
                ),
              ],
              const SizedBox(height: 12),

              // Sound Toggle Button
              ValueListenableBuilder<bool>(
                valueListenable: game.soundService.soundEnabledNotifier,
                builder: (context, soundEnabled, _) {
                  return GameButton(
                    key: const Key('pause_sound_button'),
                    text: soundEnabled ? 'SOUND: ON' : 'SOUND: OFF',
                    type: GameButtonType.slate,
                    iconAsset: soundEnabled
                        ? GameConstants.musicIconAsset
                        : GameConstants.noMusicIconAsset,
                    iconColor: soundEnabled
                        ? GameConstants.ballColor
                        : Colors.white54,
                    height: 50,
                    fontSize: 14,
                    iconSize: 20,
                    onPressed: game.soundService.toggleSound,
                  );
                },
              ),
            ],
          ),
        );
      },
    );
  }
}
