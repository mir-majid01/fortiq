import 'package:flutter/material.dart';

import '../../app/theme/app_palette.dart';
import '../../app/theme/app_typography.dart';
import '../../core/icons/fortiq_emblem.dart';
import '../../core/widgets/fortiq_motion.dart';
import '../../core/widgets/tab_page.dart';

/// Polished shimmering loading skeleton shown while the catalogue loads.
class CatalogueLoading extends StatelessWidget {
  const CatalogueLoading({super.key});

  @override
  Widget build(BuildContext context) {
    final palette = context.palette;
    return Semantics(
      liveRegion: true,
      label: 'Loading bases',
      child: ListView(
        physics: const NeverScrollableScrollPhysics(),
        padding: EdgeInsets.fromLTRB(
          20,
          12,
          20,
          TabPage.contentBottomPadding(context),
        ),
        children: [
          Row(
            children: [
              SizedBox(
                width: 18,
                height: 18,
                child: CircularProgressIndicator(
                  strokeWidth: 2,
                  color: palette.gold,
                  backgroundColor: palette.border,
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text('Loading bases…', style: context.typography.cardTitle),
                    const SizedBox(height: 2),
                    Text(
                      'Preparing rights-cleared layouts…',
                      style: context.typography.cardSubtitle,
                    ),
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: 22),
          const FortiqShimmer(
            borderRadius: BorderRadius.all(Radius.circular(12)),
            child: SizedBox(height: 44),
          ),
          const SizedBox(height: 12),
          Row(
            children: [
              for (var i = 0; i < 4; i++) ...[
                const Expanded(
                  child: FortiqShimmer(
                    borderRadius: BorderRadius.all(Radius.circular(10)),
                    child: SizedBox(height: 36),
                  ),
                ),
                if (i < 3) const SizedBox(width: 8),
              ],
            ],
          ),
          const SizedBox(height: 18),
          const FortiqShimmer(
            borderRadius: BorderRadius.all(Radius.circular(16)),
            child: SizedBox(height: 280),
          ),
          const SizedBox(height: 20),
          Row(
            children: [
              for (var i = 0; i < 3; i++) ...[
                const Expanded(
                  child: FortiqShimmer(
                    borderRadius: BorderRadius.all(Radius.circular(12)),
                    child: SizedBox(height: 46),
                  ),
                ),
                if (i < 2) const SizedBox(width: 8),
              ],
            ],
          ),
          const SizedBox(height: 20),
          const Row(
            children: [
              Expanded(
                child: FortiqShimmer(
                  borderRadius: BorderRadius.all(Radius.circular(14)),
                  child: SizedBox(height: 170),
                ),
              ),
              SizedBox(width: 12),
              Expanded(
                child: FortiqShimmer(
                  borderRadius: BorderRadius.all(Radius.circular(14)),
                  child: SizedBox(height: 170),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

/// Branded empty/status tab with optional primary/secondary actions.
class PlaceholderTab extends StatelessWidget {
  const PlaceholderTab({
    super.key,
    required this.title,
    required this.message,
    this.action,
  });

  final String title;
  final String message;
  final Widget? action;

  @override
  Widget build(BuildContext context) {
    return TabPage(
      child: SafeArea(
        child: Center(
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 36),
            child: FortiqEntrance(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Container(
                    width: 84,
                    height: 84,
                    decoration: BoxDecoration(
                      color: context.palette.card,
                      borderRadius: BorderRadius.circular(24),
                      border: Border.all(color: context.palette.border),
                    ),
                    child: const Center(
                      child: FortiqEmblem(width: 40, height: 52),
                    ),
                  ),
                  const SizedBox(height: 20),
                  Text(title, style: context.typography.screenTitle),
                  const SizedBox(height: 8),
                  Text(
                    message,
                    style: context.typography.cardSubtitle.copyWith(height: 1.5),
                    textAlign: TextAlign.center,
                  ),
                  if (action != null) ...[
                    const SizedBox(height: 20),
                    action!,
                  ],
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}
