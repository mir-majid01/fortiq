import 'package:flutter/material.dart';

import '../../app/theme/app_palette.dart';
import '../../app/theme/app_typography.dart';
import '../../core/assets/clash_assets.dart';
import '../../core/icons/fortiq_icons.dart';
import '../../core/widgets/chips.dart';
import '../../core/widgets/fortiq_motion.dart';
import '../../core/widgets/state_scope.dart';
import '../../core/widgets/troop_glyph.dart';
import '../../data/models/base_layout.dart';
import '../../data/models/clan_castle_defence.dart';

/// Interactive Clan Castle Defence reference guide covering all verified Town
/// Hall levels (TH1–TH19), housing capacities, and published defensive presets.
class ClanCastleGuideScreen extends StatefulWidget {
  const ClanCastleGuideScreen({super.key, this.initialTownHall = 17});

  final int initialTownHall;

  static Route<void> route({int initialTownHall = 17}) => fortiqPageRoute<void>(
        builder: (_) => ClanCastleGuideScreen(initialTownHall: initialTownHall),
      );

  @override
  State<ClanCastleGuideScreen> createState() => _ClanCastleGuideScreenState();
}

class _ClanCastleGuideScreenState extends State<ClanCastleGuideScreen> {
  late int _selectedTh = widget.initialTownHall.clamp(1, 19);
  final _hallScroll = ScrollController();

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted || !_hallScroll.hasClients) return;
      final index = 19 - _selectedTh;
      final target = (index * 72.0 - 110.0).clamp(
        0.0,
        _hallScroll.position.maxScrollExtent,
      );
      _hallScroll.jumpTo(target);
    });
  }

  @override
  void dispose() {
    _hallScroll.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final state = StateScope.of(context);
    final dataset = state.clanCastleDataset;
    final palette = context.palette;

    final capacity = dataset?.capacityFor(_selectedTh);
    final compositions = dataset?.compositionsFor(_selectedTh) ?? const [];
    final maxCapacity = 60;
    final fraction = capacity?.housingCapacity == null
        ? 0.0
        : (capacity!.housingCapacity / maxCapacity).clamp(0.0, 1.0);

    return Scaffold(
      backgroundColor: palette.background,
      appBar: AppBar(
        backgroundColor: palette.background,
        foregroundColor: palette.textPrimary,
        elevation: 0,
        title: Text('Clan Castle Guide', style: context.typography.screenTitle),
        leading: IconButton(
          tooltip: 'Back',
          onPressed: () => Navigator.of(context).pop(),
          icon: FortiqIcon(
            FortiqIcons.chevronLeft,
            size: 20,
            color: palette.textPrimary,
          ),
        ),
      ),
      body: SafeArea(
        child: dataset == null
            ? Center(
                child: Padding(
                  padding: const EdgeInsets.all(32),
                  child: Text(
                    'Clan Castle reference data is unavailable right now.',
                    style: context.typography.cardSubtitle,
                    textAlign: TextAlign.center,
                  ),
                ),
              )
            : ListView(
                padding: const EdgeInsets.fromLTRB(0, 4, 0, 36),
                children: [
                  Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 20),
                    child: Text(
                      'Verified Clan Castle levels, housing-space capacities, '
                      'and published defensive presets from the Clash of Clans '
                      'Wiki.',
                      style:
                          context.typography.cardSubtitle.copyWith(height: 1.5),
                    ),
                  ),
                  const SizedBox(height: 14),
                  SizedBox(
                    height: 46,
                    child: ListView.separated(
                      controller: _hallScroll,
                      scrollDirection: Axis.horizontal,
                      padding: const EdgeInsets.symmetric(horizontal: 20),
                      itemCount: 19,
                      separatorBuilder: (_, __) => const SizedBox(width: 8),
                      itemBuilder: (context, i) {
                        final th = 19 - i;
                        final hasPreset =
                            dataset.compositionsFor(th).isNotEmpty;
                        return Center(
                          child: Stack(
                            clipBehavior: Clip.none,
                            children: [
                              HallChip(
                                label: 'TH $th',
                                selected: th == _selectedTh,
                                leading: HallIconImage(
                                  village: Village.home,
                                  level: th,
                                  size: 19,
                                ),
                                onTap: () => setState(() => _selectedTh = th),
                              ),
                              if (hasPreset)
                                Positioned(
                                  right: 5,
                                  top: 5,
                                  child: Container(
                                    width: 5,
                                    height: 5,
                                    decoration: BoxDecoration(
                                      color: palette.success,
                                      shape: BoxShape.circle,
                                    ),
                                  ),
                                ),
                            ],
                          ),
                        );
                      },
                    ),
                  ),
                  const SizedBox(height: 6),
                  Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 20),
                    child: Row(
                      children: [
                        Container(
                          width: 6,
                          height: 6,
                          decoration: BoxDecoration(
                            color: palette.success,
                            shape: BoxShape.circle,
                          ),
                        ),
                        const SizedBox(width: 6),
                        Text(
                          'Green dot indicates published defensive presets',
                          style: context.typography.cardSubtitle
                              .copyWith(fontSize: 11),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 16),
                  Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 20),
                    child: AnimatedSwitcher(
                      duration: FortiqMotion.of(context, FortiqMotion.fast),
                      child: Container(
                        key: ValueKey<int>(_selectedTh),
                        padding: const EdgeInsets.all(18),
                        decoration: BoxDecoration(
                          color: palette.card,
                          borderRadius: BorderRadius.circular(16),
                          border: Border.all(color: palette.border),
                        ),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Row(
                              children: [
                                Container(
                                  width: 44,
                                  height: 44,
                                  decoration: BoxDecoration(
                                    color: palette.goldWash12,
                                    borderRadius: BorderRadius.circular(12),
                                    border: Border.all(
                                      color: palette.gold.withValues(alpha: 0.3),
                                    ),
                                  ),
                                  child: Center(
                                    child: HallIconImage(
                                      village: Village.home,
                                      level: _selectedTh,
                                      size: 36,
                                      fallback: FortiqIcon(
                                        FortiqIcons.castle,
                                        size: 22,
                                        color: palette.gold,
                                      ),
                                    ),
                                  ),
                                ),
                                const SizedBox(width: 14),
                                Expanded(
                                  child: Column(
                                    crossAxisAlignment: CrossAxisAlignment.start,
                                    children: [
                                      Text(
                                        'Town Hall $_selectedTh',
                                        style: context.typography.featuredTitle,
                                      ),
                                      const SizedBox(height: 2),
                                      Text(
                                        capacity?.clanCastleLevel == null
                                            ? 'Unavailable'
                                            : capacity!.clanCastleLevel == 0
                                                ? 'Clan Castle not unlocked yet'
                                                : 'Unlocks Clan Castle Level '
                                                    '${capacity.clanCastleLevel}',
                                        style: context.typography.cardSubtitle,
                                      ),
                                    ],
                                  ),
                                ),
                                Container(
                                  padding: const EdgeInsets.symmetric(
                                      horizontal: 10, vertical: 6),
                                  decoration: BoxDecoration(
                                    color: palette.goldWash12,
                                    borderRadius: BorderRadius.circular(8),
                                  ),
                                  child: Text(
                                    '${capacity?.housingCapacity ?? 0} sp.',
                                    style: context.typography.hallBadge,
                                  ),
                                ),
                              ],
                            ),
                            const SizedBox(height: 16),
                            Row(
                              mainAxisAlignment: MainAxisAlignment.spaceBetween,
                              children: [
                                Text(
                                  'Housing capacity vs max (60)',
                                  style: context.typography.statLabel,
                                ),
                                Text(
                                  '${capacity?.housingCapacity ?? 0} / $maxCapacity',
                                  style: context.typography.statStrong.copyWith(
                                    color: palette.gold,
                                  ),
                                ),
                              ],
                            ),
                            const SizedBox(height: 8),
                            ClipRRect(
                              borderRadius: BorderRadius.circular(5),
                              child: TweenAnimationBuilder<double>(
                                tween: Tween<double>(begin: 0, end: fraction),
                                duration: FortiqMotion.of(
                                  context,
                                  FortiqMotion.emphasized,
                                ),
                                curve: FortiqMotion.easeOut,
                                builder: (context, value, _) =>
                                    LinearProgressIndicator(
                                  value: value,
                                  minHeight: 8,
                                  color: palette.gold,
                                  backgroundColor: palette.surface,
                                ),
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                  ),
                  const SizedBox(height: 20),
                  Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 20),
                    child: Text(
                      'Defensive compositions',
                      style: context.typography.sectionTitle,
                    ),
                  ),
                  const SizedBox(height: 10),
                  if (compositions.isEmpty)
                    Padding(
                      padding: const EdgeInsets.symmetric(horizontal: 20),
                      child: Container(
                        padding: const EdgeInsets.all(18),
                        decoration: BoxDecoration(
                          color: palette.surface,
                          borderRadius: BorderRadius.circular(14),
                          border: Border.all(color: palette.border),
                        ),
                        child: Text(
                          'No verified defensive Clan Castle composition has '
                          'been added for this Town Hall yet.',
                          style: context.typography.cardSubtitle
                              .copyWith(height: 1.5, fontStyle: FontStyle.italic),
                        ),
                      ),
                    )
                  else
                    for (final comp in compositions)
                      Padding(
                        padding: const EdgeInsets.fromLTRB(20, 0, 20, 12),
                        child: _GuideCompositionCard(
                          composition: comp,
                          dataset: dataset,
                        ),
                      ),
                  const SizedBox(height: 12),
                  Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 20),
                    child: Container(
                      padding: const EdgeInsets.all(16),
                      decoration: BoxDecoration(
                        color: palette.surface,
                        borderRadius: BorderRadius.circular(14),
                        border: Border.all(color: palette.border),
                      ),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            'Deployment & hero rules',
                            style: context.typography.cardTitle,
                          ),
                          const SizedBox(height: 10),
                          _RuleRow(
                            text:
                                'Lowest housing-space troops exit first; ties '
                                'follow internal game ID order, then lowest '
                                'level first.',
                          ),
                          _RuleRow(
                            text:
                                'Guard Mode deploys housed troops on defence; '
                                'Sleep Mode keeps them safe.',
                          ),
                          _RuleRow(
                            text:
                                'Heroes use a Hero Banner (available from TH7) '
                                'and never consume Clan Castle housing space.',
                          ),
                        ],
                      ),
                    ),
                  ),
                ],
              ),
      ),
    );
  }
}

