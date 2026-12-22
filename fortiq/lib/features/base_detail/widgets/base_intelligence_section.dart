import 'package:flutter/material.dart';

import '../../../app/theme/app_palette.dart';
import '../../../core/icons/fortiq_icons.dart';
import '../../../data/models/base_intelligence.dart';
import 'expandable_info_section.dart';

/// Base Intelligence panel with colour-coded provenance badges and summary chips.
class BaseIntelligenceSection extends StatelessWidget {
  const BaseIntelligenceSection({super.key, required this.intelligence});

  final BaseIntelligence intelligence;

  @override
  Widget build(BuildContext context) {
    final badge = _badge(intelligence);
    final badgeColor = switch (badge) {
      'Reviewed' => context.palette.gold,
      'Creator' => context.palette.success,
      _ => context.palette.textSecondary,
    };

    return ExpandableInfoSection(
      sectionKey: const Key('base-intelligence-section'),
      title: 'Base Intelligence',
      subtitle: _subtitle(intelligence),
      badge: badge,
      badgeColor: badgeColor,
      icon: FortiqIcons.sparkle,
      children: [
        const InfoGroupHeading(title: 'Identification'),
        InfoLine(
          label: 'Base name',
          value: intelligence.baseName.display,
          evidence: _tag(intelligence.baseName.provenance),
          unavailable: !intelligence.baseName.isAvailable,
        ),
        InfoLine(
          label: 'Base ID',
          value: intelligence.baseId,
          evidence: _tag(intelligence.baseName.provenance),
        ),
        InfoLine(
          label: 'Hall level',
          value: intelligence.hallLevel.display,
          evidence: _tag(intelligence.hallLevel.provenance),
          unavailable: !intelligence.hallLevel.isAvailable,
        ),
        InfoLine(
          label: 'Village type',
          value: intelligence.villageType.display,
          evidence: _tag(intelligence.villageType.provenance),
          unavailable: !intelligence.villageType.isAvailable,
        ),
        InfoLine(
          label: 'Category',
          value: intelligence.category.display,
          evidence: _tag(intelligence.category.provenance),
          unavailable: !intelligence.category.isAvailable,
        ),
        InfoLine(
          label: 'Source',
          value: intelligence.source.display,
          evidence: _tag(intelligence.source.provenance),
          unavailable: !intelligence.source.isAvailable,
        ),
        InfoLine(
          label: 'Creator',
          value: intelligence.creator.display,
          evidence: _tag(intelligence.creator.provenance),
          unavailable: !intelligence.creator.isAvailable,
        ),
        const InfoGroupHeading(title: 'Design'),
        InfoLine(
          label: 'Layout archetype',
          value: intelligence.layoutArchetype.display,
          evidence: _tag(intelligence.layoutArchetype.provenance),
          unavailable: !intelligence.layoutArchetype.isAvailable,
        ),
        InfoLine(
          label: 'Defensive strategy',
          value: intelligence.defensiveStrategy.display,
          evidence: _tag(intelligence.defensiveStrategy.provenance),
          unavailable: !intelligence.defensiveStrategy.isAvailable,
        ),
        InfoLine(
          label: 'Town Hall placement',
          value: intelligence.townHallPlacement.display,
          evidence: _tag(intelligence.townHallPlacement.provenance),
          unavailable: !intelligence.townHallPlacement.isAvailable,
        ),
        InfoLine(
          label: 'Defensive positioning',
          value: intelligence.defensivePositioning.display,
          evidence: _tag(intelligence.defensivePositioning.provenance),
          unavailable: !intelligence.defensivePositioning.isAvailable,
        ),
        InfoLine(
          label: 'Compartment / pathing',
          value: intelligence.compartmentPathing.display,
          evidence: _tag(intelligence.compartmentPathing.provenance),
          unavailable: !intelligence.compartmentPathing.isAvailable,
        ),
        const InfoGroupHeading(title: 'Strategy'),
        InfoList(
          label: 'Intended use',
          values: intelligence.intendedUse.values,
          evidence: _tag(intelligence.intendedUse.provenance),
        ),
        InfoList(
          label: 'Defensive priorities',
          values: intelligence.defensivePriorities.values,
          evidence: _tag(intelligence.defensivePriorities.provenance),
        ),
        InfoList(
          label: 'Resisted attack strategies',
          values: intelligence.resistedAttackStrategies.values,
          evidence: _tag(intelligence.resistedAttackStrategies.provenance),
        ),
        const InfoGroupHeading(title: 'Assessment'),
        InfoList(
          label: 'Strengths',
          values: intelligence.strengths.values,
          evidence: _tag(intelligence.strengths.provenance),
        ),
        InfoList(
          label: 'Weaknesses',
          values: intelligence.weaknesses.values,
          evidence: _tag(intelligence.weaknesses.provenance),
        ),
        InfoList(
          label: 'Vulnerabilities',
          values: intelligence.vulnerabilities.values,
          evidence: _tag(intelligence.vulnerabilities.provenance),
        ),
        InfoList(
          label: 'Placement considerations',
          values: intelligence.placementConsiderations.values,
          evidence: _tag(intelligence.placementConsiderations.provenance),
        ),
        const InfoGroupHeading(title: 'Design explanation'),
        InfoLine(
          label: 'Summary',
          value: intelligence.designExplanation.display,
          evidence: _tag(intelligence.designExplanation.provenance),
          unavailable: !intelligence.designExplanation.isAvailable,
        ),
        InfoLine(
          label: 'Verification',
          value: intelligence.verificationStatus.display,
          evidence: _tag(intelligence.verificationStatus.provenance),
          unavailable: !intelligence.verificationStatus.isAvailable,
        ),
      ],
    );
  }

  static String _subtitle(BaseIntelligence intelligence) {
    if (intelligence.hasCuratedIntelligence) {
      return 'Reviewed by Fortiq against the source record.';
    }
    if (intelligence.defensiveStrategy.provenance ==
        IntelligenceProvenance.creatorSupplied) {
      return 'Taken from the creator’s own description.';
    }
    return 'Taken from the source catalogue. Unknown facts stay unavailable.';
  }

  static String _badge(BaseIntelligence intelligence) {
    if (intelligence.hasCuratedIntelligence) return 'Reviewed';
    if (intelligence.defensiveStrategy.provenance ==
        IntelligenceProvenance.creatorSupplied) {
      return 'Creator';
    }
    if (intelligence.verificationStatus.provenance ==
        IntelligenceProvenance.sourceMetadata) {
      return 'Source';
    }
    return 'Limited';
  }

  static String? _tag(IntelligenceProvenance provenance) => switch (provenance) {
        IntelligenceProvenance.sourceMetadata => 'Source',
        IntelligenceProvenance.creatorSupplied => 'Creator',
        IntelligenceProvenance.fortiqReviewed => 'Reviewed',
        IntelligenceProvenance.unavailable => null,
      };
}
