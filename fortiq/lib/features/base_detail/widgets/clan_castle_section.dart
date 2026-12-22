import 'package:flutter/material.dart';

import '../../../app/theme/app_palette.dart';
import '../../../app/theme/app_typography.dart';
import '../../../core/icons/fortiq_icons.dart';
import '../../../core/widgets/fortiq_motion.dart';
import '../../../core/widgets/troop_glyph.dart';
import '../../../data/models/base_layout.dart';
import '../../../data/models/clan_castle_defence.dart';
import 'expandable_info_section.dart';

/// Defending Clan Castle panel with animated housing-space fill bars,
/// geometric troop glyphs, exact wiki behaviour copy, and honest empty state.
class ClanCastleSection extends StatelessWidget {
  const ClanCastleSection({
    super.key,
    required this.base,
    required this.dataset,
  });

  final BaseLayout base;
  final ClanCastleDataset? dataset;

  static const String emptyStateMessage =
      'No verified defensive Clan Castle composition has been added for this '
      'base yet.';

  @override
  Widget build(BuildContext context) {
    final data = dataset;
    final townHall = base.hallLevel;
    final capacity = townHall == null ? null : data?.capacityFor(townHall);
    final compositions = townHall == null || data == null
        ? const <ClanCastleComposition>[]
        : data.compositionsFor(townHall);

    return ExpandableInfoSection(
      sectionKey: const Key('clan-castle-section'),
      title: 'Defending Clan Castle',
      subtitle: compositions.isEmpty
          ? 'No published composition for this Town Hall.'
          : '${compositions.length} published composition'
              '${compositions.length == 1 ? '' : 's'} for this Town Hall.',
      badge: _badge(townHall, capacity),
      icon: FortiqIcons.castle,
      children: [
        const InfoGroupHeading(title: 'Capacity'),
        InfoLine(
          label: 'Town Hall',
          value: townHall == null ? 'Unavailable' : 'Town Hall $townHall',
          evidence: 'Source',
          unavailable: townHall == null,
        ),
        InfoLine(
          label: 'Clan Castle level',
          value: capacity?.clanCastleLevel == null
              ? 'Unavailable'
              : 'Level ${capacity!.clanCastleLevel}',
          evidence: capacity == null ? null : 'Source',
          unavailable: capacity?.clanCastleLevel == null,
        ),
        InfoLine(
          label: 'Housing capacity',
          value: capacity?.housingCapacity == null
              ? 'Unavailable'
              : '${capacity!.housingCapacity} housing spaces',
          evidence: capacity == null ? null : 'Source',
          unavailable: capacity?.housingCapacity == null,
        ),
        InfoLine(
          label: 'Capacity evidence',
          value: capacity?.evidenceStatus ?? 'Unavailable',
          evidence: capacity == null ? null : 'Source',
          unavailable: capacity == null,
        ),
        const SizedBox(height: 10),
        Container(
          padding: const EdgeInsets.all(10),
          decoration: BoxDecoration(
            color: context.palette.surface,
            borderRadius: BorderRadius.circular(10),
            border: Border.all(color: context.palette.border),
          ),
          child: Text(
            'A Clash of Clans share link does not include the defending troops. '
            'The compositions below are published Clan Castle presets for this '
            'Town Hall — they are not a reading of this layout’s Clan Castle.',
            style: context.typography.cardSubtitle.copyWith(height: 1.45),
          ),
        ),
        if (compositions.isEmpty) ...[
          const SizedBox(height: 14),
          Text(
            emptyStateMessage,
            key: const Key('clan-castle-empty'),
            style: context.typography.cardSubtitle.copyWith(
              height: 1.5,
              color: context.palette.textSecondary,
              fontStyle: FontStyle.italic,
            ),
          ),
        ] else ...[
          for (final composition in compositions)
            Padding(
              padding: const EdgeInsets.only(top: 14),
              child: _CompositionCard(
                composition: composition,
                dataset: data,
              ),
            ),
        ],
        const SizedBox(height: 12),
        Container(
          padding: const EdgeInsets.all(12),
          decoration: BoxDecoration(
            color: context.palette.surface,
            borderRadius: BorderRadius.circular(10),
            border: Border.all(color: context.palette.border),
          ),
          child: Text(
            'Clan Castle behaviour, from the Clash of Clans Wiki: housed troops '
            'deploy lowest housing space first; troops with the same housing '
            'space deploy in an internal order, with troops added to the game '
            'earlier leaving first, and lower levels of the same troop leaving '
            'before higher ones. Guard Mode makes the housed troops defend the '
            'village; Sleep Mode keeps them safe. Heroes use a Hero Banner and '
            'occupy no housing space; the Hero Hall grants up to four Hero '
            'Slots, which take the form of Hero Banners when defending from '
            'Town Hall 7.',
            style: context.typography.cardTime.copyWith(
              height: 1.5,
              color: context.palette.textSecondary,
            ),
          ),
        ),
      ],
    );
  }

  static String _badge(int? townHall, ClanCastleCapacity? capacity) {
    if (townHall == null) return 'No TH';
    final housing = capacity?.housingCapacity;
    if (housing == null) return 'TH $townHall';
    return 'TH $townHall · $housing';
  }
}

class _CompositionCard extends StatelessWidget {
  const _CompositionCard({required this.composition, required this.dataset});

  final ClanCastleComposition composition;
  final ClanCastleDataset? dataset;

