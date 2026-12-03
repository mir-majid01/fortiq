import 'package:flutter/foundation.dart';

/// The evidence source for a piece of Base Intelligence.
enum IntelligenceProvenance {
  /// Evidence copied directly from the upstream catalogue.
  sourceMetadata('Source metadata'),

  /// Evidence explicitly supplied by the layout creator.
  creatorSupplied('Creator supplied'),

  /// Evidence checked and written by Fortiq.
  fortiqReviewed('Fortiq reviewed'),

  /// No supportable evidence is available.
  unavailable('Unavailable');

  /// Creates a provenance value with its user-facing label.
  const IntelligenceProvenance(this.label);

  /// User-facing label for this evidence level.
  final String label;
}

/// A single Base Intelligence value with its evidence provenance.
@immutable
class IntelligenceField {
  /// Creates a field, optionally carrying provenance and evidence detail.
  const IntelligenceField({
    this.value,
    this.provenance = IntelligenceProvenance.unavailable,
    this.detail,
  });

  /// Creates an unavailable field.
  const IntelligenceField.unavailable() : this();

  /// The supported value, or null when no evidence is available.
  final String? value;

  /// The evidence level for [value].
  final IntelligenceProvenance provenance;

  /// Optional short note naming the evidence, such as a creator handle.
  final String? detail;

  /// Whether this field has a non-empty value.
  bool get isAvailable => value != null && value!.trim().isNotEmpty;

  /// The value for display, or the exact unavailable label.
  String get display => isAvailable ? value!.trim() : 'Unavailable';
}

/// A list of Base Intelligence values with their evidence provenance.
@immutable
class IntelligenceList {
  /// Creates a list, optionally carrying provenance and evidence detail.
  const IntelligenceList({
    this.values = const [],
    this.provenance = IntelligenceProvenance.unavailable,
    this.detail,
  });

  /// Creates an unavailable list.
  const IntelligenceList.unavailable() : this();

  /// The supported values.
  final List<String> values;

  /// The evidence level for [values].
  final IntelligenceProvenance provenance;

  /// Optional short note naming the evidence, such as a creator handle.
  final String? detail;

  /// Whether this list contains at least one value.
  bool get isAvailable => values.isNotEmpty;

  /// Values for display, always including an unavailable fallback.
  List<String> get display => values.isEmpty ? const ['Unavailable'] : values;
}

/// The exact text used whenever an intelligence value is not known.
const String unavailableLabel = 'Unavailable';

/// Evidence-backed intelligence for one base layout.
///
/// Values without supportable evidence remain unavailable. The class never
/// implies that a missing placement, weakness, or coverage fact is known.
@immutable
class BaseIntelligence {
  /// Creates the intelligence view for one base.
  const BaseIntelligence({
    required this.baseId,
    required this.baseName,
    required this.hallLevel,
    required this.villageType,
    required this.category,
    required this.source,
    required this.creator,
    required this.layoutArchetype,
    required this.defensiveStrategy,
    required this.townHallPlacement,
    required this.defensivePositioning,
    required this.compartmentPathing,
    required this.intendedUse,
    required this.defensivePriorities,
    required this.resistedAttackStrategies,
    required this.strengths,
    required this.weaknesses,
    required this.vulnerabilities,
    required this.placementConsiderations,
    required this.designExplanation,
    required this.verificationStatus,
  });

  /// Stable catalogue identifier for the associated base.
  final String baseId;

  /// Name supplied by the upstream catalogue.
  final IntelligenceField baseName;

  /// Hall name and level supplied by the upstream catalogue.
  final IntelligenceField hallLevel;

  /// Village type supplied by the upstream catalogue.
  final IntelligenceField villageType;

  /// Fortiq category derived from explicit upstream classification.
  final IntelligenceField category;

  /// Identifier of the upstream source that supplied the base.
  final IntelligenceField source;

  /// Creator attribution supplied by the upstream source.
  final IntelligenceField creator;

  /// Layout style supplied by explicit upstream metadata.
  final IntelligenceField layoutArchetype;

  /// Defensive composition stated by the creator or reviewed by Fortiq.
  final IntelligenceField defensiveStrategy;

  /// Reviewed town-hall placement, when available.
  final IntelligenceField townHallPlacement;

  /// Reviewed defensive positioning, when available.
  final IntelligenceField defensivePositioning;

  /// Reviewed compartment or pathing description, when available.
  final IntelligenceField compartmentPathing;

  /// Intended uses supported by explicit source or reviewed evidence.
  final IntelligenceList intendedUse;

  /// Explicit defensive priorities supported by reviewed evidence.
  final IntelligenceList defensivePriorities;

  /// Explicit attack strategies resisted according to reviewed evidence.
  final IntelligenceList resistedAttackStrategies;

  /// Reviewed building-function notes supported by curated evidence.
  final IntelligenceList strengths;

  /// Reviewed weaknesses supported by curated evidence.
  final IntelligenceList weaknesses;

  /// Reviewed vulnerabilities supported by curated evidence.
  final IntelligenceList vulnerabilities;

  /// Reviewed placement considerations supported by curated evidence.
  final IntelligenceList placementConsiderations;

  /// Reviewed explanation of the layout design.
  final IntelligenceField designExplanation;

  /// Summary of the strongest available evidence level.
  final IntelligenceField verificationStatus;

  /// Whether any available intelligence came from a Fortiq review.
  bool get hasCuratedIntelligence =>
      layoutArchetype.provenance == IntelligenceProvenance.fortiqReviewed ||
      defensiveStrategy.provenance == IntelligenceProvenance.fortiqReviewed ||
      townHallPlacement.provenance == IntelligenceProvenance.fortiqReviewed ||
      defensivePositioning.provenance ==
          IntelligenceProvenance.fortiqReviewed ||
      compartmentPathing.provenance == IntelligenceProvenance.fortiqReviewed ||
      intendedUse.provenance == IntelligenceProvenance.fortiqReviewed ||
      defensivePriorities.provenance == IntelligenceProvenance.fortiqReviewed ||
      resistedAttackStrategies.provenance ==
          IntelligenceProvenance.fortiqReviewed ||
      strengths.provenance == IntelligenceProvenance.fortiqReviewed ||
      weaknesses.provenance == IntelligenceProvenance.fortiqReviewed ||
      vulnerabilities.provenance == IntelligenceProvenance.fortiqReviewed ||
      placementConsiderations.provenance ==
          IntelligenceProvenance.fortiqReviewed ||
      designExplanation.provenance == IntelligenceProvenance.fortiqReviewed ||
      verificationStatus.provenance == IntelligenceProvenance.fortiqReviewed;
}
