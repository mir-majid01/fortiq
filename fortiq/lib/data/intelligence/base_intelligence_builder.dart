import '../models/base_intelligence.dart';
import '../models/base_layout.dart';
import 'intelligence_repository.dart';

/// Builds evidence-backed intelligence for [base].
///
/// Curated evidence takes precedence over creator-supplied evidence, which
/// takes precedence over source metadata. Unsupported facts remain unavailable.
BaseIntelligence buildBaseIntelligence({
  required BaseLayout base,
  BaseIntelligenceCurated? curated,
}) {
  final sourceIntendedUse = _deriveIntendedUse(base);
  final sourcePriorities = _deriveDefensivePriorities(base);
  final sourceResisted = _deriveResistedStrategies(base);
  final creatorStrategy = _parseDefensiveComposition(base.description);
  final curatedDetail = _curatedDetail(curated);

  final layoutArchetype = _curatedField(
    curated?.layoutArchetype,
    IntelligenceField(
      value: _nonEmpty(base.layoutStyle),
      provenance: IntelligenceProvenance.sourceMetadata,
    ),
    curatedDetail,
  );
  final defensiveStrategy = _curatedField(
    curated?.defensiveStrategy,
    creatorStrategy == null
        ? const IntelligenceField.unavailable()
        : IntelligenceField(
            value: creatorStrategy.sentence,
            provenance: IntelligenceProvenance.creatorSupplied,
            detail: _nonEmpty(base.sourceAttribution),
          ),
    curatedDetail,
  );
  final intendedUse = _curatedList(
    curated?.intendedUse,
    sourceIntendedUse,
    curatedDetail,
  );
  final defensivePriorities = _curatedList(
    curated?.defensivePriorities,
    sourcePriorities,
    curatedDetail,
  );
  final resistedAttackStrategies = _curatedList(
    curated?.resistedAttackStrategies,
    sourceResisted,
    curatedDetail,
  );

  final verificationStatus = _verificationStatus(
    base: base,
    curated: curated,
    creatorStrategy: creatorStrategy,
    layoutArchetype: layoutArchetype,
    intendedUse: intendedUse,
    defensivePriorities: defensivePriorities,
    resistedAttackStrategies: resistedAttackStrategies,
    curatedDetail: curatedDetail,
  );

  return BaseIntelligence(
    baseId: base.id,
    baseName: IntelligenceField(
      value: base.name,
      provenance: IntelligenceProvenance.sourceMetadata,
    ),
    hallLevel: IntelligenceField(
      value: base.hallFullName,
      provenance: IntelligenceProvenance.sourceMetadata,
      detail: base.hallLevel == null
          ? 'The upstream record does not state a hall level.'
          : null,
    ),
    villageType: IntelligenceField(
      value: base.village.label,
      provenance: IntelligenceProvenance.sourceMetadata,
    ),
    category: IntelligenceField(
      value: base.categoriesLabel,
      provenance: IntelligenceProvenance.sourceMetadata,
    ),
    source: IntelligenceField(
      value: _nonEmpty(base.sourceId),
      provenance: IntelligenceProvenance.sourceMetadata,
    ),
    creator: IntelligenceField(
      value: _nonEmpty(base.sourceAttribution),
      provenance: _nonEmpty(base.sourceAttribution) == null
          ? IntelligenceProvenance.unavailable
          : IntelligenceProvenance.sourceMetadata,
      detail: _nonEmpty(base.sourceAttribution) == null
          ? 'The upstream record does not name a creator.'
          : null,
    ),
    layoutArchetype: layoutArchetype,
    defensiveStrategy: defensiveStrategy,
    townHallPlacement: _curatedField(
      curated?.townHallPlacement,
      const IntelligenceField.unavailable(),
      curatedDetail,
    ),
    defensivePositioning: _curatedField(
      curated?.defensivePositioning,
      const IntelligenceField.unavailable(),
      curatedDetail,
    ),
    compartmentPathing: _curatedField(
      curated?.compartmentPathing,
      const IntelligenceField.unavailable(),
      curatedDetail,
    ),
    intendedUse: intendedUse,
    defensivePriorities: defensivePriorities,
    resistedAttackStrategies: resistedAttackStrategies,
    strengths: _curatedList(
      curated?.strengths,
      const IntelligenceList.unavailable(),
      curatedDetail,
    ),
    weaknesses: _curatedList(
      curated?.weaknesses,
      const IntelligenceList.unavailable(),
      curatedDetail,
    ),
    vulnerabilities: _curatedList(
      curated?.vulnerabilities,
      const IntelligenceList.unavailable(),
      curatedDetail,
    ),
    placementConsiderations: _curatedList(
      curated?.placementConsiderations,
      const IntelligenceList.unavailable(),
      curatedDetail,
    ),
    designExplanation: _curatedField(
      curated?.designExplanation,
      const IntelligenceField.unavailable(),
      curatedDetail,
    ),
    verificationStatus: verificationStatus,
  );
}

