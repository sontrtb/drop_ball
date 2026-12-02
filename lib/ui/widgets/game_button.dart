import 'package:flutter/material.dart';
import 'package:flutter_svg/flutter_svg.dart';

import '../../core/constants/game_constants.dart';

/// Visual style presets for [GameButton], tailored to DROP BALL's dark-slate
/// and glowing sky-blue palette.
enum GameButtonType {
  /// Glowing Sky Blue (primary actions: Play, Resume, Retry).
  sky,

  /// Sleek Slate Steel (secondary actions: Sound, Restart, Home).
  slate,

  /// Vibrant Rose Red (hazard / danger accents).
  rose,

  /// Warm Armor Amber (highlight / special actions).
  amber;

  GameButtonColors get colors {
    switch (this) {
      case GameButtonType.sky:
        return const GameButtonColors(
          gradientTop: Color(0xFF38BDF8),
          gradientBottom: Color(0xFF0284C7),
          bottomShadowColor: Color(0xFF075985),
          highlightBorder: Color(0xFFBAE6FD),
          outerBorder: Color(0xFF082F49),
          glowColor: Color(0x5538BDF8),
        );
      case GameButtonType.slate:
        return const GameButtonColors(
          gradientTop: Color(0xFF334155),
          gradientBottom: Color(0xFF1E293B),
          bottomShadowColor: Color(0xFF0B1120),
          highlightBorder: Color(0xFF94A3B8),
          outerBorder: Color(0xFF020617),
          glowColor: Color(0x3338BDF8),
        );
      case GameButtonType.rose:
        return const GameButtonColors(
          gradientTop: Color(0xFFFB7185),
          gradientBottom: Color(0xFFE11D48),
          bottomShadowColor: Color(0xFF881337),
          highlightBorder: Color(0xFFFECDD3),
          outerBorder: Color(0xFF4C0519),
          glowColor: Color(0x55F43F5E),
        );
      case GameButtonType.amber:
        return const GameButtonColors(
          gradientTop: Color(0xFFFBBF24),
          gradientBottom: Color(0xFFD97706),
          bottomShadowColor: Color(0xFF92400E),
          highlightBorder: Color(0xFFFDE68A),
          outerBorder: Color(0xFF451A03),
          glowColor: Color(0x55F59E0B),
        );
    }
  }
}

/// Color set defining the gradient, 3D bevel, borders, and glow for a [GameButtonType].
class GameButtonColors {
  const GameButtonColors({
    required this.gradientTop,
    required this.gradientBottom,
    required this.bottomShadowColor,
    required this.highlightBorder,
    required this.outerBorder,
    required this.glowColor,
  });

  final Color gradientTop;
  final Color gradientBottom;
  final Color bottomShadowColor;
  final Color highlightBorder;
  final Color outerBorder;
  final Color glowColor;
}

/// Pure code-rendered 3D tactile arcade button styled for DROP BALL.
///
/// Features:
/// - 3D bottom bevel layer with soft outer glow and tactile press depression.
/// - Fredoka bold typography with subtle drop shadow.
/// - Supports [leading], [iconAsset] (SVG or raster), or [icon].
/// - Switchable palette via [type] (`sky`, `slate`, `rose`, `amber`).
class GameButton extends StatefulWidget {
  const GameButton({
    super.key,
    required this.text,
    this.type = GameButtonType.sky,
    this.icon,
    this.iconAsset,
    this.iconColor,
    this.leading,
    this.onPressed,
    this.width = double.infinity,
    this.height = 54,
    this.fontSize = 16,
    this.iconSize = 22,
    this.iconSpacing = 10,
    this.enabled = true,
    this.textStyle,
    this.padding,
  });

  final GameButtonType type;
  final String text;
  final IconData? icon;
  final String? iconAsset;
  final Color? iconColor;
  final Widget? leading;
  final VoidCallback? onPressed;
  final double? width;
  final double height;
  final double fontSize;
  final double iconSize;
  final double iconSpacing;
  final bool enabled;
  final TextStyle? textStyle;
  final EdgeInsetsGeometry? padding;

