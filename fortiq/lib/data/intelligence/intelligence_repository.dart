import 'dart:convert';

import 'package:flutter/services.dart';

/// A curated intelligence override for one stable base identifier.
///
/// A null scalar or empty list means that the curated dataset supplies no
/// value for that field; it does not erase stronger source evidence.
class BaseIntelligenceCurated {
  /// Creates a curated intelligence override.
  const BaseIntelligenceCurated({
    this.baseId,
    this.layoutArchetype,
    this.defensiveStrategy,
    this.townHallPlacement,
    this.defensivePositioning,
    this.compartmentPathing,
    this.intendedUse = const [],
    this.defensivePriorities = const [],
    this.resistedAttackStrategies = const [],
    this.strengths = const [],
    this.weaknesses = const [],
    this.vulnerabilities = const [],
    this.placementConsiderations = const [],
    this.designExplanation,
    this.verificationStatus,
    this.sourceRefs = const [],
  });

  /// Parses one curated entry from JSON.
  ///
  /// Throws a [FormatException] when a value has the wrong type or when the
  /// required [baseId] is missing.
  factory BaseIntelligenceCurated.fromJson(Map<String, Object?> json) {
    final baseId = _optionalString(json, 'baseId');
    if (baseId == null) {
      throw const FormatException(
        'Curated intelligence entry is missing a baseId',
      );
    }
    return BaseIntelligenceCurated(
      baseId: baseId,
      layoutArchetype: _optionalString(json, 'layoutArchetype'),
      defensiveStrategy: _optionalString(json, 'defensiveStrategy'),
      townHallPlacement: _optionalString(json, 'townHallPlacement'),
      defensivePositioning: _optionalString(json, 'defensivePositioning'),
      compartmentPathing: _optionalString(json, 'compartmentPathing'),
      intendedUse: _stringList(json, 'intendedUse'),
      defensivePriorities: _stringList(json, 'defensivePriorities'),
      resistedAttackStrategies: _stringList(json, 'resistedAttackStrategies'),
      strengths: _stringList(json, 'strengths'),
      weaknesses: _stringList(json, 'weaknesses'),
      vulnerabilities: _stringList(json, 'vulnerabilities'),
      placementConsiderations: _stringList(json, 'placementConsiderations'),
      designExplanation: _optionalString(json, 'designExplanation'),
      verificationStatus: _optionalString(json, 'verificationStatus'),
      sourceRefs: _stringList(json, 'sourceRefs'),
    );
  }

  /// Stable catalogue identifier for this override.
  final String? baseId;

  /// Reviewed layout archetype.
  final String? layoutArchetype;

  /// Reviewed defensive strategy.
  final String? defensiveStrategy;

  /// Reviewed town-hall placement.
  final String? townHallPlacement;

  /// Reviewed defensive positioning.
  final String? defensivePositioning;

  /// Reviewed compartment or pathing description.
  final String? compartmentPathing;

  /// Reviewed intended uses.
  final List<String> intendedUse;

  /// Reviewed defensive priorities.
  final List<String> defensivePriorities;

  /// Reviewed attack strategies resisted.
  final List<String> resistedAttackStrategies;

  /// Reviewed building-function notes.
  final List<String> strengths;

  /// Reviewed weaknesses.
  final List<String> weaknesses;

  /// Reviewed vulnerabilities.
  final List<String> vulnerabilities;

  /// Reviewed placement considerations.
  final List<String> placementConsiderations;

  /// Reviewed explanation of the layout design.
  final String? designExplanation;

  /// Reviewed evidence-level summary.
  final String? verificationStatus;

  /// References naming the evidence used for this override.
  final List<String> sourceRefs;

  /// Converts this override to its JSON representation.
  Map<String, Object?> toJson() => <String, Object?>{
        'baseId': baseId,
        'layoutArchetype': layoutArchetype,
        'defensiveStrategy': defensiveStrategy,
        'townHallPlacement': townHallPlacement,
        'defensivePositioning': defensivePositioning,
        'compartmentPathing': compartmentPathing,
        'intendedUse': intendedUse,
        'defensivePriorities': defensivePriorities,
        'resistedAttackStrategies': resistedAttackStrategies,
        'strengths': strengths,
        'weaknesses': weaknesses,
        'vulnerabilities': vulnerabilities,
        'placementConsiderations': placementConsiderations,
        'designExplanation': designExplanation,
        'verificationStatus': verificationStatus,
        'sourceRefs': sourceRefs,
      };