final RegExp _compositionPattern = RegExp(
  r'(\d+)\s*[xX]\s*((?:(?:Multi|Single)\s+)?Infernos?(?:\s+Towers?)?|(?:Poison|Rage|Wizard|Archer|Cannon)\s+Towers?|Multi\s+Bows?|Ground\s+Bows?|Air\s+Bows?|Air\s+Defenses?|Cannon|Mortars?|Traps?|Teslas?)',
  caseSensitive: false,
);

/// The layouts' stated purpose, taken from the upstream type and tags.
IntelligenceList _deriveIntendedUse(BaseLayout base) {
  final evidence = _normalizedTags(base);
  final labels = <String>[];
  if (evidence.contains('war')) labels.add('War');
  if (evidence.contains('cwl')) labels.add('Clan War League');
  if (evidence.contains('trophy')) labels.add('Trophy');
  if (evidence.contains('farming') || evidence.contains('farm')) {
    labels.add('Farming');
  }
  if (evidence.contains('hybrid')) labels.add('Hybrid');
  if (labels.isEmpty) return const IntelligenceList.unavailable();
  return IntelligenceList(
    values: List<String>.unmodifiable(labels),
    provenance: IntelligenceProvenance.sourceMetadata,
  );
}

/// Explicit design priorities published by the upstream source.
///
/// The upstream vocabulary is small: `anti-2-star`, `anti-3-star` and
/// `anti-everything` are unambiguous, and the generic `anti` tag only means
/// something when it is paired with `stars`, `air` or `everything`. A bare
/// `anti` tag carries no claim, so it is ignored rather than guessed at.
IntelligenceList _deriveDefensivePriorities(BaseLayout base) {
  final labels = <String>[];
  final tags = _normalizedTags(base);

  if (tags.contains('anti-2-star')) {
    labels.add('Holds against 2-star attacks');
  }
  if (tags.contains('anti-3-star')) {
    labels.add('Holds against 3-star attacks');
  }
  if (tags.contains('anti-everything')) {
    labels.add('Built to hold against every attack style');
  }
  if (tags.contains('anti')) {
    if (tags.contains('stars')) labels.add('Built against star-rated attacks');
    if (tags.contains('air')) labels.add('Built with dedicated air defence');
    if (tags.contains('everything')) {
      labels.add('Built against every attack style');
    }
  }
  if (labels.isEmpty) return const IntelligenceList.unavailable();
  return IntelligenceList(
    values: List<String>.unmodifiable(labels),
    provenance: IntelligenceProvenance.sourceMetadata,
    detail: _nonEmpty(base.sourceAttribution),
  );
}

/// The attack styles the upstream source explicitly says the layout resists.
///
/// Only the star and everything variants are an attack-style claim; the
/// anti-air variant is a defensive priority, not a resisted attack strategy.
IntelligenceList _deriveResistedStrategies(BaseLayout base) {
  final labels = <String>[];
  final tags = _normalizedTags(base);

  if (tags.contains('anti-2-star')) labels.add('2-star attacks');
  if (tags.contains('anti-3-star')) labels.add('3-star attacks');
  if (tags.contains('anti-everything')) labels.add('Every attack style');
  if (tags.contains('anti') && tags.contains('stars')) {
    labels.add('Star-rated attacks');
  }
  if (tags.contains('anti') && tags.contains('everything')) {
    labels.add('Every attack style');
  }
  if (labels.isEmpty) return const IntelligenceList.unavailable();
  return IntelligenceList(
    values: List<String>.unmodifiable(labels),
    provenance: IntelligenceProvenance.sourceMetadata,
    detail: _nonEmpty(base.sourceAttribution),
  );
}

Set<String> _normalizedTags(BaseLayout base) => <String>{
      for (final value in base.sourceTags) value.trim().toLowerCase(),
      for (final value in base.sourceCategories) value.trim().toLowerCase(),
    };

_DefensiveComposition? _parseDefensiveComposition(String? description) {
  final text = description?.trim();
  if (text == null || text.isEmpty) return null;

  final items = <_CompositionItem>[];
  for (final match in _compositionPattern.allMatches(text)) {
    final count = int.tryParse(match.group(1)!);
    final building = _canonicalBuilding(match.group(2)!);
    if (count == null || building == null) continue;
    items.add(_CompositionItem(count: count, building: building));
  }
  if (items.isEmpty) return null;

  final parts = <String>[
    for (final item in items) '${item.count} ${_buildingPhrase(item)}',
  ];
  return _DefensiveComposition(sentence: _joinWithAnd(parts));
}

String? _canonicalBuilding(String value) {
  final normalized = value.trim().toLowerCase().replaceAll(
        RegExp(r'\s+'),
        ' ',
      );
  if (normalized.startsWith('multi inferno')) return 'Multi Inferno';
  if (normalized.startsWith('single inferno')) return 'Single Inferno';
  if (normalized.startsWith('poison tower')) return 'Poison Tower';
  if (normalized.startsWith('rage tower')) return 'Rage Tower';
  if (normalized.startsWith('wizard tower')) return 'Wizard Tower';
  if (normalized.startsWith('archer tower')) return 'Archer Tower';
  if (normalized.startsWith('cannon tower')) return 'Cannon Tower';
  if (normalized.startsWith('multi bow')) return 'Multi Bow';
  if (normalized.startsWith('ground bow')) return 'Ground Bow';
  if (normalized.startsWith('air bow')) return 'Air Bow';
  if (normalized.startsWith('air defense')) return 'Air Defense';
  if (normalized == 'cannon') return 'Cannon';
  if (normalized == 'mortar') return 'Mortar';
  if (normalized == 'trap') return 'Trap';
  if (normalized == 'tesla') return 'Tesla';
  return null;
}

