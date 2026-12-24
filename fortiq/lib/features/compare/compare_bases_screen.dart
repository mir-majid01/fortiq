import 'package:flutter/material.dart';

import '../../app/theme/app_palette.dart';
import '../../app/theme/app_typography.dart';
import '../../core/icons/fortiq_icons.dart';
import '../../core/widgets/badges.dart';
import '../../core/widgets/buttons.dart';
import '../../core/widgets/fortiq_motion.dart';
import '../../core/widgets/game_actions.dart';
import '../../core/widgets/state_scope.dart';
import '../../data/models/base_layout.dart';
import '../base_detail/base_detail_screen.dart';
import '../base_preview/layout_preview.dart';

/// Side-by-side comparison screen for two pinned layouts.
class CompareBasesScreen extends StatelessWidget {
  const CompareBasesScreen({super.key});

  static Route<void> route() => fortiqPageRoute<void>(
        builder: (_) => const CompareBasesScreen(),
      );

  @override
  Widget build(BuildContext context) {
    final state = StateScope.of(context);
    final bases = state.compareBases;
    final palette = context.palette;

    return Scaffold(
      backgroundColor: palette.background,
      appBar: AppBar(
        backgroundColor: palette.background,
        foregroundColor: palette.textPrimary,
        elevation: 0,
        title: Text('Compare bases', style: context.typography.screenTitle),
        leading: IconButton(
          tooltip: 'Back',
          onPressed: () => Navigator.of(context).pop(),
          icon: FortiqIcon(
            FortiqIcons.chevronLeft,
            size: 20,
            color: palette.textPrimary,
          ),
        ),
        actions: [
          if (bases.isNotEmpty)
            TextButton(
              onPressed: () {
                state.clearCompare();
                Navigator.of(context).pop();
              },
              child: Text(
                'Clear',
                style: context.typography.sectionAction,
              ),
            ),
        ],
      ),
      body: SafeArea(
        child: bases.length < 2
            ? Center(
                child: Padding(
                  padding: const EdgeInsets.all(36),
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Container(
                        width: 68,
                        height: 68,
                        decoration: BoxDecoration(
                          color: palette.card,
                          borderRadius: BorderRadius.circular(20),
                          border: Border.all(color: palette.border),
                        ),
                        child: Center(
                          child: FortiqIcon(
                            FortiqIcons.compare,
                            size: 28,
                            color: palette.gold,
                          ),
                        ),
                      ),
                      const SizedBox(height: 16),
                      Text(
                        bases.isEmpty
                            ? 'Select 2 bases to compare'
                            : 'Select 1 more base',
                        style: context.typography.sectionTitle,
                      ),
                      const SizedBox(height: 8),
                      Text(
                        'Open any layout and tap Compare to pin it side by '
                        'side.',
                        style: context.typography.cardSubtitle
                            .copyWith(height: 1.5),
                        textAlign: TextAlign.center,
                      ),
                    ],
                  ),
                ),
              )
            : _CompareBody(left: bases[0], right: bases[1]),
      ),
    );
  }
}

class _CompareBody extends StatelessWidget {
  const _CompareBody({required this.left, required this.right});

  final BaseLayout left;
  final BaseLayout right;