  static String? _optionalString(Map<String, Object?> json, String key) {
    final value = json[key];
    if (value == null) return null;
    if (value is! String) {
      throw FormatException('Curated intelligence "$key" must be a string');
    }
    final trimmed = value.trim();
    return trimmed.isEmpty ? null : trimmed;
  }

  static List<String> _stringList(Map<String, Object?> json, String key) {
    final value = json[key];
    if (value == null) return const [];
    if (value is! List<Object?>) {
      throw FormatException('Curated intelligence "$key" must be a list');
    }
    final result = <String>[];
    for (final item in value) {
      if (item is! String || item.trim().isEmpty) {
        throw FormatException(
          'Curated intelligence "$key" must contain non-empty strings',
        );
      }
      result.add(item.trim());
    }
    return List.unmodifiable(result);
  }
}

/// Loads and caches Fortiq's curated Base Intelligence dataset.
class IntelligenceRepository {
  /// Creates a repository backed by [assetBundle].
  IntelligenceRepository({
    AssetBundle? assetBundle,
    this.assetPath = defaultAssetPath,
  }) : _assetBundle = assetBundle ?? rootBundle;

  /// Default packaged path for the curated intelligence asset.
  static const String defaultAssetPath = 'assets/data/base_intelligence.json';

  /// Schema version understood by this repository.
  static const int supportedSchemaVersion = 1;

  final AssetBundle _assetBundle;

  /// Path of the curated intelligence asset.
  final String assetPath;

  Map<String, BaseIntelligenceCurated>? _cache;

  /// Loads the curated intelligence asset and caches its entries.
  ///
  /// Throws a [FormatException] for an unsupported schema version or malformed
  /// JSON structure.
  Future<void> load() async {
    if (_cache != null) return;

    final raw = await _assetBundle.loadString(assetPath);
    final Object? decoded = jsonDecode(raw);
    if (decoded is! Map<String, Object?>) {
      throw const FormatException(
        'Curated intelligence asset must contain a JSON object',
      );
    }
    if (decoded['schemaVersion'] != supportedSchemaVersion) {
      throw const FormatException(
        'Unsupported curated intelligence schema version',
      );
    }
    final datasetVersion = decoded['datasetVersion'];
    if (datasetVersion is! String || datasetVersion.trim().isEmpty) {
      throw const FormatException(
        'Curated intelligence asset has no datasetVersion',
      );
    }
    final asOf = decoded['asOf'];
    if (asOf is! String || asOf.trim().isEmpty) {
      throw const FormatException('Curated intelligence asset has no asOf');
    }
    final entries = decoded['entries'];
    if (entries is! List<Object?>) {
      throw const FormatException(
        'Curated intelligence asset has no entries list',
      );
    }

    final parsed = <String, BaseIntelligenceCurated>{};
    for (final value in entries) {
      if (value is! Map<String, Object?>) {
        throw const FormatException(
          'Curated intelligence entry must be a JSON object',
        );
      }
      final entry = BaseIntelligenceCurated.fromJson(value);
      final baseId = entry.baseId!;
      if (parsed.containsKey(baseId)) {
        throw FormatException(
            'Duplicate curated intelligence base ID: $baseId');
      }
      parsed[baseId] = entry;
    }
    _cache = Map<String, BaseIntelligenceCurated>.unmodifiable(parsed);
  }

  /// Returns the curated entry for [baseId], if one has been loaded.
  BaseIntelligenceCurated? lookup(String baseId) => _cache?[baseId];

  /// All base IDs carrying a curated Fortiq-reviewed entry.
  Set<String> get curatedIds =>
      _cache == null ? const <String>{} : Set<String>.unmodifiable(_cache!.keys);

  /// Number of curated entries loaded into the repository.
  int get curatedCount => _cache?.length ?? 0;
}
