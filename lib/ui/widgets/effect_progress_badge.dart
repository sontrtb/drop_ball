import 'package:flutter/material.dart';

/// Compact HUD progress badge for active item effects (Slow-Mo, Armor, etc.).
class EffectProgressBadge extends StatelessWidget {
  const EffectProgressBadge({
    super.key,
    required this.imageAsset,
    required this.color,
    required this.progress,
    this.isOneShot = false,
  });

  final String imageAsset;
  final Color color;
  final double progress;
  final bool isOneShot;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.2),
        borderRadius: BorderRadius.circular(10),
        border: Border.all(color: color.withValues(alpha: 0.7)),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Image.asset(
            imageAsset,
            width: 14,
            height: 14,
            fit: BoxFit.contain,
            filterQuality: FilterQuality.medium,
          ),
          const SizedBox(width: 4),
          if (isOneShot)
            Text(
              '1X',
              style: TextStyle(
                color: color,
                fontSize: 9,
                fontWeight: FontWeight.w800,
                height: 1.0,
              ),
            )
          else
            SizedBox(
              width: 26,
              height: 4.5,
              child: ClipRRect(
                borderRadius: BorderRadius.circular(4),
                child: LinearProgressIndicator(
                  value: progress.clamp(0.0, 1.0),
                  backgroundColor: Colors.white12,
                  valueColor: AlwaysStoppedAnimation<Color>(color),
                ),
              ),
            ),
        ],
      ),
    );
  }
}