  @override
  Widget build(BuildContext context) {
    final state = StateScope.of(context);
    final li = state.intelligenceFor(left);
    final ri = state.intelligenceFor(right);
    final ccDataset = state.clanCastleDataset;
    final lcc = left.hallLevel == null
        ? null
        : ccDataset?.capacityFor(left.hallLevel!);
    final rcc = right.hallLevel == null
        ? null
        : ccDataset?.capacityFor(right.hallLevel!);

    return ListView(
      padding: const EdgeInsets.fromLTRB(16, 8, 16, 36),
      children: [
        Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Expanded(child: _PreviewColumn(base: left)),
            const SizedBox(width: 10),
            Expanded(child: _PreviewColumn(base: right)),
          ],
        ),
        const SizedBox(height: 18),
        _CompareRow(
          label: 'Village & hall',
          left: '${left.village.label} · ${left.hallBadge}',
          right: '${right.village.label} · ${right.hallBadge}',
        ),
        _CompareRow(
          label: 'OpenLayout slot',
          left: left.layoutSlotLabel ?? 'Unavailable',
          right: right.layoutSlotLabel ?? 'Unavailable',
        ),
        _CompareRow(
          label: 'Categories',
          left: left.categoriesLabel,
          right: right.categoriesLabel,
        ),
        _CompareRow(
          label: 'Layout style',
          left: left.layoutStyle.isEmpty ? 'Unavailable' : left.layoutStyle,
          right: right.layoutStyle.isEmpty ? 'Unavailable' : right.layoutStyle,
        ),
        _CompareRow(
          label: 'Source',
          left: left.sourceDisplayName,
          right: right.sourceDisplayName,
        ),
        _CompareRow(
          label: 'Intelligence',
          left: li.verificationStatus.display,
          right: ri.verificationStatus.display,
        ),
        _CompareRow(
          label: 'Defended strategies',
          left: li.resistedAttackStrategies.display.join(', '),
          right: ri.resistedAttackStrategies.display.join(', '),
        ),
        _CompareRow(
          label: 'Clan Castle',
          left: lcc?.housingCapacity == null
              ? 'Unavailable'
              : 'Lv. ${lcc!.clanCastleLevel} · ${lcc.housingCapacity} sp.',
          right: rcc?.housingCapacity == null
              ? 'Unavailable'
              : 'Lv. ${rcc!.clanCastleLevel} · ${rcc.housingCapacity} sp.',
        ),
        _CompareRow(
          label: 'Added',
          left: left.compactDateLabel ?? left.updatedText,
          right: right.compactDateLabel ?? right.updatedText,
        ),
        _CompareRow(
          label: 'Tags',
          left: left.displayTags.isEmpty
              ? 'None'
              : left.displayTags.take(4).join(', '),
          right: right.displayTags.isEmpty
              ? 'None'
              : right.displayTags.take(4).join(', '),
        ),
        const SizedBox(height: 18),
        Row(
          children: [
            Expanded(
              child: PrimaryButton(
                label: 'Open left',
                height: 46,
                onTap: () => GameActions.openInGame(context, left),
              ),
            ),
            const SizedBox(width: 10),
            Expanded(
              child: PrimaryButton(
                label: 'Open right',
                height: 46,
                onTap: () => GameActions.openInGame(context, right),
              ),
            ),
          ],
        ),
      ],
    );
  }
}

class _PreviewColumn extends StatelessWidget {
  const _PreviewColumn({required this.base});

  final BaseLayout base;

  @override
  Widget build(BuildContext context) {
    final palette = context.palette;
    return FortiqPressable(
      onTap: () => Navigator.of(context).push(
        BaseDetailScreen.route(base: base),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          AspectRatio(
            aspectRatio: 1.0,
            child: Container(
              decoration: BoxDecoration(
                color: palette.card,
                borderRadius: BorderRadius.circular(14),
                border: Border.all(color: palette.border),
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
          ),
          const SizedBox(height: 8),
          Text(
            base.name,
            style: context.typography.resultName,
            maxLines: 2,
            overflow: TextOverflow.ellipsis,
          ),
        ],
      ),
    );
  }
}

class _CompareRow extends StatelessWidget {
  const _CompareRow({
    required this.label,
    required this.left,
    required this.right,
  });

  final String label;
  final String left;
  final String right;

  @override
  Widget build(BuildContext context) {
    final palette = context.palette;
    final differs = left != right;
    return Container(
      margin: const EdgeInsets.only(bottom: 8),
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: palette.card,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(
          color: differs
              ? palette.gold.withValues(alpha: 0.25)
              : palette.border,
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            label.toUpperCase(),
            style: context.typography.filterGroup.copyWith(
              fontSize: 10,
              letterSpacing: 1.0,
              color: differs ? palette.gold : palette.textSecondary,
            ),
          ),
          const SizedBox(height: 6),
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Expanded(
                child: Text(
                  left,
                  style: context.typography.cardSubtitle.copyWith(
                    color: left == 'Unavailable'
                        ? palette.textSecondary
                        : palette.textPrimary,
                    height: 1.35,
                  ),
                ),
              ),
              Container(
                width: 1,
                height: 22,
                margin: const EdgeInsets.symmetric(horizontal: 10),
                color: palette.border,
              ),
              Expanded(
                child: Text(
                  right,
                  style: context.typography.cardSubtitle.copyWith(
                    color: right == 'Unavailable'
                        ? palette.textSecondary
                        : palette.textPrimary,
                    height: 1.35,
                  ),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}
