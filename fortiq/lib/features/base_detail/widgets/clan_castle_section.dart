import 'package:flutter/material.dart';

import '../../../app/theme/app_palette.dart';
import '../../../app/theme/app_typography.dart';
import '../../../core/widgets/troop_glyph.dart';
import '../../../data/models/base_layout.dart';
import '../../../data/models/clan_castle_defence.dart';
import 'expandable_info_section.dart';

/// The Defending Clan Castle panel.
///
/// A Clash of Clans share link does not carry the defending troops, so this
/// panel never claims to describe what sits inside this particular layout's
/// Clan Castle. It reports the verified housing-space capacity for this
/// base's Town Hall and the compositions published for that Town Hall, with
/// the source and verification level of every number.
class ClanCastleSection extends StatelessWidget {
  const ClanCastleSection({
    super.key,
    required this.base,
    required this.dataset,
  });

  final BaseLayout base;

  /// The versioned Clan Castle dataset, or null while it is unavailable.
  final ClanCastleDataset? dataset;

  /// The exact copy shown when no composition exists for this base.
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
      children: [
        InfoGroupHeading(title: 'Capacity'),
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
        Text(
          'A Clash of Clans share link does not include the defending troops. '
          'The compositions below are published Clan Castle presets for this '
          'Town Hall — they are not a reading of this layout’s Clan Castle.',
          style: context.typography.cardSubtitle.copyWith(height: 1.5),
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
        Text(
          'Clan Castle behaviour, from the Clash of Clans Wiki: housed troops '
          'deploy lowest housing space first; troops with the same housing '
          'space deploy in an internal order, with troops added to the game '
          'earlier leaving first, and lower levels of the same troop leaving '
          'before higher ones. Guard Mode makes the housed troops defend the '
          'village; Sleep Mode keeps them safe. Heroes use a Hero Banner and '
          'occupy no housing space; the Hero Hall grants up to four Hero '
          'Slots, which take the form of Hero Banners when defending from '
          'Town Hall 7.',
          style: context.typography.cardTime.copyWith(height: 1.5),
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
            totalStatus: composition.totalStatus,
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
          TroopGlyph(troopId: unit.troopId, kind: troop?.kind, size: 26),
          const SizedBox(width: 10),
          Expanded(
            child: Text(
              name,
              style: context.typography.cardSubtitle.copyWith(
                color: context.palette.textPrimary,
              ),
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
            ),
          ),
          const SizedBox(width: 8),
          Text(
            '×${unit.quantity}',
            style: context.typography.statStrong,
          ),
          const SizedBox(width: 10),
          SizedBox(
            width: 54,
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
    required this.totalStatus,
  });

  final int? total;
  final int? capacity;
  final int? remaining;
  final String totalStatus;

  @override
  Widget build(BuildContext context) {
    final text = total == null || capacity == null
        ? 'Housing total unavailable'
        : '$total of $capacity housing spaces used';
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
      decoration: BoxDecoration(
        color: context.palette.goldWash10,
        borderRadius: BorderRadius.circular(8),
      ),
      child: Row(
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
        color: context.palette.goldWash12,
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