class _RuleRow extends StatelessWidget {
  const _RuleRow({required this.text});

  final String text;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 8),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Padding(
            padding: const EdgeInsets.only(top: 6, right: 10),
            child: Container(
              width: 5,
              height: 5,
              decoration: BoxDecoration(
                color: context.palette.gold,
                shape: BoxShape.circle,
              ),
            ),
          ),
          Expanded(
            child: Text(
              text,
              style: context.typography.cardSubtitle.copyWith(height: 1.45),
            ),
          ),
        ],
      ),
    );
  }
}

class _GuideCompositionCard extends StatelessWidget {
  const _GuideCompositionCard({
    required this.composition,
    required this.dataset,
  });

  final ClanCastleComposition composition;
  final ClanCastleDataset dataset;

  @override
  Widget build(BuildContext context) {
    final palette = context.palette;
    final total = composition.totalHousingSpace ?? 0;
    final cap = composition.capacityHousingSpace ?? 1;
    final fill = (total / cap).clamp(0.0, 1.0);
    final isPublished = composition.verificationStatus == 'source-published';

    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: palette.card,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: palette.border),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Expanded(
                child: Text(
                  composition.title,
                  style: context.typography.cardTitle,
                ),
              ),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                decoration: BoxDecoration(
                  color: isPublished
                      ? palette.success.withValues(alpha: 0.14)
                      : palette.goldWash12,
                  borderRadius: BorderRadius.circular(6),
                ),
                child: Text(
                  isPublished ? 'Published' : 'Inferred',
                  style: context.typography.exploreBadge.copyWith(
                    color: isPublished ? palette.success : palette.gold,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 4),
          Text(
            composition.purpose,
            style: context.typography.cardSubtitle.copyWith(height: 1.45),
          ),
          const SizedBox(height: 12),
          for (final unit in composition.units)
            Padding(
              padding: const EdgeInsets.only(bottom: 8),
              child: Row(
                children: [
                  TroopGlyph(
                    troopId: unit.troopId,
                    kind: dataset.troop(unit.troopId)?.kind,
                    size: 28,
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: Text(
                      dataset.troop(unit.troopId)?.name ?? unit.troopId,
                      style: context.typography.resultName,
                    ),
                  ),
                  Text('×${unit.quantity}', style: context.typography.statStrong),
                  const SizedBox(width: 10),
                  SizedBox(
                    width: 52,
                    child: Text(
                      dataset.troop(unit.troopId)?.housingSpace == null
                          ? '—'
                          : '${dataset.troop(unit.troopId)!.housingSpace} sp.',
                      textAlign: TextAlign.right,
                      style: context.typography.statLabel,
                    ),
                  ),
                ],
              ),
            ),
          const SizedBox(height: 8),
          ClipRRect(
            borderRadius: BorderRadius.circular(4),
            child: LinearProgressIndicator(
              value: fill,
              minHeight: 6,
              color: isPublished ? palette.success : palette.gold,
              backgroundColor: palette.surface,
            ),
          ),
          const SizedBox(height: 6),
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text(
                '$total of $cap spaces used',
                style: context.typography.statLabel,
              ),
              Text(
                total == cap ? 'Capacity filled' : '${cap - total} sp. left',
                style: context.typography.statLabel.copyWith(
                  color: palette.gold,
                  fontWeight: FontWeight.w700,
                ),
              ),
            ],
          ),
          if (composition.explanation != null &&
              composition.explanation!.trim().isNotEmpty) ...[
            const SizedBox(height: 10),
            Text(
              composition.explanation!,
              style: context.typography.cardSubtitle.copyWith(height: 1.5),
            ),
          ],
        ],
      ),
    );
  }
}
