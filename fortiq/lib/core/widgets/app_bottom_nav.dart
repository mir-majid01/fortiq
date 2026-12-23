import 'dart:math' as math;
import 'dart:ui' show ImageFilter;

import 'package:flutter/material.dart';

import '../../app/theme/app_palette.dart';
import '../../app/theme/app_typography.dart';
import '../icons/fortiq_icons.dart';
import '../services/haptics.dart';
import 'fortiq_motion.dart';
import 'state_scope.dart';

/// Floating frosted-glass pill bottom navigation with sliding active indicator,
/// subtle icon scale bounce, and optional saved-bases count badge.
class AppBottomNav extends StatelessWidget {
  const AppBottomNav({
    super.key,
    required this.currentIndex,
    required this.onTap,
  });

  final int currentIndex;
  final ValueChanged<int> onTap;

  static const double height = 68;
  static const double restInset = 28;

  static double heightFor(BuildContext context) =>
      height +
      math.max(
        0,
        MediaQuery.textScalerOf(context).scale(11) - 11,
      );

  static double reservedBottom(BuildContext context) =>
      heightFor(context) +
      math.max(MediaQuery.paddingOf(context).bottom, restInset);

  static const List<(String, List<String>)> items = [
    ('Home', FortiqIcons.navHome),
    ('Explore', FortiqIcons.navExplore),
    ('Collections', FortiqIcons.navCollections),
  ];

