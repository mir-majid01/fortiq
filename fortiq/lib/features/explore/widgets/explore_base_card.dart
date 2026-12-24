import 'package:flutter/material.dart';

import '../../../app/theme/app_palette.dart';
import '../../../app/theme/app_spacing.dart';
import '../../../app/theme/app_typography.dart';
import '../../../core/icons/fortiq_icons.dart';
import '../../../core/widgets/badges.dart';
import '../../../core/widgets/fortiq_motion.dart';
import '../../../core/widgets/game_actions.dart';
import '../../../core/widgets/state_scope.dart';
import '../../../data/models/base_layout.dart';
import '../../base_preview/layout_preview.dart';

/// Explore 2-column grid card with crisp overlays, slot/reviewed pills,
/// honest bottom-right metadata, Hero transition support, and tactile press.
class ExploreBaseCard extends StatelessWidget {
  const ExploreBaseCard({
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
      pressedScale: 0.965,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Expanded(
            child: Container(
              decoration: BoxDecoration(
                color: context.palette.card,
                borderRadius: BorderRadius.circular(14),
                border: Border.all(color: context.palette.border),
              ),
              child: ClipRRect(
                borderRadius: BorderRadius.circular(13),
                child: Stack(
                  fit: StackFit.expand,
                  children: [
                    heroTag == null ? preview : Hero(tag: heroTag!, child: preview),
                    Positioned(
                      left: 8,
                      top: 8,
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
                            const SizedBox(width: 4),
                            Container(
                              width: 20,
                              height: 20,
                              decoration: BoxDecoration(
                                color: context.palette.badgeBackdrop,
                                borderRadius: BorderRadius.circular(5),
                                border: Border.all(
                                  color: context.palette.gold
                                      .withValues(alpha: 0.4),
                                ),
                              ),
                              child: Center(
                                child: FortiqIcon(
                                  FortiqIcons.sparkle,
                                  size: 11,
                                  color: context.palette.gold,
                                ),
                              ),
                            ),
                          ],
                        ],
                      ),
                    ),
                    Positioned(
                      right: 8,
                      top: 8,
                      child: HeartButton(
                        key: Key('explore-favorite-${base.id}'),
                        favorited: favorited,
                        size: 30,
                        onTap: () =>
                            StateScope.toggleFavorite(context, base.id),
                      ),
                    ),
                    if (!base.isSample && base.isWarSlot)
                      Positioned(
                        left: 8,
                        bottom: 8,
                        child: OverlayMetaBadge(
                          label: 'War slot',
                          color: context.palette.textOnImage,
                        ),
                      ),
                  ],
                ),
              ),
            ),
          ),
          SizedBox(height: context.spacing.gap(8)),
          Row(
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      base.name,
                      style: context.typography.resultName,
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
              const SizedBox(width: 6),
              if (base.rating != null)
                Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    FortiqIcon(FortiqIcons.starFilled,
                        size: 11, filled: true, color: context.palette.gold),
                    const SizedBox(width: 3),
                    Text(
                      base.rating!.toStringAsFixed(1),
                      style: context.typography.ratingLabel,
                    ),
                  ],
                )
              else if (base.compactDateLabel != null)
                Text(
                  base.compactDateLabel!,
                  style: context.typography.cardSubtitle.copyWith(fontSize: 10),
                ),
            ],
          ),
        ],
      ),
    );
  }
}

/// Compact horizontal list-view card for Explore.
class ExploreListCard extends StatelessWidget {
  const ExploreListCard({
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

    return Padding(
      padding: const EdgeInsets.only(bottom: 10),
      child: FortiqPressable(
        pressedScale: 0.985,
        onTap: onTap,
        child: Material(
          color: context.palette.surface,
          borderRadius: BorderRadius.circular(14),
          child: Container(
            padding: const EdgeInsets.all(8),
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(14),
              border: Border.all(color: context.palette.border),
            ),
            child: Row(
              children: [
                ClipRRect(
                  borderRadius: BorderRadius.circular(10),
                  child: SizedBox(
                    width: 74,
                    height: 74,
                    child: Stack(
                      fit: StackFit.expand,
                      children: [
                        heroTag == null
                            ? preview
                            : Hero(tag: heroTag!, child: preview),
                        Positioned(
                          left: 4,
                          top: 4,
                          child: HallBadge(
                            label: base.hallBadge,
                            compact: true,
                            village: base.village,
                            hallLevel: base.hallLevel,
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        base.name,
                        style: context.typography.cardTitle,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                      ),
                      const SizedBox(height: 4),
                      Text(
                        base.categoriesLabel,
                        style: context.typography.cardSubtitle,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                      ),
                      const SizedBox(height: 5),
                      Wrap(
                        spacing: 6,
                        runSpacing: 4,
                        crossAxisAlignment: WrapCrossAlignment.center,
                        children: [
                          Text(
                            base.isSample
                                ? base.creatorHandle
                                : base.cardBadgeMeta,
                            style: context.typography.cardTime.copyWith(
                              color: context.palette.textSecondary,
                            ),
                          ),
                          if (reviewed)
                            OverlayMetaBadge(
                              label: 'Reviewed',
                              icon: FortiqIcons.sparkle,
                              color: context.palette.gold,
                            ),
                        ],
                      ),
                    ],
                  ),
                ),
                const SizedBox(width: 6),
                Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    HeartButton(
                      favorited: favorited,
                      size: 32,
                      onTap: () => StateScope.toggleFavorite(context, base.id),
                    ),
                    const SizedBox(height: 4),
                    GestureDetector(
                      onTap: () => GameActions.openInGame(context, base),
                      child: Container(
                        width: 32,
                        height: 32,
                        decoration: BoxDecoration(
                          color: context.palette.card,
                          borderRadius: BorderRadius.circular(9),
                          border: Border.all(color: context.palette.border),
                        ),
                        child: Center(
                          child: FortiqIcon(
                            FortiqIcons.external,
                            size: 14,
                            color: context.palette.textPrimary,
                          ),
                        ),
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
