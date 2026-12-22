import 'package:flutter/material.dart';

import '../../app/theme/app_palette.dart';
import '../../app/theme/app_typography.dart';
import 'expanded_tap_area.dart';
import 'fortiq_motion.dart';

/// Gold call-to-action with subtle specular depth and tactile press feedback.
class PrimaryButton extends StatelessWidget {
  const PrimaryButton({
    super.key,
    required this.label,
    this.onTap,
    this.height = 54,
    this.expanded = true,
    this.icon,
  });

  final String label;
  final VoidCallback? onTap;
  final double height;
  final bool expanded;
  final Widget? icon;

  TextStyle _style(BuildContext context) {
    if (height >= 54) return context.typography.buttonLarge;
    if (height >= 52) {
      return context.typography.buttonReset.copyWith(
          fontWeight: FontWeight.w700, color: context.palette.onGold);
    }
    return context.typography.buttonMedium;
  }

  @override
  Widget build(BuildContext context) {
    final palette = context.palette;
    final enabled = onTap != null;
    final highlight = Color.alphaBlend(
      const Color(0x18FFFFFF),
      palette.gold,
    );
    final button = FortiqPressable(
      enabled: enabled,
      haptic: true,
      pressedScale: 0.975,
      onTap: onTap,
      child: Semantics(
        button: true,
        enabled: enabled,
        child: AnimatedOpacity(
          duration: FortiqMotion.of(context, FortiqMotion.micro),
          opacity: enabled ? 1.0 : 0.55,
          child: Container(
            height: height,
            decoration: BoxDecoration(
              gradient: LinearGradient(
                begin: Alignment.topCenter,
                end: Alignment.bottomCenter,
                colors: [highlight, palette.gold],
              ),
              borderRadius: BorderRadius.circular(12),
              boxShadow: enabled && palette.isDark
                  ? [
                      BoxShadow(
                        color: palette.gold.withValues(alpha: 0.16),
                        blurRadius: 14,
                        offset: const Offset(0, 4),
                      ),
                    ]
                  : null,
            ),
            child: Material(
              color: Colors.transparent,
              borderRadius: BorderRadius.circular(12),
              child: InkWell(
                onTap: onTap,
                borderRadius: BorderRadius.circular(12),
                splashColor: palette.onGold.withValues(alpha: 0.12),
                highlightColor: palette.onGold.withValues(alpha: 0.06),
                child: Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 16),
                  child: Row(
                    mainAxisSize:
                        expanded ? MainAxisSize.max : MainAxisSize.min,
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      if (icon != null) ...[
                        icon!,
                        const SizedBox(width: 8),
                      ],
                      Flexible(
                        child: FittedBox(
                          fit: BoxFit.scaleDown,
                          child: Text(label, style: _style(context), maxLines: 1),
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
    );
    return expanded ? SizedBox(width: double.infinity, child: button) : button;
  }
}

/// Outlined ghost button with subtle surface hover and tactile press feedback.
class GhostButton extends StatelessWidget {
  const GhostButton({
    super.key,
    required this.label,
    this.onTap,
    this.height = 52,
    this.icon,
  });

  final String label;
  final VoidCallback? onTap;
  final double height;
  final Widget? icon;

  @override
  Widget build(BuildContext context) {
    final enabled = onTap != null;
    return FortiqPressable(
      enabled: enabled,
      haptic: true,
      pressedScale: 0.975,
      onTap: onTap,
      child: Semantics(
        button: true,
        enabled: enabled,
        child: Material(
          color: context.palette.isDark
              ? const Color(0x06FFFFFF)
              : const Color(0x05000000),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(12),
            side: BorderSide(color: context.palette.borderAction),
          ),
          child: InkWell(
            onTap: onTap,
            borderRadius: BorderRadius.circular(12),
            child: Container(
              height: height,
              padding: const EdgeInsets.symmetric(horizontal: 20),
              alignment: Alignment.center,
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  if (icon != null) ...[
                    icon!,
                    const SizedBox(width: 7),
                  ],
                  Flexible(
                    child: FittedBox(
                      fit: BoxFit.scaleDown,
                      child: Text(
                        label,
                        style: context.typography.buttonReset,
                        maxLines: 1,
                      ),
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

/// Compact icon button used over previews and in headers.
///
/// Always announces [label] to screen readers and keeps a 44×44 touch target.
class OverlayIconButton extends StatelessWidget {
  const OverlayIconButton({
    super.key,
    required this.child,
    required this.label,
    this.onTap,
    this.size = 34,
    this.borderRadius = 10,
    this.color,
    this.borderColor,
  });

  final Widget child;
  final String label;
  final VoidCallback? onTap;
  final double size;
  final double borderRadius;
  final Color? color;
  final Color? borderColor;

  @override
  Widget build(BuildContext context) {
    return ExpandedTapArea.toTarget(
      size: size,
      child: Semantics(
        button: true,
        label: label,
        child: FortiqPressable(
          enabled: onTap != null,
          pressedScale: 0.91,
          onTap: onTap,
          child: Material(
            color: color ?? context.palette.badgeBackdrop,
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(borderRadius),
              side: BorderSide(
                color: borderColor ?? const Color(0x18FFFFFF),
              ),
            ),
            child: InkWell(
              onTap: onTap,
              borderRadius: BorderRadius.circular(borderRadius),
              child: SizedBox(
                width: size,
                height: size,
                child: Center(child: child),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