  @override
  Widget build(BuildContext context) {
    final palette = context.palette;
    final state = StateScope.maybeOf(context);
    final savedCount = state?.favoriteIds.length ?? 0;
    final duration = FortiqMotion.of(context, FortiqMotion.standard);
    final navHeight = heightFor(context);

    return SafeArea(
      top: false,
      minimum: const EdgeInsets.only(bottom: restInset),
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 16),
        child: Container(
          height: navHeight,
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(20),
            boxShadow: [
              BoxShadow(
                color: palette.isDark
                    ? const Color(0x88000000)
                    : const Color(0x18000000),
                blurRadius: 24,
                offset: const Offset(0, 8),
              ),
            ],
          ),
          child: ClipRRect(
            borderRadius: BorderRadius.circular(20),
            child: BackdropFilter(
              filter: ImageFilter.blur(sigmaX: 18, sigmaY: 18),
              child: Container(
                padding: const EdgeInsets.symmetric(horizontal: 6),
                decoration: BoxDecoration(
                  color: palette.navBackground,
                  borderRadius: BorderRadius.circular(20),
                  border: Border.all(color: palette.borderNav),
                ),
                child: LayoutBuilder(
                  builder: (context, constraints) {
                    final textScaler = MediaQuery.textScalerOf(context);
                    final painter = TextPainter(
                      textDirection: Directionality.of(context),
                      textScaler: textScaler,
                      maxLines: 1,
                    );
                    var widestLabel = 0.0;
                    for (final item in items) {
                      painter.text = TextSpan(
                        text: item.$1,
                        style: context.typography.navLabel.copyWith(
                          fontWeight: FontWeight.w700,
                        ),
                      );
                      painter.layout();
                      widestLabel = math.max(widestLabel, painter.width);
                    }
                    painter.dispose();

                    final slotWidth = constraints.maxWidth / items.length;
                    final scrollable =
                        constraints.maxWidth < items.length * 64 ||
                            widestLabel + 12 > slotWidth;
                    final row = Row(
                      mainAxisAlignment: scrollable
                          ? MainAxisAlignment.start
                          : MainAxisAlignment.spaceAround,
                      children: [
                        for (var i = 0; i < items.length; i++)
                          scrollable
                              ? _NavItem(
                                  label: items[i].$1,
                                  paths: items[i].$2,
                                  selected: i == currentIndex,
                                  badgeCount: i == 2 ? savedCount : 0,
                                  onTap: () => _handleTap(context, i),
                                )
                              : Expanded(
                                  child: _NavItem(
                                    label: items[i].$1,
                                    paths: items[i].$2,
                                    selected: i == currentIndex,
                                    badgeCount: i == 2 ? savedCount : 0,
                                    onTap: () => _handleTap(context, i),
                                  ),
                                ),
                      ],
                    );

                    if (scrollable) {
                      return SingleChildScrollView(
                        scrollDirection: Axis.horizontal,
                        child: row,
                      );
                    }

                    final indicatorWidth =
                        math.min(slotWidth - 10, 108.0).clamp(0.0, slotWidth);
                    final left = currentIndex * slotWidth +
                        (slotWidth - indicatorWidth) / 2;

                    return Stack(
                      alignment: Alignment.center,
                      children: [
                        AnimatedPositioned(
                          duration: duration,
                          curve: FortiqMotion.easeOut,
                          left: left,
                          top: 7,
                          bottom: 7,
                          width: indicatorWidth,
                          child: DecoratedBox(
                            decoration: BoxDecoration(
                              color: palette.goldWash10,
                              borderRadius: BorderRadius.circular(14),
                              border: Border.all(
                                color: palette.gold.withValues(alpha: 0.18),
                              ),
                            ),
                          ),
                        ),
                        row,
                      ],
                    );
                  },
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }

  void _handleTap(BuildContext context, int i) {
    FocusManager.instance.primaryFocus?.unfocus();
    final state = StateScope.maybeOf(context);
    if (state != null && i != currentIndex) {
      Haptics.selection(state);
    }
    onTap(i);
  }
}

class _NavItem extends StatelessWidget {
  const _NavItem({
    required this.label,
    required this.paths,
    required this.selected,
    required this.onTap,
    this.badgeCount = 0,
  });

  final String label;
  final List<String> paths;
  final bool selected;
  final VoidCallback onTap;
  final int badgeCount;

  @override
  Widget build(BuildContext context) {
    final palette = context.palette;
    final color = selected ? palette.gold : palette.textSecondary;
    final duration = FortiqMotion.of(context, FortiqMotion.fast);

    return Semantics(
      button: true,
      selected: selected,
      label: badgeCount > 0 ? '$label, $badgeCount saved' : label,
      child: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTap: onTap,
        child: Container(
          constraints: const BoxConstraints(minWidth: 60),
          padding: const EdgeInsets.symmetric(vertical: 4, horizontal: 4),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              AnimatedScale(
                scale: selected ? 1.08 : 1.0,
                duration: duration,
                curve: FortiqMotion.spring,
                child: Stack(
                  clipBehavior: Clip.none,
                  children: [
                    FortiqIcon(
                      paths,
                      size: 22,
                      color: color,
                      strokeWidth: selected ? 2.0 : 1.75,
                    ),
                    if (badgeCount > 0)
                      Positioned(
                        right: -8,
                        top: -4,
                        child: Container(
                          constraints: const BoxConstraints(minWidth: 15),
                          height: 15,
                          padding: const EdgeInsets.symmetric(horizontal: 4),
                          alignment: Alignment.center,
                          decoration: BoxDecoration(
                            color: selected
                                ? palette.gold
                                : palette.segmentSelectedSheet,
                            borderRadius: BorderRadius.circular(8),
                            border: Border.all(
                              color: selected
                                  ? palette.gold
                                  : palette.borderStrong,
                              width: 1,
                            ),
                          ),
                          child: Text(
                            badgeCount > 99 ? '99+' : '$badgeCount',
                            style: context.typography.countBadge.copyWith(
                              fontSize: 9,
                              color: selected
                                  ? palette.onGold
                                  : palette.textPrimary,
                            ),
                          ),
                        ),
                      ),
                  ],
                ),
              ),
              const SizedBox(height: 3),
              AnimatedDefaultTextStyle(
                duration: duration,
                style: context.typography.navLabel.copyWith(
                  color: color,
                  fontWeight: selected ? FontWeight.w700 : FontWeight.w500,
                ),
                child: Text(label, maxLines: 1),
              ),
              const SizedBox(height: 3),
              AnimatedContainer(
                duration: duration,
                curve: FortiqMotion.easeOut,
                width: selected ? 12 : 4,
                height: 3,
                decoration: BoxDecoration(
                  borderRadius: BorderRadius.circular(2),
                  color: selected ? palette.gold : Colors.transparent,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
