import 'package:flutter/material.dart';

import '../../../app/theme/app_palette.dart';
import '../../../app/theme/app_spacing.dart';
import '../../../app/theme/app_typography.dart';
import '../../../core/icons/fortiq_icons.dart';
import '../../../core/widgets/badges.dart';
import '../../../core/widgets/state_scope.dart';
import '../../../data/models/base_layout.dart';
import '../../base_preview/layout_preview.dart';

/// Explore grid card: 166px preview (h scaled by grid), TH badge, heart,
/// name + category, star rating.
class ExploreBaseCard extends StatelessWidget {
  const ExploreBaseCard({super.key, required this.base, this.onTap});

  final BaseLayout base;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final state = StateScope.of(context);
    final favorited = state.isFavorite(base.id);

    return GestureDetector(
      onTap: onTap,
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
                    LayoutPreview(base: base),
                    Positioned(
                      left: 8,
                      top: 8,
                      child: HallBadge(label: base.hallBadge, compact: true),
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
                    const SizedBox(height: 1),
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
                  children: [
                    FortiqIcon(FortiqIcons.starFilled,
                        size: 11, filled: true, color: context.palette.gold),
                    const SizedBox(width: 3),
                    Text(
                      base.rating!.toStringAsFixed(1),
                      style: context.typography.ratingLabel,
                    ),
                  ],
                ),
            ],
          ),
        ],
      ),
    );
  }
}
