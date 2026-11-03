import 'package:flutter/material.dart';

import '../../core/constants/game_constants.dart';

/// Touch control button used for the Left and Right steering zones at the bottom of the HUD.
class ControlZoneButton extends StatelessWidget {
  const ControlZoneButton({
    super.key,
    required this.label,
    required this.icon,
    required this.isActive,
    required this.onPressChanged,
  });

  final String label;
  final IconData icon;
  final bool isActive;
  final ValueChanged<bool> onPressChanged;

  @override
  Widget build(BuildContext context) {
    return Listener(
      behavior: HitTestBehavior.opaque,
      onPointerDown: (_) => onPressChanged(true),
      onPointerUp: (_) => onPressChanged(false),
      onPointerCancel: (_) => onPressChanged(false),
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 90),
        decoration: BoxDecoration(
          color: isActive
              ? GameConstants.ballColor.withValues(alpha: 0.24)
              : Colors.white.withValues(alpha: 0.06),
          borderRadius: BorderRadius.circular(24),
          border: Border.all(
            color: isActive
                ? GameConstants.ballColor.withValues(alpha: 0.75)
                : Colors.white.withValues(alpha: 0.14),
            width: isActive ? 2.0 : 1.2,
          ),
        ),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(
              icon,
              size: 44,
              color: isActive
                  ? GameConstants.ballColor
                  : Colors.white.withValues(alpha: 0.65),
            ),
            const SizedBox(height: 4),
            Text(
              label,
              style: TextStyle(
                color: isActive
                    ? Colors.white
                    : Colors.white.withValues(alpha: 0.45),
                fontSize: 12,
                fontWeight: FontWeight.w800,
                letterSpacing: 2.0,
              ),
            ),
          ],
        ),
      ),
    );
  }
}
