import 'package:flutter/material.dart';

import '../../../app/theme/app_palette.dart';
import '../../../app/theme/app_typography.dart';
import '../../../core/widgets/badges.dart';
import '../../../core/widgets/buttons.dart';
import '../../../core/widgets/game_actions.dart';
import '../../../core/widgets/state_scope.dart';
import '../../../data/models/base_layout.dart';
import '../../base_preview/layout_preview.dart';

/// The 300px featured card: full-bleed preview, reference gradient scrim,
/// TH badge, save button, freshness line, title, creator, "Open in Game".
class FeaturedBaseCard extends StatelessWidget {
  const FeaturedBaseCard({super.key, required this.base, this.onTap});

  final BaseLayout base;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final state = StateScope.of(context);
    final favorited = state.isFavorite(base.id);

    return Material(
      color: context.palette.card,
      borderRadius: BorderRadius.circular(16),
      child: InkWell(
        borderRadius: BorderRadius.circular(16),
        onTap: onTap,
        child: Container(
          height: 300,
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(16),
            border: Border.all(color: context.palette.border),
          ),
          child: ClipRRect(
            borderRadius: BorderRadius.circular(15),
            child: Stack(
              children: [
                Positioned.fill(child: LayoutPreview(base: base)),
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
                    left: 12, top: 12, child: HallBadge(label: base.hallBadge)),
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
                            _FreshnessLine(text: base.updatedText),
                            const SizedBox(height: 3),
                            Text(
                              base.name,
                              style: context.typography.featuredTitle,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                            ),
                            const SizedBox(height: 3),
                            Text(
                              // The reference surfaces the distinctive tag
                              // ("Anti 3 Star · by Kaiden").
                              '${base.categories.isEmpty ? 'Unclassified' : base.categories.last} · ${base.creatorHandle}',
                              style: context.typography.featuredSubtle,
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
