import 'package:flutter/material.dart';
import 'package:flutter_svg/flutter_svg.dart';

import '../../core/constants/game_constants.dart';

/// Glowing arcade heading text matching DROP BALL's minimalist sky-slate style.
class GlowText extends StatelessWidget {
  const GlowText(
    this.text, {
    super.key,
    this.size = 34,
    this.color = GameConstants.ballColor,
    this.letterSpacing,
  });

  final String text;
  final double size;
  final Color color;
  final double? letterSpacing;

  @override
  Widget build(BuildContext context) {
    return Text(
      text,
      textAlign: TextAlign.center,
      style: TextStyle(
        fontFamily: GameConstants.fontFamily,
        color: Colors.white,
        fontSize: size,
        fontWeight: FontWeight.w700,
        letterSpacing: letterSpacing ?? size * 0.08,
      ),
    );
  }
}

/// Compact stat tile used inside [PopupModal] (e.g. Score / Best).
class ModalStatBox extends StatelessWidget {
  const ModalStatBox({
    super.key,
    required this.label,
    required this.value,
    this.accentColor = GameConstants.ballColor,
    this.iconAsset,
    this.iconSize = 20,
    this.valueKey,
  });

  final String label;
  final String value;
  final Color accentColor;
  final String? iconAsset;
  final double iconSize;
  final Key? valueKey;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 10),
      decoration: BoxDecoration(
        color: const Color(0xFF162238),
        borderRadius: BorderRadius.circular(16),
        border: Border.all(
          color: accentColor.withValues(alpha: 0.35),
          width: 1.4,
        ),
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Text(
            label,
            style: TextStyle(
              fontFamily: GameConstants.fontFamily,
              color: Colors.white.withValues(alpha: 0.55),
              fontSize: 11,
              fontWeight: FontWeight.w600,
              letterSpacing: 1.8,
            ),
          ),
          const SizedBox(height: 4),
          Row(
            mainAxisSize: MainAxisSize.min,
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              if (iconAsset != null) ...[
                Image.asset(
                  iconAsset!,
                  width: iconSize,
                  height: iconSize,
                  fit: BoxFit.contain,
                ),
                const SizedBox(width: 6),
              ],
              Text(
                value,
                key: valueKey,
                style: const TextStyle(
                  fontFamily: GameConstants.fontFamily,
                  color: Colors.white,
                  fontSize: 22,
                  fontWeight: FontWeight.w700,
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

/// Reusable centered modal dialog inspired by Snake Trix's overlay modals,
/// reimagined for DROP BALL's sleek dark-slate & glowing sky-blue aesthetic.
class PopupModal extends StatelessWidget {
  const PopupModal({
    super.key,
    this.title,
    this.titleColor,
    this.icon,
    this.iconAsset,
    this.header,
    this.accentColor = GameConstants.ballColor,
    this.glowColor,
    required this.child,
    this.onDismiss,
    this.overlayKey,
    this.cardPadding = const EdgeInsets.fromLTRB(22, 26, 22, 24),
    this.maxWidth = 360,
  });

  final String? title;
  final Color? titleColor;
  final IconData? icon;
  final String? iconAsset;
  final Widget? header;
  final Color accentColor;
  final Color? glowColor;
  final Widget child;
  final VoidCallback? onDismiss;
  final Key? overlayKey;
  final EdgeInsetsGeometry cardPadding;
  final double maxWidth;

  @override
  Widget build(BuildContext context) {
    final effectiveTitleColor = titleColor ?? accentColor;

    return GestureDetector(
      behavior: HitTestBehavior.opaque,
      onTap: onDismiss,
      child: Material(
        color: GameConstants.backgroundTop.withValues(alpha: 0.82),
        child: SafeArea(
          child: Center(
            child: SingleChildScrollView(
              padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 24),
              child: GestureDetector(
                onTap: () {}, // Prevent backdrop tap when tapping inside card
                child: Container(
                  key: overlayKey,
                  constraints: BoxConstraints(maxWidth: maxWidth),
                  width: double.infinity,
                  decoration: BoxDecoration(
                    borderRadius: BorderRadius.circular(28),
                    gradient: const LinearGradient(
                      begin: Alignment.topCenter,
                      end: Alignment.bottomCenter,
                      colors: [
                        Color(0xFF17253D),
                        Color(0xFF0B1220),
                      ],
                    ),
                    border: Border.all(
                      color: accentColor.withValues(alpha: 0.65),
                      width: 2.0,
                    ),
                  ),
                  child: ClipRRect(
                    borderRadius: BorderRadius.circular(26),
                    child: Stack(
                      children: [
                        // Subtle inner hairline frame
                        Positioned.fill(
                          child: Padding(
                            padding: const EdgeInsets.all(5),
                            child: DecoratedBox(
                              decoration: BoxDecoration(
                                borderRadius: BorderRadius.circular(22),
                                border: Border.all(
                                  color: accentColor.withValues(alpha: 0.16),
                                  width: 1.0,
                                ),
                              ),
                            ),
                          ),
                        ),

                        // Top platform-bar accent pill
                        Positioned(
                          top: 0,
                          left: 0,
                          right: 0,
                          child: Center(
                            child: Container(
                              width: 84,
                              height: 4,
                              decoration: BoxDecoration(
                                color: accentColor,
                                borderRadius: const BorderRadius.vertical(
                                  bottom: Radius.circular(6),
                                ),
                              ),
                            ),
                          ),
                        ),

                        // Card content
                        Padding(
                          padding: cardPadding,
                          child: Column(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              if (icon != null || iconAsset != null) ...[
                                _ModalHeaderBadge(
                                  icon: icon,
                                  iconAsset: iconAsset,
                                  color: accentColor,
                                ),
                                const SizedBox(height: 14),
                              ],
                              if (title != null) ...[
                                GlowText(
                                  title!,
                                  size: 30,
                                  color: effectiveTitleColor,
                                  letterSpacing: 3.0,
                                ),
                                const SizedBox(height: 16),
                              ],
                              if (header != null) ...[
                                header!,
                                const SizedBox(height: 16),
                              ],
                              child,
                            ],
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

/// Circular glowing emblem badge at the top of [PopupModal].
class _ModalHeaderBadge extends StatelessWidget {
  const _ModalHeaderBadge({
    this.icon,
    this.iconAsset,
    required this.color,
  });

  final IconData? icon;
  final String? iconAsset;
  final Color color;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: 58,
      height: 58,
      decoration: BoxDecoration(
        shape: BoxShape.circle,
        color: color.withValues(alpha: 0.14),
        border: Border.all(
          color: color.withValues(alpha: 0.75),
          width: 2.0,
        ),
      ),
      child: Center(
        child: iconAsset != null
            ? SvgPicture.asset(
                iconAsset!,
                width: 28,
                height: 28,
                colorFilter: ColorFilter.mode(color, BlendMode.srcIn),
              )
            : Icon(
                icon,
                color: color,
                size: 30,
              ),
      ),
    );
  }
}

/// Convenience alias for [PopupModal].
typedef PauseModal = PopupModal;
