import 'package:flutter/material.dart';

import '../../app/theme/app_palette.dart';
import '../../app/theme/app_typography.dart';
import 'expanded_tap_area.dart';
import 'fortiq_motion.dart';

/// Section title row with animated page dots, optional subtitle/count, and
/// tactile "View all" action.
class SectionHeader extends StatelessWidget {
  const SectionHeader({
    super.key,
    required this.title,
    this.subtitle,
    this.count,
    this.onViewAll,
    this.viewAllLabel = 'View all',
    this.dots,
    this.dotsKey,
    this.activeDot = 0,
  });

  final String title;
  final String? subtitle;
  final int? count;
  final VoidCallback? onViewAll;
  final String viewAllLabel;
  final int? dots;
  final Key? dotsKey;
  final int activeDot;

  @override
  Widget build(BuildContext context) {
    final duration = FortiqMotion.of(context, FortiqMotion.fast);
    final viewAll = onViewAll == null
        ? null
        : Semantics(
            key: ValueKey('section-view-all-$title'),
            container: true,
            excludeSemantics: true,
            button: true,
            label: '$viewAllLabel $title',
            child: FortiqPressable(
              pressedScale: 0.94,
              onTap: onViewAll,
              child: Padding(
                padding: const EdgeInsets.symmetric(vertical: 2, horizontal: 2),
                child: Text(viewAllLabel, style: context.typography.sectionAction),
              ),
            ),
          );
    final header = Padding(
      padding: const EdgeInsets.symmetric(horizontal: 20),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.center,
        children: [
          Flexible(
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                Flexible(
                  child: Text(
                    title,
                    style: context.typography.sectionTitle,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                  ),
                ),
                if (count != null) ...[
                  const SizedBox(width: 8),
                  Container(
                    padding:
                        const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                    decoration: BoxDecoration(
                      color: context.palette.card,
                      borderRadius: BorderRadius.circular(6),
                      border: Border.all(color: context.palette.border),
                    ),
                    child: Text(
                      '$count',
                      style: context.typography.countBadge.copyWith(
                        color: context.palette.textSecondary,
                      ),
                    ),
                  ),
                ],
              ],
            ),
          ),
          const Spacer(),
          if (dots != null) ...[
            Semantics(
              key: dotsKey,
              container: true,
              excludeSemantics: true,
              label: 'Page ${activeDot + 1} of $dots',
              child: Row(
                children: [
                  for (var i = 0; i < dots!; i++)
                    AnimatedContainer(
                      duration: duration,
                      curve: FortiqMotion.easeOut,
                      width: i == activeDot ? 16 : 4,
                      height: 4,
                      margin: const EdgeInsets.only(right: 4),
                      decoration: BoxDecoration(
                        color: i == activeDot
                            ? context.palette.gold
                            : context.palette.chipInactive,
                        borderRadius: BorderRadius.circular(2),
                      ),
                    ),
                ],
              ),
            ),
            const SizedBox(width: 8),
          ],
          if (viewAll != null) viewAll,
        ],
      ),
    );
    if (viewAll == null) return header;
    return ExpandedTapArea(
      padding: const EdgeInsets.only(top: 22, bottom: 5),
      child: header,
    );
  }
}
