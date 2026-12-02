import 'package:flutter/material.dart';

import '../../core/constants/game_constants.dart';
import '../../game/drop_ball_game.dart';
import '../widgets/game_button.dart';
import '../widgets/popup_modal.dart';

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
                  const GlowText(
                    'DROP BALL',
                    size: 40,
                    color: GameConstants.ballColor,
                    letterSpacing: 4.0,
                  ),
                  const SizedBox(height: 8),
                  Text(
                    'ARCADE DESCENT',
                    style: TextStyle(
                      fontFamily: GameConstants.fontFamily,
                      color: Colors.white.withValues(alpha: 0.55),
                      fontSize: 12,
                      fontWeight: FontWeight.w600,
                      letterSpacing: 3.2,
                    ),
                  ),
                  const SizedBox(height: 38),

                  // Best Score Card
                  ValueListenableBuilder<int>(
                    valueListenable: game.bestScoreNotifier,
                    builder: (context, bestScore, _) {
                      return Container(
                        width: double.infinity,
                        constraints: const BoxConstraints(maxWidth: 360),
                        padding: const EdgeInsets.symmetric(
                          vertical: 18,
                          horizontal: 24,
                        ),
                        decoration: BoxDecoration(
                          color: Colors.white.withValues(alpha: 0.06),
                          borderRadius: BorderRadius.circular(22),
                          border: Border.all(
                            color: GameConstants.ballColor.withValues(
                              alpha: 0.25,
                            ),
                            width: 1.4,
                          ),
                        ),
                        child: Column(
                          children: [
                            Text(
                              'BEST SCORE',
                              style: TextStyle(
                                fontFamily: GameConstants.fontFamily,
                                color: Colors.white.withValues(alpha: 0.6),
                                fontSize: 11,
                                fontWeight: FontWeight.w600,
                                letterSpacing: 2.0,
                              ),
                            ),
                            const SizedBox(height: 6),
                            Row(
                              mainAxisSize: MainAxisSize.min,
                              mainAxisAlignment: MainAxisAlignment.center,
                              children: [
                                Image.asset(
                                  GameConstants.cupIconAsset,
                                  width: 28,
                                  height: 28,
                                  fit: BoxFit.contain,
                                ),
                                const SizedBox(width: 10),
                                Text(
                                  '$bestScore',
                                  style: const TextStyle(
                                    fontFamily: GameConstants.fontFamily,
                                    color: Colors.white,
                                    fontSize: 36,
                                    fontWeight: FontWeight.w700,
                                  ),
                                ),
                              ],
                            ),
                          ],
                        ),
                      );
                    },
                  ),
                  const SizedBox(height: 30),

                  // Play Button
                  ConstrainedBox(
                    constraints: const BoxConstraints(maxWidth: 360),
                    child: GameButton(
                      key: const Key('play_button'),
                      text: 'PLAY',
                      type: GameButtonType.sky,
                      icon: Icons.play_arrow_rounded,
                      height: 58,
                      fontSize: 18,
                      iconSize: 28,
                      onPressed: game.startGame,
                    ),
                  ),
                  const SizedBox(height: 14),

                  // Sound Toggle Button
                  ValueListenableBuilder<bool>(
                    valueListenable: game.soundService.soundEnabledNotifier,
                    builder: (context, soundEnabled, _) {
                      return ConstrainedBox(
                        constraints: const BoxConstraints(maxWidth: 360),
                        child: GameButton(
                          key: const Key('sound_button'),
                          text: soundEnabled ? 'SOUND: ON' : 'SOUND: OFF',
                          type: GameButtonType.slate,
                          iconAsset: soundEnabled
                              ? GameConstants.musicIconAsset
                              : GameConstants.noMusicIconAsset,
                          iconColor: soundEnabled
                              ? GameConstants.ballColor
                              : Colors.white54,
                          height: 52,
                          fontSize: 14,
                          iconSize: 20,
                          onPressed: game.soundService.toggleSound,
                        ),
                      );
                    },
                  ),

                  const Spacer(flex: 3),
                  Text(
                    'Hold LEFT or RIGHT at the bottom to steer',
                    textAlign: TextAlign.center,
                    style: TextStyle(
                      fontFamily: GameConstants.fontFamily,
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