String _buildingPhrase(_CompositionItem item) {
  if (item.building == 'Multi Inferno') {
    return item.count == 1 ? 'Multi Inferno tower' : 'Multi Inferno towers';
  }
  if (item.building == 'Single Inferno') {
    return item.count == 1 ? 'Single Inferno tower' : 'Single Inferno towers';
  }
  if (item.count == 1) return item.building;
  if (item.building == 'Air Defense') return 'Air Defenses';
  return '${item.building}s';
}

String _joinWithAnd(List<String> parts) {
  if (parts.length == 1) return parts.single;
  if (parts.length == 2) return '${parts[0]} and ${parts[1]}';
  return '${parts.sublist(0, parts.length - 1).join(', ')} and ${parts.last}';
}

IntelligenceField _curatedField(
  String? curatedValue,
  IntelligenceField source,
  String? detail,
) {
  final value = _nonEmpty(curatedValue);
  if (value == null) return source;
  return IntelligenceField(
    value: value,
    provenance: IntelligenceProvenance.fortiqReviewed,
    detail: detail,
  );
}

IntelligenceList _curatedList(
  List<String>? curatedValues,
  IntelligenceList source,
  String? detail,
) {
  if (curatedValues == null || curatedValues.isEmpty) return source;
  final values = curatedValues
      .map((value) => value.trim())
      .where((value) => value.isNotEmpty)
      .toList(growable: false);
  if (values.isEmpty) return source;
  return IntelligenceList(
    values: List<String>.unmodifiable(values),
    provenance: IntelligenceProvenance.fortiqReviewed,
    detail: detail,
  );
}

IntelligenceField _verificationStatus({
  required BaseLayout base,
  required BaseIntelligenceCurated? curated,
  required _DefensiveComposition? creatorStrategy,
  required IntelligenceField layoutArchetype,
  required IntelligenceList intendedUse,
  required IntelligenceList defensivePriorities,
  required IntelligenceList resistedAttackStrategies,
  required String? curatedDetail,
}) {
  final curatedStatus = _nonEmpty(curated?.verificationStatus);
  final hasCuratedEvidence = curatedStatus != null ||
      _nonEmpty(curated?.layoutArchetype) != null ||
      _nonEmpty(curated?.defensiveStrategy) != null ||
      _nonEmpty(curated?.townHallPlacement) != null ||
      _nonEmpty(curated?.defensivePositioning) != null ||
      _nonEmpty(curated?.compartmentPathing) != null ||
      _nonEmpty(curated?.designExplanation) != null ||
      (curated?.intendedUse.isNotEmpty ?? false) ||
      (curated?.defensivePriorities.isNotEmpty ?? false) ||
      (curated?.resistedAttackStrategies.isNotEmpty ?? false) ||
      (curated?.strengths.isNotEmpty ?? false) ||
      (curated?.weaknesses.isNotEmpty ?? false) ||
      (curated?.vulnerabilities.isNotEmpty ?? false) ||
      (curated?.placementConsiderations.isNotEmpty ?? false);
  if (hasCuratedEvidence) {
    return IntelligenceField(
      value: curatedStatus ?? 'Fortiq reviewed',
      provenance: IntelligenceProvenance.fortiqReviewed,
      detail: curatedDetail,
    );
  }
  if (creatorStrategy != null) {
    return IntelligenceField(
      value: 'Creator supplied',
      provenance: IntelligenceProvenance.creatorSupplied,
      detail: _nonEmpty(base.sourceAttribution),
    );
  }
  if (layoutArchetype.isAvailable ||
      intendedUse.isAvailable ||
      defensivePriorities.isAvailable ||
      resistedAttackStrategies.isAvailable) {
    return const IntelligenceField(
      value: 'Source metadata only',
      provenance: IntelligenceProvenance.sourceMetadata,
    );
  }
  return const IntelligenceField(
    value: 'No verified intelligence',
    provenance: IntelligenceProvenance.unavailable,
  );
}

String? _nonEmpty(String? value) {
  final trimmed = value?.trim();
  return trimmed == null || trimmed.isEmpty ? null : trimmed;
}

String? _curatedDetail(BaseIntelligenceCurated? curated) {
  final refs = curated?.sourceRefs
      .map((value) => value.trim())
      .where((value) => value.isNotEmpty)
      .toList(growable: false);
  if (refs == null || refs.isEmpty) return null;
  return refs.join(', ');
}

class _CompositionItem {
  const _CompositionItem({required this.count, required this.building});

  final int count;
  final String building;
}

class _DefensiveComposition {
  const _DefensiveComposition({required this.sentence});

  final String sentence;
}
