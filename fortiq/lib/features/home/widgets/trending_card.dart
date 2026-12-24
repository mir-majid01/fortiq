import 'package:flutter/material.dart';

import '../../../app/theme/app_palette.dart';
import '../../../app/theme/app_spacing.dart';
import '../../../app/theme/app_typography.dart';
import '../../../core/icons/fortiq_icons.dart';
import '../../../core/widgets/badges.dart';
import '../../../core/widgets/fortiq_motion.dart';
import '../../../core/widgets/state_scope.dart';
import '../../../data/models/base_layout.dart';
import '../../base_preview/layout_preview.dart';

/// Trending / spotlight carousel card with honest metadata badge, reviewed
/// indicator, Hero transition support, and tactile spring press.
class TrendingCard extends StatelessWidget {
  const TrendingCard({
    super.key,
    required this.base,
    this.onTap,
    this.heroTag,
  });

  final BaseLayout base;
  final VoidCallback? onTap;
  final String? heroTag;

  @override
  Widget build(BuildContext context) {
    final state = StateScope.of(context);
    final favorited = state.isFavorite(base.id);
    final reviewed = state.isReviewed(base.id);
    final preview = LayoutPreview(base: base);

    return FortiqPressable(
      onTap: onTap,
      pressedScale: 0.97,
      child: SizedBox(
        width: 256,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Container(
              height: 192,
              decoration: BoxDecoration(
                color: context.palette.card,
                borderRadius: BorderRadius.circular(14),
                border: Border.all(color: context.palette.border),
              ),
              child: ClipRRect(
                borderRadius: BorderRadius.circular(13),
                child: Stack(
                  children: [
                    Positioned.fill(
                      child: heroTag == null
                          ? preview
                          : Hero(tag: heroTag!, child: preview),
                    ),
                    Positioned.fill(
                      child: PreviewScrim(
                        colors: [
                          Colors.transparent,
                          context.palette.previewScrim80,
                        ],
                        stops: const [0.60, 1.0],
                      ),
                    ),
                    Positioned(
                      left: 10,
                      top: 10,
                      child: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          HallBadge(
                            label: base.hallBadge,
                            compact: true,
                            village: base.village,
                            hallLevel: base.hallLevel,
                          ),
                          if (reviewed) ...[
                            const SizedBox(width: 5),
                            OverlayMetaBadge(
                              label: 'Reviewed',
                              icon: FortiqIcons.sparkle,
                              color: context.palette.gold,
                            ),
                          ],
                        ],
                      ),
                    ),
                    Positioned(
                      right: 10,
                      top: 10,
                      child: HeartButton(
                        favorited: favorited,
                        size: 32,
                        onTap: () =>
                            StateScope.toggleFavorite(context, base.id),
                      ),
                    ),
                    Positioned(
                      left: 10,
                      right: 10,
                      bottom: 9,
                      child: Text(
                        base.cardBadgeMeta,
                        style: context.typography.copiesLabel,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                      ),
                    ),
                  ],
                ),
              ),
            ),
            SizedBox(height: context.spacing.gap(10)),
            Text(
              base.name,
              style: context.typography.cardTitle,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
            ),
            const SizedBox(height: 2),
            Text(
              base.categoriesLabel,
              style: context.typography.cardSubtitle,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
            ),
          ],
        ),
      ),
    );
  }
}
