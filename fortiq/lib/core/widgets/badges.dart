import 'package:flutter/material.dart';

import '../../app/theme/app_palette.dart';
import '../../app/theme/app_typography.dart';
import '../../data/models/base_layout.dart';
import '../assets/clash_assets.dart';
import '../icons/fortiq_icons.dart';
import '../services/haptics.dart';
import 'buttons.dart';
import 'fortiq_motion.dart';
import 'state_scope.dart';

/// Hall badge shown over previews with crisp translucent hairline for
/// legibility on both bright grass and dark war-map screenshots.
class HallBadge extends StatelessWidget {
  const HallBadge({
    super.key,
    required this.label,
    this.compact = false,
    this.accent = true,
    this.village,
    this.hallLevel,
  });

  final String label;
  final bool compact;
  final bool accent;
  final Village? village;
  final int? hallLevel;

  @override
  Widget build(BuildContext context) {
    final style =
        compact ? context.typography.exploreBadge : context.typography.hallBadge;
    final hasIcon = village != null &&
        hallLevel != null &&
        ClashAssets.hallIconUrl(village, hallLevel) != null;
    return Container(
      height: compact ? 22 : 26,
      padding: EdgeInsets.symmetric(
        horizontal: compact ? (hasIcon ? 6 : 8) : (hasIcon ? 7 : 10),
      ),
      decoration: BoxDecoration(
        color: context.palette.badgeBackdrop,
        borderRadius: BorderRadius.circular(compact ? 6 : 7),
        border: Border.all(
          color: accent
              ? context.palette.gold.withValues(alpha: 0.30)
              : const Color(0x24FFFFFF),
        ),
      ),
      alignment: Alignment.center,
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          if (hasIcon) ...[
            HallIconImage(
              village: village,
              level: hallLevel,
              size: compact ? 14 : 17,
            ),
            const SizedBox(width: 4),
          ],
          Text(
            label,
            style: accent
                ? style
                : style.copyWith(color: context.palette.textOnImage),
          ),
        ],
      ),
    );
  }
}

/// Compact pill badge used over previews for layout slot (e.g. "War") or
/// reviewed intelligence indicator.
class OverlayMetaBadge extends StatelessWidget {
  const OverlayMetaBadge({
    super.key,
    required this.label,
    this.color,
    this.icon,
  });

  final String label;
  final Color? color;
  final List<String>? icon;

  @override
  Widget build(BuildContext context) {
    final tint = color ?? context.palette.textOnImage;
    return Container(
      height: 20,
      padding: const EdgeInsets.symmetric(horizontal: 6),
      decoration: BoxDecoration(
        color: context.palette.badgeBackdrop,
        borderRadius: BorderRadius.circular(5),
        border: Border.all(color: tint.withValues(alpha: 0.28)),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          if (icon != null) ...[
            FortiqIcon(icon!, size: 10, color: tint, strokeWidth: 2),
            const SizedBox(width: 3),
          ],
          Text(
            label,
            style: context.typography.exploreBadge.copyWith(
              fontSize: 10,
              color: tint,
            ),
          ),
        ],
      ),
    );
  }
}

/// Heart favourite button with spring pop animation and haptic feedback.
class HeartButton extends StatefulWidget {
  const HeartButton({
    super.key,
    required this.favorited,
    this.onTap,
    this.size = 34,
    double? borderRadius,
  }) : _borderRadius = borderRadius;

  final bool favorited;
  final VoidCallback? onTap;
  final double size;
  final double? _borderRadius;

  @override
  State<HeartButton> createState() => _HeartButtonState();
}

class _HeartButtonState extends State<HeartButton>
    with SingleTickerProviderStateMixin {
  late final AnimationController _pop = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 280),
  );
  late final Animation<double> _scale = TweenSequence<double>([
    TweenSequenceItem(
      tween: Tween<double>(begin: 1.0, end: 1.32)
          .chain(CurveTween(curve: Curves.easeOut)),
      weight: 42,
    ),
    TweenSequenceItem(
      tween: Tween<double>(begin: 1.32, end: 0.92)
          .chain(CurveTween(curve: Curves.easeInOut)),
      weight: 28,
    ),
    TweenSequenceItem(
      tween: Tween<double>(begin: 0.92, end: 1.0)
          .chain(CurveTween(curve: Curves.easeOut)),
      weight: 30,
    ),
  ]).animate(_pop);

  @override
  void didUpdateWidget(covariant HeartButton oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (widget.favorited != oldWidget.favorited &&
        FortiqMotion.enabled(context)) {
      _pop.forward(from: 0);
    }
  }

  @override
  void dispose() {
    _pop.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final iconSize = widget.size - 17.0;
    return OverlayIconButton(
      label: widget.favorited ? 'Remove from saved bases' : 'Save base',
      size: widget.size,
      borderRadius: widget._borderRadius ?? (widget.size >= 34 ? 10 : 9),
      borderColor: widget.favorited
          ? context.palette.gold.withValues(alpha: 0.45)
          : const Color(0x1EFFFFFF),
      onTap: widget.onTap == null
          ? null
          : () {
              final state = StateScope.maybeOf(context);
              if (state != null) Haptics.selection(state);
              widget.onTap?.call();
            },
      child: ScaleTransition(
        scale: _scale,
        child: FortiqIcon(
          FortiqIcons.heart,
          size: iconSize,
          color: widget.favorited
              ? context.palette.gold
              : context.palette.textOnImage,
          filled: widget.favorited,
        ),
      ),
    );
  }
}

/// Vertical gradient scrim over base previews.
class PreviewScrim extends StatelessWidget {
  const PreviewScrim({super.key, required this.colors, required this.stops});

  final List<Color> colors;
  final List<double> stops;

  @override
  Widget build(BuildContext context) {
    return IgnorePointer(
      child: DecoratedBox(
        decoration: BoxDecoration(
          gradient: LinearGradient(
            begin: Alignment.topCenter,
            end: Alignment.bottomCenter,
            colors: colors,
            stops: stops,
          ),
        ),
      ),
    );
  }
}
