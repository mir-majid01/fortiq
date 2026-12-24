import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter/semantics.dart';

import '../../app/theme/app_palette.dart';
import '../../app/theme/app_typography.dart';
import 'expanded_tap_area.dart';
import 'fortiq_motion.dart';

/// Rounded filter chip with smooth selection transitions and optional count.
class PillChip extends StatelessWidget {
  const PillChip({
    super.key,
    required this.label,
    required this.selected,
    this.onTap,
    this.count,
    this.leading,
  });

  final String label;
  final bool selected;
  final VoidCallback? onTap;
  final int? count;
  final Widget? leading;

  @override
  Widget build(BuildContext context) {
    final duration = FortiqMotion.of(context, FortiqMotion.fast);
    final textColor =
        selected ? context.palette.gold : context.palette.textPrimary;
    return ExpandedTapArea.toTarget(
      size: 34,
      child: Semantics(
        container: true,
        excludeSemantics: true,
        button: true,
        selected: selected,
        enabled: onTap != null,
        label: count == null ? label : '$label, $count bases',
        onTap: onTap,
        child: FortiqPressable(
          enabled: onTap != null,
          pressedScale: 0.95,
          haptic: true,
          onTap: onTap,
          child: AnimatedContainer(
            duration: duration,
            curve: FortiqMotion.easeOut,
            height: 34,
            decoration: ShapeDecoration(
              color:
                  selected ? context.palette.goldWash12 : context.palette.card,
              shape: const StadiumBorder(),
            ),
            foregroundDecoration: ShapeDecoration(
              shape: StadiumBorder(
                side: BorderSide(
                  color: selected ? context.palette.gold : context.palette.border,
                ),
              ),
            ),
            child: Material(
              color: Colors.transparent,
              shape: const StadiumBorder(),
              child: InkWell(
                onTap: onTap,
                customBorder: const StadiumBorder(),
                child: SizedBox(
                  height: 34,
                  child: Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 14),
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        if (leading != null) ...[
                          leading!,
                          const SizedBox(width: 6),
                        ],
                        AnimatedDefaultTextStyle(
                          duration: duration,
                          style: context.typography.chipUnselected.copyWith(
                            color: textColor,
                            fontWeight:
                                selected ? FontWeight.w700 : FontWeight.w600,
                          ),
                          child: Text(label),
                        ),
                        if (count != null) ...[
                          const SizedBox(width: 6),
                          Text(
                            '$count',
                            style: context.typography.countBadge.copyWith(
                              color: selected
                                  ? context.palette.gold
                                  : context.palette.textSecondary,
                            ),
                          ),
                        ],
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

/// Hall-level chip with animated border/fill transitions and optional count.
class HallChip extends StatelessWidget {
  const HallChip({
    super.key,
    required this.label,
    required this.selected,
    this.onTap,
    this.width,
    this.height = 38,
    this.count,
    this.leading,
  });

  final String label;
  final bool selected;
  final VoidCallback? onTap;
  final double? width;
  final double height;
  final int? count;
  final Widget? leading;

  @override
  Widget build(BuildContext context) {
    final duration = FortiqMotion.of(context, FortiqMotion.fast);
    final labelColumn = Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        AnimatedDefaultTextStyle(
          duration: duration,
          style: context.typography.chipSelected.copyWith(
            color: selected ? context.palette.gold : context.palette.textPrimary,
          ),
          child: Text(label, maxLines: 1),
        ),
        if (count != null && width == null)
          Text(
            '$count',
            style: context.typography.countBadge.copyWith(
              fontSize: 9,
              color: selected
                  ? context.palette.gold.withValues(alpha: 0.85)
                  : context.palette.textSecondary,
            ),
            maxLines: 1,
          ),
      ],
    );
    final chip = FortiqPressable(
      enabled: onTap != null,
      pressedScale: 0.94,
      haptic: true,
      onTap: onTap,
      child: AnimatedContainer(
        duration: duration,
        curve: FortiqMotion.easeOut,
        decoration: BoxDecoration(
          color: selected ? context.palette.goldWash12 : context.palette.card,
          borderRadius: BorderRadius.circular(10),
        ),
        foregroundDecoration: BoxDecoration(
          borderRadius: BorderRadius.circular(10),
          border: Border.all(
            color: selected ? context.palette.gold : context.palette.border,
          ),
        ),
        child: Material(
          color: Colors.transparent,
          borderRadius: BorderRadius.circular(10),
          child: InkWell(
            onTap: onTap,
            borderRadius: BorderRadius.circular(10),
            child: Container(
              height: height,
              width: width,
              padding: EdgeInsets.symmetric(
                horizontal: width == null ? (leading != null ? 10 : 14) : 2,
              ),
              alignment: Alignment.center,
              child: FittedBox(
                fit: BoxFit.scaleDown,
                child: leading == null
                    ? labelColumn
                    : Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          leading!,
                          const SizedBox(width: 6),
                          labelColumn,
                        ],
                      ),
              ),
            ),
          ),
        ),
      ),
    );
    return ExpandedTapArea.toTarget(
      size: height,
      child: Semantics(
        container: true,
        excludeSemantics: true,
        button: true,
        selected: selected,
        enabled: onTap != null,
        label: count == null ? label : '$label, $count layouts',
        onTap: onTap,
        child: width == null
            ? chip
            : SizedBox(width: width, height: height, child: chip),
      ),
    );
  }
}

/// Multi-option segmented control with a smooth sliding active indicator.
class SegmentedToggle extends StatelessWidget {
  const SegmentedToggle({
    super.key,
    required this.options,
    required this.selected,
    required this.onSelect,
    this.height = 38,
    this.containerColor,
    this.selectedColor,
    this.showContainerBorder = true,
    this.selectedFontWeight = FontWeight.w700,
    this.showSelectedBorder = false,
  });

  final List<String> options;
  final int selected;
  final ValueChanged<int> onSelect;
  final double height;
  final Color? containerColor;
  final Color? selectedColor;
  final bool showContainerBorder;
  final FontWeight selectedFontWeight;
  final bool showSelectedBorder;

  @override
  Widget build(BuildContext context) {
    final palette = context.palette;
    final container = containerColor ?? palette.surface;
    final active = selectedColor ?? palette.segmentSelected;
    final inset = 3.0 + (showContainerBorder ? 1.0 : 0.0);
    final textScaler = MediaQuery.textScalerOf(context);
    final duration = FortiqMotion.of(context, FortiqMotion.standard);

    return ExpandedTapArea.toTarget(
      size: height + inset * 2,
      child: LayoutBuilder(
        builder: (context, constraints) {
          final painter = TextPainter(
            textDirection: Directionality.of(context),
            textScaler: textScaler,
            maxLines: 1,
          );
          var widestLabel = 0.0;
          for (final option in options) {
            painter.text = TextSpan(
              text: option,
              style: context.typography.chipUnselected,
            );
            painter.layout();
            widestLabel = math.max(widestLabel, painter.width);
          }
          painter.dispose();
          final optionWidth = options.isEmpty
              ? double.infinity
              : (constraints.maxWidth - inset * 2) / options.length;
          final scrollable = options.isNotEmpty && widestLabel + 8 > optionWidth;

          Widget segment(int i, {bool padded = false}) {
            final isSelected = i == selected;
            return Semantics(
              key: ValueKey('segmented-option-$i'),
              container: true,
              excludeSemantics: true,
              role: SemanticsRole.tab,
              selected: isSelected,
              enabled: true,
              label: options[i],
              onTap: () => onSelect(i),
              child: GestureDetector(
                behavior: HitTestBehavior.opaque,
                onTap: scrollable ? () => onSelect(i) : null,
                child: AnimatedContainer(
                  duration: duration,
                  curve: FortiqMotion.easeOut,
                  height: height,
                  padding: EdgeInsets.symmetric(horizontal: padded ? 14 : 0),
                  alignment: Alignment.center,
                  decoration: BoxDecoration(
                    color: scrollable && isSelected
                        ? active
                        : Colors.transparent,
                    borderRadius: BorderRadius.circular(9),
                    border: scrollable && isSelected && showSelectedBorder
                        ? Border.all(color: palette.borderGoldSoft)
                        : null,
                  ),
                  child: AnimatedDefaultTextStyle(
                    duration: duration,
                    style: (isSelected
                            ? context.typography.chipSelected
                            : context.typography.chipUnselected)
                        .copyWith(
                      fontWeight:
                          isSelected ? selectedFontWeight : FontWeight.w600,
                      color: isSelected
                          ? palette.textPrimary
                          : palette.textSecondary,
                    ),
                    child: Text(options[i], maxLines: 1),
                  ),
                ),
              ),
            );
          }

          final row = Row(
            mainAxisSize: scrollable ? MainAxisSize.min : MainAxisSize.max,
            children: [
              for (var i = 0; i < options.length; i++)
                if (scrollable)
                  segment(i, padded: true)
                else
                  Expanded(child: segment(i)),
            ],
          );

          final contentWidth = constraints.maxWidth - inset * 2;
          final pillWidth =
              options.isEmpty ? 0.0 : math.max(0.0, contentWidth / options.length);
          final clampedSelected = options.isEmpty
              ? 0
              : selected.clamp(0, options.length - 1);

          return Stack(
            children: [
              Container(
                padding: const EdgeInsets.all(3),
                decoration: BoxDecoration(
                  color: container,
                  borderRadius: BorderRadius.circular(12),
                  border: showContainerBorder
                      ? Border.all(color: palette.border)
                      : null,
                ),
                child: scrollable
                    ? SingleChildScrollView(
                        scrollDirection: Axis.horizontal,
                        child: row,
                      )
                    : Stack(
                        children: [
                          if (options.isNotEmpty)
                            AnimatedPositioned(
                              duration: duration,
                              curve: FortiqMotion.easeOut,
                              left: clampedSelected * pillWidth,
                              top: 0,
                              bottom: 0,
                              width: pillWidth,
                              child: DecoratedBox(
                                decoration: BoxDecoration(
                                  color: active,
                                  borderRadius: BorderRadius.circular(9),
                                  border: showSelectedBorder
                                      ? Border.all(color: palette.borderGoldSoft)
                                      : null,
                                ),
                              ),
                            ),
                          row,
                        ],
                      ),
              ),
              if (options.isNotEmpty && !scrollable)
                Positioned.fill(
                  child: ExcludeSemantics(
                    child: LayoutBuilder(
                      builder: (context, constraints) => GestureDetector(
                        behavior: HitTestBehavior.opaque,
                        onTapUp: (details) {
                          final cw = constraints.maxWidth - inset * 2;
                          if (cw <= 0) return;
                          final w = cw / options.length;
                          final index = ((details.localPosition.dx - inset) / w)
                              .floor()
                              .clamp(0, options.length - 1)
                              .toInt();
                          onSelect(index);
                        },
                        child: const SizedBox.expand(),
                      ),
                    ),
                  ),
                ),
            ],
          );
        },
      ),
    );
  }
}

/// Animated toggle switch respecting reduced motion.
class ToggleSwitch extends StatelessWidget {
  const ToggleSwitch({super.key, required this.value, this.onChanged});

  final bool value;
  final ValueChanged<bool>? onChanged;

  @override
  Widget build(BuildContext context) {
    final duration = FortiqMotion.of(context, FortiqMotion.fast);
    return ExpandedTapArea.toTarget(
      size: 26,
      child: Semantics(
        container: true,
        excludeSemantics: true,
        toggled: value,
        enabled: onChanged != null,
        onTap: onChanged == null ? null : () => onChanged!(!value),
        child: GestureDetector(
          onTap: () => onChanged?.call(!value),
          child: AnimatedContainer(
            duration: duration,
            curve: FortiqMotion.easeOut,
            width: 44,
            height: 26,
            decoration: BoxDecoration(
              color:
                  value ? context.palette.success : context.palette.chipInactive,
              borderRadius: BorderRadius.circular(13),
            ),
            child: AnimatedAlign(
              duration: duration,
              curve: FortiqMotion.spring,
              alignment: value ? Alignment.centerRight : Alignment.centerLeft,
              child: Container(
                width: 20,
                height: 20,
                margin: const EdgeInsets.all(3),
                decoration: BoxDecoration(
                  color: context.palette.background,
                  shape: BoxShape.circle,
                  boxShadow: const [
                    BoxShadow(
                      color: Color(0x28000000),
                      blurRadius: 3,
                      offset: Offset(0, 1),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
