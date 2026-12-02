import 'package:flutter/material.dart';

import '../../core/constants/game_constants.dart';
import '../../game/drop_ball_game.dart';
import '../widgets/game_button.dart';
import '../widgets/popup_modal.dart';

/// Game Over modal displaying Final Score, Best Score, and Retry button.
class GameOverOverlay extends StatelessWidget {
  const GameOverOverlay({super.key, required this.game});

  final DropBallGame game;

  @override
  Widget build(BuildContext context) {
    return PopupModal(
      title: 'GAME OVER',
      accentColor: GameConstants.hazardPlatformColor,
      icon: Icons.bolt_rounded,
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          ValueListenableBuilder<int>(
            valueListenable: game.scoreNotifier,
            builder: (context, score, _) {
              return Text(
                '$score',
                key: const Key('game_over_score_text'),
                style: const TextStyle(
                  fontFamily: GameConstants.fontFamily,
                  color: Colors.white,
                  fontSize: 52,
                  fontWeight: FontWeight.w700,
                  height: 1.05,
                ),
              );
            },
          ),
          const SizedBox(height: 6),
          ValueListenableBuilder<bool>(
            valueListenable: game.isNewBestNotifier,
            builder: (context, isNewBest, _) {
              return ValueListenableBuilder<int>(
                valueListenable: game.bestScoreNotifier,
                builder: (context, bestScore, _) {
                  if (isNewBest) {
                    return Column(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        const GlowText(
                          'NEW BEST!',
                          size: 16,
                          color: GameConstants.armorItemColor,
                          letterSpacing: 2.2,
                        ),
                        const SizedBox(height: 6),
                        Row(
                          mainAxisSize: MainAxisSize.min,
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: [
                            Image.asset(
                              GameConstants.cupIconAsset,
                              width: 18,
                              height: 18,
                              fit: BoxFit.contain,
                            ),
                            const SizedBox(width: 6),
                            Text(
                              'BEST  $bestScore',
                              key: const Key('game_over_best_text'),
                              style: TextStyle(
                                fontFamily: GameConstants.fontFamily,
                                color: Colors.white.withValues(alpha: 0.65),
                                fontSize: 13,
                                fontWeight: FontWeight.w600,
                                letterSpacing: 1.8,
                              ),
                            ),
                          ],
                        ),
                      ],
                    );
                  }
                  return Row(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      Image.asset(
                        GameConstants.cupIconAsset,
                        width: 20,
                        height: 20,
                        fit: BoxFit.contain,
                      ),
                      const SizedBox(width: 6),
                      Text(
                        'BEST  ',
                        style: TextStyle(
                          fontFamily: GameConstants.fontFamily,
                          color: Colors.white.withValues(alpha: 0.55),
                          fontSize: 13,
                          fontWeight: FontWeight.w600,
                          letterSpacing: 1.8,
                        ),
                      ),
                      Text(
                        '$bestScore',
                        key: const Key('game_over_best_text'),
                        style: const TextStyle(
                          fontFamily: GameConstants.fontFamily,
                          color: GameConstants.ballColor,
                          fontSize: 16,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                    ],
                  );
                },
              );
            },
          ),
          const SizedBox(height: 24),

          // Retry Button
          GameButton(
            key: const Key('retry_button'),
            text: 'RETRY',
            type: GameButtonType.sky,
            iconAsset: GameConstants.changeIconAsset,
            height: 56,
            fontSize: 16,
            iconSize: 22,
            onPressed: game.startGame,
          ),
        ],
      ),
    );
  }
}