  @override
  Widget build(BuildContext context) {
    final total = composition.totalHousingSpace;
    final capacity = composition.capacityHousingSpace;
    final remaining =
        (total != null && capacity != null) ? capacity - total : null;
    final fill = (total != null && capacity != null && capacity > 0)
        ? (total / capacity).clamp(0.0, 1.0)
        : 0.0;

    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: context.palette.surface,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: context.palette.border),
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
              _VerificationTag(status: composition.verificationStatus),
            ],
          ),
          const SizedBox(height: 4),
          Text(
            composition.purpose,
            style: context.typography.cardSubtitle.copyWith(height: 1.45),
          ),
          const SizedBox(height: 12),
          for (final unit in composition.units)
            _UnitRow(unit: unit, dataset: dataset),
          const SizedBox(height: 10),
          _TotalRow(
            total: total,
            capacity: capacity,
            remaining: remaining,
            fill: fill,
          ),
          if (composition.explanation != null &&
              composition.explanation!.trim().isNotEmpty) ...[
            const SizedBox(height: 10),
            Text(
              composition.explanation!,
              style: context.typography.cardSubtitle.copyWith(height: 1.5),
            ),
          ],
          const SizedBox(height: 6),
          InfoLine(
            label: 'Spell recommendation',
            value: composition.spellRecommendation ?? 'Unavailable',
            unavailable: composition.spellRecommendation == null,
          ),
          InfoLine(
            label: 'Siege machine',
            value: composition.siegeMachine ?? 'Unavailable',
            unavailable: composition.siegeMachine == null,
          ),
          const SizedBox(height: 6),
          Text(
            'Source: ${composition.sourceRefs.isEmpty ? 'not stated' : composition.sourceRefs.join(', ')}',
            style: context.typography.cardTime.copyWith(height: 1.45),
          ),
        ],
      ),
    );
  }
}

class _UnitRow extends StatelessWidget {
  const _UnitRow({required this.unit, required this.dataset});

  final ClanCastleCompositionUnit unit;
  final ClanCastleDataset? dataset;

  @override
  Widget build(BuildContext context) {
    final troop = dataset?.troop(unit.troopId);
    final name = troop?.name ?? unit.troopId;
    final housing = troop?.housingSpace;
    return Padding(
      padding: const EdgeInsets.only(bottom: 8),
      child: Row(
        children: [
          TroopGlyph(troopId: unit.troopId, kind: troop?.kind, size: 28),
          const SizedBox(width: 10),
          Expanded(
            child: Text(
              name,
              style: context.typography.cardSubtitle.copyWith(
                color: context.palette.textPrimary,
                fontWeight: FontWeight.w500,
              ),
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
            ),
          ),
          const SizedBox(width: 8),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 3),
            decoration: BoxDecoration(
              color: context.palette.card,
              borderRadius: BorderRadius.circular(6),
              border: Border.all(color: context.palette.border),
            ),
            child: Text(
              '×${unit.quantity}',
              style: context.typography.statStrong,
            ),
          ),
          const SizedBox(width: 10),
          SizedBox(
            width: 48,
            child: Text(
              housing == null ? '—' : '$housing sp.',
              textAlign: TextAlign.right,
              style: context.typography.statLabel,
            ),
          ),
        ],
      ),
    );
  }
}

class _TotalRow extends StatelessWidget {
  const _TotalRow({
    required this.total,
    required this.capacity,
    required this.remaining,
    required this.fill,
  });

  final int? total;
  final int? capacity;
  final int? remaining;
  final double fill;

  @override
  Widget build(BuildContext context) {
    final text = total == null || capacity == null
        ? 'Housing total unavailable'
        : '$total of $capacity housing spaces used';
    return Container(
      padding: const EdgeInsets.all(10),
      decoration: BoxDecoration(
        color: context.palette.goldWash10,
        borderRadius: BorderRadius.circular(9),
      ),
      child: Column(
        children: [
          Row(
            children: [
              Expanded(
                child: Text(text, style: context.typography.statLabel),
              ),
              if (remaining != null)
                Text(
                  remaining == 0
                      ? 'Capacity filled'
                      : '$remaining sp. remaining',
                  style: context.typography.statLabel.copyWith(
                    color: context.palette.gold,
                    fontWeight: FontWeight.w700,
                  ),
                ),
            ],
          ),
          if (total != null && capacity != null && capacity! > 0) ...[
            const SizedBox(height: 8),
            ClipRRect(
              borderRadius: BorderRadius.circular(4),
              child: TweenAnimationBuilder<double>(
                tween: Tween<double>(begin: 0, end: fill),
                duration: FortiqMotion.of(context, FortiqMotion.emphasized),
                curve: FortiqMotion.easeOut,
                builder: (context, value, _) => LinearProgressIndicator(
                  value: value,
                  minHeight: 6,
                  color: remaining == 0
                      ? context.palette.success
                      : context.palette.gold,
                  backgroundColor: context.palette.card,
                ),
              ),
            ),
          ],
        ],
      ),
    );
  }
}

class _VerificationTag extends StatelessWidget {
  const _VerificationTag({required this.status});

  final String status;

  @override
  Widget build(BuildContext context) {
    final label = switch (status) {
      'source-published' => 'Published',
      'fortiq-inferred' => 'Inferred',
      _ => 'Unverified',
    };
    final colour = switch (status) {
      'source-published' => context.palette.success,
      'fortiq-inferred' => context.palette.gold,
      _ => context.palette.textSecondary,
    };
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
      decoration: BoxDecoration(
        color: colour.withValues(alpha: 0.14),
        borderRadius: BorderRadius.circular(6),
      ),
      child: Text(
        label,
        style: context.typography.statLabel.copyWith(
          color: colour,
          fontWeight: FontWeight.w700,
        ),
      ),
    );
  }
}
