import 'package:flutter/material.dart';

import '../../../app/theme/app_palette.dart';
import '../../../app/theme/app_typography.dart';
import '../../../core/icons/fortiq_icons.dart';
import '../../../core/widgets/badges.dart';
import '../../../core/widgets/buttons.dart';
import '../../../core/widgets/fortiq_motion.dart';
import '../../../core/widgets/game_actions.dart';
import '../../../core/widgets/state_scope.dart';
import '../../../data/models/base_layout.dart';
import '../../base_preview/layout_preview.dart';

/// Featured base card with tactile press feedback, crisp overlay badges,
/// layout-slot indicator, optional reviewed badge, and Hero transition support.
class FeaturedBaseCard extends StatelessWidget {
  const FeaturedBaseCard({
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
    final slotLabel = base.layoutSlotShort;

    final preview = LayoutPreview(base: base);

    return FortiqPressable(
      onTap: onTap,
      pressedScale: 0.985,
      child: Material(
        color: context.palette.card,
        borderRadius: BorderRadius.circular(16),
        child: Container(
          height: 300,
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(16),
            border: Border.all(color: context.palette.border),
            boxShadow: context.palette.isDark
                ? const [
                    BoxShadow(
                      color: Color(0x55000000),
                      blurRadius: 18,
                      offset: Offset(0, 8),
                    ),
                  ]
                : const [
                    BoxShadow(
                      color: Color(0x14000000),
                      blurRadius: 16,
                      offset: Offset(0, 6),
                    ),
                  ],
          ),
          child: ClipRRect(
            borderRadius: BorderRadius.circular(15),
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
                      context.palette.previewScrim40,
                      Colors.transparent,
                      context.palette.previewScrim50,
                      context.palette.previewScrim94,
                    ],
                    stops: const [0.0, 0.26, 0.58, 1.0],
                  ),
                ),
                Positioned(
                  left: 12,
                  top: 12,
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      HallBadge(
                        label: base.hallBadge,
                        village: base.village,
                        hallLevel: base.hallLevel,
                      ),
                      if (slotLabel != null && !base.isSample) ...[
                        const SizedBox(width: 6),
                        OverlayMetaBadge(label: slotLabel),
                      ],
                      if (reviewed) ...[
                        const SizedBox(width: 6),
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
                  right: 12,
                  top: 12,
                  child: HeartButton(
                    favorited: favorited,
                    onTap: () => StateScope.toggleFavorite(context, base.id),
                  ),
                ),
                Positioned(
                  left: 14,
                  right: 14,
                  bottom: 14,
                  child: Row(
                    crossAxisAlignment: CrossAxisAlignment.end,
                    children: [
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            _FreshnessLine(
                              text: base.updatedText != '—'
                                  ? base.updatedText
                                  : base.sourceDisplayName,
                            ),
                            const SizedBox(height: 4),
                            Text(
                              base.name,
                              style: context.typography.featuredTitle.copyWith(
                                color: context.palette.textOnImage,
                              ),
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                            ),
                            const SizedBox(height: 4),
                            Text(
                              '${base.categories.isEmpty ? 'Unclassified' : base.categories.last} · ${base.creatorHandle}',
                              style: context.typography.featuredSubtle.copyWith(
                                color: context.palette.textOnImage
                                    .withValues(alpha: 0.80),
                              ),
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                            ),
                          ],
                        ),
                      ),
                      const SizedBox(width: 10),
                      PrimaryButton(
                        label: 'Open in Game',
                        height: 44,
                        expanded: false,
                        onTap: () => GameActions.openInGame(context, base),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _FreshnessLine extends StatelessWidget {
  const _FreshnessLine({required this.text});

  final String text;

  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Container(
          width: 6,
          height: 6,
          decoration: BoxDecoration(
            color: context.palette.success,
            shape: BoxShape.circle,
          ),
        ),
        const SizedBox(width: 6),
        Flexible(
          child: Text(
            text,
            style: context.typography.freshnessLabel,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
          ),
        ),
      ],
    );
  }
}