  @override
  State<GameButton> createState() => _GameButtonState();
}

class _GameButtonState extends State<GameButton> {
  bool _isPressed = false;

  bool get _isInteractive => widget.enabled && widget.onPressed != null;

  void _handleTapDown(TapDownDetails details) {
    if (!_isInteractive) return;
    setState(() => _isPressed = true);
  }

  void _handleTapUp(TapUpDetails details) {
    if (!_isInteractive) return;
    setState(() => _isPressed = false);
    widget.onPressed?.call();
  }

  void _handleTapCancel() {
    if (!_isInteractive) return;
    setState(() => _isPressed = false);
  }

  @override
  Widget build(BuildContext context) {
    const depth = 5.0;
    final currentOffset = _isPressed ? depth : 0.0;
    final borderRadius = BorderRadius.circular(widget.height / 2);
    final colors = widget.type.colors;
    final effectiveIconColor = widget.iconColor ?? Colors.white;

    final content = Row(
      mainAxisSize: MainAxisSize.min,
      mainAxisAlignment: MainAxisAlignment.center,
      children: [
        if (widget.leading != null) ...[
          widget.leading!,
          SizedBox(width: widget.iconSpacing),
        ] else if (widget.iconAsset != null) ...[
          widget.iconAsset!.endsWith('.svg')
              ? SvgPicture.asset(
                  widget.iconAsset!,
                  width: widget.iconSize,
                  height: widget.iconSize,
                  colorFilter: ColorFilter.mode(
                    effectiveIconColor,
                    BlendMode.srcIn,
                  ),
                )
              : Image.asset(
                  widget.iconAsset!,
                  width: widget.iconSize,
                  height: widget.iconSize,
                ),
          SizedBox(width: widget.iconSpacing),
        ] else if (widget.icon != null) ...[
          Icon(
            widget.icon,
            color: effectiveIconColor,
            size: widget.iconSize,
          ),
          SizedBox(width: widget.iconSpacing),
        ],
        Flexible(
          child: Text(
            widget.text,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            textAlign: TextAlign.center,
            style:
                (widget.textStyle ??
                        const TextStyle(
                          fontFamily: GameConstants.fontFamily,
                          fontWeight: FontWeight.w700,
                          letterSpacing: 1.4,
                        ))
                    .copyWith(
                      color: Colors.white,
                      fontSize: widget.fontSize,
                    ),
          ),
        ),
      ],
    );

    return Opacity(
      opacity: _isInteractive ? 1.0 : 0.5,
      child: GestureDetector(
        onTapDown: _handleTapDown,
        onTapUp: _handleTapUp,
        onTapCancel: _handleTapCancel,
        behavior: HitTestBehavior.opaque,
        child: SizedBox(
          width: widget.width,
          height: widget.height,
          child: Stack(
            children: [
              // 1. Bottom 3D bevel base layer
              Positioned(
                left: 0,
                right: 0,
                top: depth,
                bottom: 0,
                child: Container(
                  decoration: BoxDecoration(
                    color: colors.bottomShadowColor,
                    borderRadius: borderRadius,
                  ),
                ),
              ),

              // 2. Front face layer that depresses downward on press
              AnimatedPositioned(
                duration: const Duration(milliseconds: 60),
                curve: Curves.easeOut,
                left: 0,
                right: 0,
                top: currentOffset,
                bottom: depth - currentOffset,
                child: Container(
                  padding:
                      widget.padding ??
                      const EdgeInsets.symmetric(horizontal: 20, vertical: 8),
                  decoration: BoxDecoration(
                    borderRadius: borderRadius,
                    border: Border.all(
                      color: colors.highlightBorder.withValues(alpha: 0.45),
                      width: 1.5,
                    ),
                    gradient: LinearGradient(
                      begin: Alignment.topCenter,
                      end: Alignment.bottomCenter,
                      colors: [
                        colors.gradientTop,
                        colors.gradientBottom,
                      ],
                    ),
                  ),
                  child: Center(child: content),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
