import 'package:flutter/material.dart';

import '../../core/constants/game_constants.dart';
import '../../game/drop_ball_game.dart';
import '../widgets/control_zone_button.dart';
import '../widgets/effect_progress_badge.dart';

/// In-game HUD overlay displaying Score, Lives (up to 5), active item effects,
/// and the 2 fixed Left/Right touch control zones at the bottom.
class HudOverlay extends StatefulWidget {
  const HudOverlay({super.key, required this.game});

  final DropBallGame game;

  @override
  State<HudOverlay> createState() => _HudOverlayState();
}

class _HudOverlayState extends State<HudOverlay> {
  bool _leftActive = false;
  bool _rightActive = false;

  void _setLeft(bool active) {
    if (_leftActive == active) return;
    _leftActive = active;
    widget.game.setLeftPressed(active);
    if (mounted) {
      setState(() {});
    }
  }

  void _setRight(bool active) {
    if (_rightActive == active) return;
    _rightActive = active;
    widget.game.setRightPressed(active);
    if (mounted) {
      setState(() {});
    }
  }

  @override
  void dispose() {
    widget.game.setLeftPressed(false);
    widget.game.setRightPressed(false);
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return SizedBox.expand(
      child: SafeArea(
        bottom: false,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            // Top HUD Bar (Score & Lives)
            Container(
              width: double.infinity,
              constraints: const BoxConstraints(minHeight: 48),
              padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 4),
              decoration: BoxDecoration(
                color: GameConstants.backgroundTop.withValues(alpha: 0.85),
              ),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  // Lives display (max 5)
                  ValueListenableBuilder<int>(
                    valueListenable: widget.game.livesNotifier,
                    builder: (context, lives, _) {
                      return Row(
                        mainAxisSize: MainAxisSize.min,
                        children: List.generate(GameConstants.maxLives, (
                          index,
                        ) {
                          final isFilled = index < lives;
                          return Padding(
                            padding: const EdgeInsets.only(right: 4),
                            child: Icon(
                              isFilled
                                  ? Icons.favorite_rounded
                                  : Icons.favorite_border_rounded,
                              size: 20,
                              color: isFilled
                                  ? GameConstants.heartItemColor
                                  : Colors.white.withValues(alpha: 0.22),
                            ),
                          );
                        }),
                      );
                    },
                  ),

                  // Active item effect badges stacked vertically (Slow Motion & Armor)
                  Column(
                    mainAxisSize: MainAxisSize.min,
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      ValueListenableBuilder<double>(
                        valueListenable: widget.game.slowMoProgressNotifier,
                        builder: (context, progress, _) {
                          if (progress <= 0) return const SizedBox.shrink();
                          return Padding(
                            padding: const EdgeInsets.symmetric(vertical: 1.5),
                            child: EffectProgressBadge(
                              icon: Icons.timelapse_rounded,
                              color: GameConstants.slowMoItemColor,
                              progress: progress,
                            ),
                          );
                        },
                      ),
                      ValueListenableBuilder<double>(
                        valueListenable: widget.game.armorProgressNotifier,
                        builder: (context, progress, _) {
                          if (progress <= 0) return const SizedBox.shrink();
                          return Padding(
                            padding: const EdgeInsets.symmetric(vertical: 1.5),
                            child: EffectProgressBadge(
                              icon: Icons.shield_rounded,
                              color: GameConstants.armorItemColor,
                              progress: progress,
                            ),
                          );
                        },
                      ),
                    ],
                  ),

                  // Current Score + Pause Button
                  Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      ValueListenableBuilder<int>(
                        valueListenable: widget.game.scoreNotifier,
                        builder: (context, score, _) {
                          return Row(
                            mainAxisSize: MainAxisSize.min,
                            crossAxisAlignment: CrossAxisAlignment.baseline,
                            textBaseline: TextBaseline.alphabetic,
                            children: [
                              Text(
                                'FLOORS ',
                                style: TextStyle(
                                  color: Colors.white.withValues(alpha: 0.5),
                                  fontSize: 10,
                                  fontWeight: FontWeight.w700,
                                  letterSpacing: 1.2,
                                ),
                              ),
                              Text(
                                '$score',
                                key: const Key('hud_score_text'),
                                style: const TextStyle(
                                  color: Colors.white,
                                  fontSize: 22,
                                  fontWeight: FontWeight.w900,
                                  fontFeatures: [FontFeature.tabularFigures()],
                                ),
                              ),
                            ],
                          );
                        },
                      ),
                      const SizedBox(width: 12),
                      Material(
                        color: Colors.white.withValues(alpha: 0.08),
                        borderRadius: BorderRadius.circular(10),
                        child: InkWell(
                          key: const Key('pause_button'),
                          borderRadius: BorderRadius.circular(10),
                          onTap: widget.game.pauseGame,
                          child: const Padding(
                            padding: EdgeInsets.all(6),
                            child: Icon(
                              Icons.pause_rounded,
                              size: 20,
                              color: Colors.white,
                            ),
                          ),
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ),

            const Spacer(),

            // 2 Fixed Control Zones at the bottom of the screen: Left and Right
            SafeArea(
              top: false,
              child: Padding(
                padding: const EdgeInsets.fromLTRB(16, 0, 16, 16),
                child: SizedBox(
                  height: GameConstants.controlZoneHeight,
                  child: Row(
                    children: [
                      Expanded(
                        child: ControlZoneButton(
                          key: const Key('left_control_zone'),
                          label: 'LEFT',
                          icon: Icons.chevron_left_rounded,
                          isActive: _leftActive,
                          onPressChanged: _setLeft,
                        ),
                      ),
                      const SizedBox(width: 14),
                      Expanded(
                        child: ControlZoneButton(
                          key: const Key('right_control_zone'),
                          label: 'RIGHT',
                          icon: Icons.chevron_right_rounded,
                          isActive: _rightActive,
                          onPressChanged: _setRight,
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
