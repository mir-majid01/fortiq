/// Data model for Fortiq's Defending Clan Castle information.
///
/// The model is deliberately conservative: every number carries the evidence
/// that supports it, an unknown value is `null` rather than `0`, and a
/// composition is never accepted unless its housing-space total fits the
/// verified Clan Castle capacity for its Town Hall.
library;

/// Whether a troop can be placed in the Clan Castle.
enum ClanCastleEligibility {
  /// The troop can be placed in the Clan Castle.
  eligible('Eligible'),

  /// The troop can be placed, but with a restriction Fortiq has recorded.
  limited('Limited'),

  /// The troop cannot be placed in the Clan Castle.
  notEligible('Not eligible'),

  /// Heroes occupy a Hero Banner rather than a housing space.
  heroBanner('Hero banner');

  /// Creates an eligibility value with its user-facing label.
  const ClanCastleEligibility(this.label);

  /// User-facing label for this eligibility state.
  final String label;
}

/// One source of Clan Castle evidence.
class ClanCastleSource {
  /// Creates a source record.
  const ClanCastleSource({
    required this.id,
    required this.name,
    required this.authority,
    required this.license,
    this.url,
    this.revision,
    this.timestamp,
    this.note,
  });

  /// Stable identifier for this source.
  final String id;

  /// Human-readable name of the source.
  final String name;

  /// Canonical location of the source, when one is known.
  ///
  /// Null when Fortiq only knows the revision identifier; a URL is never
  /// invented to fill the gap.
  final String? url;

  /// Revision identifier the evidence was read from.
  final String? revision;

  /// When the cited revision was published, when that is known.
  final String? timestamp;

  /// How authoritative the source is, for example "community" or "official".
  final String authority;

  /// Licence or reuse terms recorded for the source.
  final String license;

  /// Optional note describing what Fortiq took from the source.
  final String? note;

  /// Parses one source entry from JSON.
  factory ClanCastleSource.fromJson(Map<String, Object?> json) {
    String required(String key) {
      final value = json[key];
      if (value is! String || value.trim().isEmpty) {
        throw FormatException('Clan Castle source is missing "$key"');
      }
      return value.trim();
    }

    String? optional(String key) {
      final value = json[key];
      if (value == null) return null;
      if (value is! String) {
        throw FormatException('Clan Castle source "$key" must be a string');
      }
      final trimmed = value.trim();
      return trimmed.isEmpty ? null : trimmed;
    }

    return ClanCastleSource(
      id: required('id'),
      name: required('name'),
      url: optional('url'),
      revision: optional('revision'),
      timestamp: optional('timestamp'),
      authority: required('authority'),
      license: required('license'),
      note: optional('note'),
    );
  }
}

/// The verified Clan Castle capacity for one Town Hall.
class ClanCastleCapacity {
  /// Creates a capacity record.
  const ClanCastleCapacity({
    required this.townHall,
    required this.clanCastleLevel,
    required this.housingCapacity,
    required this.evidenceStatus,
    this.sourceRefs = const [],
  });

  /// Town Hall the capacity belongs to.
  final int townHall;

  /// Clan Castle level at that Town Hall, or null when it is not recorded.
  final int? clanCastleLevel;

  /// How many housing spaces the Clan Castle can hold.
  final int housingCapacity;

  /// How the capacity was established, for example "verified".
  final String evidenceStatus;

  /// References naming the evidence for this capacity.
  final List<String> sourceRefs;

  /// Parses one capacity entry from JSON.
  factory ClanCastleCapacity.fromJson(Map<String, Object?> json) {
    final townHall = json['townHall'];
    if (townHall is! int) {
      throw const FormatException('Clan Castle capacity needs a townHall');
    }
    final level = json['clanCastleLevel'];
    if (level != null && level is! int) {
      throw const FormatException(
        'Clan Castle capacity level must be an integer',
      );
    }
    final capacity = json['housingCapacity'];
    if (capacity is! int || capacity < 0) {
      throw const FormatException(
        'Clan Castle capacity needs a non-negative housingCapacity',
      );
    }
    final evidenceStatus = json['evidenceStatus'];
    if (evidenceStatus is! String || evidenceStatus.trim().isEmpty) {
      throw const FormatException(
        'Clan Castle capacity needs an evidenceStatus',
      );
    }
    return ClanCastleCapacity(
      townHall: townHall,
      clanCastleLevel: level as int?,
      housingCapacity: capacity,
      evidenceStatus: evidenceStatus.trim(),
      sourceRefs: _stringList(json, 'sourceRefs'),
    );
  }
}

/// One troop in the Clan Castle roster.
class ClanCastleTroop {
  /// Creates a troop record.
  const ClanCastleTroop({
    required this.id,
    required this.dataId,
    required this.name,
    required this.kind,
    required this.housingSpace,
    required this.eligibility,
    required this.eligibilityNote,
    required this.includeInRoster,
    this.dataIdNote,
    this.sourceRefs = const [],
  });

  /// Stable identifier used by compositions.
  final String id;

  /// The game's internal data identifier, or 0 when it is not verified.
  final int dataId;

  /// Display name.
  final String name;

  /// One of "troop", "super-troop" or "hero".
  final String kind;

  /// Housing spaces the troop occupies, or null for heroes.
  final int? housingSpace;

  /// Whether and how the troop may be placed in the Clan Castle.
  final ClanCastleEligibility eligibility;

  /// Short note explaining the eligibility or any restriction.
  final String eligibilityNote;

  /// Whether the troop appears in the housing-space roster.
  ///
  /// Heroes are excluded: they occupy a Hero Banner instead.
  final bool includeInRoster;

  /// Note explaining why the game data identifier is missing, when it is.
  final String? dataIdNote;

  /// References naming the evidence for this troop.
  final List<String> sourceRefs;

  /// True when this record is a hero.
  bool get isHero => kind == 'hero';

  /// True when this record is a super troop.
  bool get isSuperTroop => kind == 'super-troop';

  /// Parses one troop entry from JSON.
  factory ClanCastleTroop.fromJson(Map<String, Object?> json) {
    String required(String key) {
      final value = json[key];
      if (value is! String || value.trim().isEmpty) {
        throw FormatException('Clan Castle troop is missing "$key"');
      }
      return value.trim();
    }

    final dataId = json['dataId'];
    if (dataId is! int) {
      throw const FormatException('Clan Castle troop needs a dataId');
    }
    final housingSpace = json['housingSpace'];
    if (housingSpace != null && housingSpace is! int) {
      throw const FormatException(
        'Clan Castle troop housingSpace must be an integer or null',
      );
    }
    final eligibilityName = required('eligibility');
    final eligibility = ClanCastleEligibility.values.where(
      (value) => value.name == eligibilityName,
    );
    if (eligibility.isEmpty) {
      throw FormatException(
        'Unknown Clan Castle eligibility: $eligibilityName',
      );
    }
    final includeInRoster = json['includeInRoster'];
    if (includeInRoster is! bool) {
      throw const FormatException(
        'Clan Castle troop needs an includeInRoster flag',
      );
    }
    final note = json['eligibilityNote'];
    if (note != null && note is! String) {
      throw const FormatException(
        'Clan Castle troop eligibilityNote must be a string',
      );
    }
    final dataIdNote = json['dataIdNote'];
    if (dataIdNote != null && dataIdNote is! String) {
      throw const FormatException(
        'Clan Castle troop dataIdNote must be a string',
      );
    }
    return ClanCastleTroop(
      id: required('id'),
      dataId: dataId,
      name: required('name'),
      kind: required('kind'),
      housingSpace: housingSpace as int?,
      eligibility: eligibility.first,
      eligibilityNote: (note as String? ?? '').trim(),
      includeInRoster: includeInRoster,
      dataIdNote: (dataIdNote as String?)?.trim().isEmpty ?? true
          ? null
          : (dataIdNote as String).trim(),
      sourceRefs: _stringList(json, 'sourceRefs'),
    );
  }
}

/// One troop entry inside a composition.
class ClanCastleCompositionUnit {
  /// Creates a unit entry.
  const ClanCastleCompositionUnit({
    required this.troopId,
    required this.quantity,
    this.housingSpace,
  });

  /// Identifier of the troop, matching [ClanCastleTroop.id].
  final String troopId;

  /// How many of the troop are deployed.
  final int quantity;

  /// Housing spaces each unit occupies, filled in from the roster.
  final int? housingSpace;

  /// Copies this unit, optionally resolving its housing space.
  ClanCastleCompositionUnit copyWith({int? housingSpace}) =>
      ClanCastleCompositionUnit(
        troopId: troopId,
        quantity: quantity,
        housingSpace: housingSpace ?? this.housingSpace,
      );

  /// Parses one unit entry from JSON.
  factory ClanCastleCompositionUnit.fromJson(Map<String, Object?> json) {
    final troopId = json['troopId'];
    if (troopId is! String || troopId.trim().isEmpty) {
      throw const FormatException('Clan Castle unit needs a troopId');
    }
    final quantity = json['quantity'];
    if (quantity is! int || quantity <= 0) {
      throw const FormatException(
        'Clan Castle unit needs a positive quantity',
      );
    }
    return ClanCastleCompositionUnit(
      troopId: troopId.trim(),
      quantity: quantity,
    );
  }
}

/// One labelled defensive Clan Castle composition.
class ClanCastleComposition {
  /// Creates a composition.
  const ClanCastleComposition({
    required this.id,
    required this.title,
    required this.purpose,
    required this.townHall,
    required this.units,
    required this.totalHousingSpace,
    required this.capacityHousingSpace,
    required this.quantityStatus,
    required this.totalStatus,
    required this.verificationStatus,
    required this.gameVersion,
    this.explanation,
    this.spellRecommendation,
    this.siegeMachine,
    this.sourceRefs = const [],
  });

  /// Stable identifier for this composition.
  final String id;

  /// The label shown above the composition, for example "War Defence".
  final String title;

  /// One line describing what the composition is for.
  final String purpose;

  /// Town Hall the composition is published for.
  final int townHall;

  /// The troops in the composition.
  final List<ClanCastleCompositionUnit> units;

  /// The housing-space total as published with the composition.
  final int? totalHousingSpace;

  /// The Clan Castle capacity the composition was checked against.
  final int? capacityHousingSpace;

  /// "published" when the source states the quantities, "inferred" otherwise.
  final String quantityStatus;

  /// "exact", "underfills-capacity", "exceeds-capacity" or "unknown".
  final String totalStatus;

  /// "source-published", "fortiq-inferred" or "unverified".
  final String verificationStatus;

  /// The game version the composition applies to, when known.
  final String? gameVersion;

  /// Fortiq's own explanation of the composition's suitability.
  final String? explanation;

  /// Spell recommendation, when the source states one.
  final String? spellRecommendation;

  /// Siege machine used with the composition, when the source states one.
  final String? siegeMachine;

  /// References naming the evidence for this composition.
  final List<String> sourceRefs;

  /// Copies this composition, optionally replacing its units.
  ClanCastleComposition copyWith({
    List<ClanCastleCompositionUnit>? units,
  }) =>
      ClanCastleComposition(
        id: id,
        title: title,
        purpose: purpose,
        townHall: townHall,
        units: units ?? this.units,
        totalHousingSpace: totalHousingSpace,
        capacityHousingSpace: capacityHousingSpace,
        quantityStatus: quantityStatus,
        totalStatus: totalStatus,
        verificationStatus: verificationStatus,
        gameVersion: gameVersion,
        explanation: explanation,
        spellRecommendation: spellRecommendation,
        siegeMachine: siegeMachine,
        sourceRefs: sourceRefs,
      );

  /// True when Fortiq inferred the quantities rather than publishing them.
  bool get isInferred => verificationStatus == 'fortiq-inferred';

  /// True when the quantities come from a published source.
  bool get isPublished => verificationStatus == 'source-published';

  /// The housing-space total computed from the units.
  ///
  /// Null when any unit's housing space is unknown, so an incomplete roster
  /// can never masquerade as a known total.
  int? get housingSpaceTotal {
    var total = 0;
    for (final unit in units) {
      final housing = unit.housingSpace;
      if (housing == null) return null;
      total += unit.quantity * housing;
    }
    return total;
  }

  /// Parses one composition entry from JSON.
  factory ClanCastleComposition.fromJson(Map<String, Object?> json) {
    String required(String key) {
      final value = json[key];
      if (value is! String || value.trim().isEmpty) {
        throw FormatException('Clan Castle composition is missing "$key"');
      }
      return value.trim();
    }

    int? optionalInt(String key) {
      final value = json[key];
      if (value == null) return null;
      if (value is! int) {
        throw FormatException(
          'Clan Castle composition "$key" must be an integer or null',
        );
      }
      return value;
    }

    String? optionalString(String key) {
      final value = json[key];
      if (value == null) return null;
      if (value is! String) {
        throw FormatException(
          'Clan Castle composition "$key" must be a string or null',
        );
      }
      final trimmed = value.trim();
      return trimmed.isEmpty ? null : trimmed;
    }

    final rawUnits = json['units'];
    if (rawUnits is! List) {
      throw const FormatException('Clan Castle composition needs units');
    }
    final units = rawUnits.map((value) {
      if (value is! Map) {
        throw const FormatException('Clan Castle unit must be an object');
      }
      return ClanCastleCompositionUnit.fromJson(
        Map<String, Object?>.from(value),
      );
    }).toList(growable: false);

    return ClanCastleComposition(
      id: required('id'),
      title: required('title'),
      purpose: required('purpose'),
      townHall: _requiredInt(json, 'townHall'),
      units: units,
      totalHousingSpace: optionalInt('totalHousingSpace'),
      capacityHousingSpace: optionalInt('capacityHousingSpace'),
      quantityStatus: required('quantityStatus'),
      totalStatus: required('totalStatus'),
      verificationStatus: required('verificationStatus'),
      gameVersion: optionalString('gameVersion'),
      explanation: optionalString('explanation'),
      spellRecommendation: optionalString('spellRecommendation'),
      siegeMachine: optionalString('siegeMachine'),
      sourceRefs: _stringList(json, 'sourceRefs'),
    );
  }
}

/// The complete Clan Castle dataset.
class ClanCastleDataset {
  /// Creates a dataset.
  const ClanCastleDataset({
    required this.schemaVersion,
    required this.datasetVersion,
    required this.asOf,
    required this.gameVersion,
    required this.sources,
    required this.capacities,
    required this.troops,
    required this.compositions,
  });

  /// The schema version this model understands.
  static const int supportedSchemaVersion = 1;

  /// Version of the packaged dataset.
  final int schemaVersion;

  /// Version of the packaged dataset.
  final String datasetVersion;

  /// The date the dataset was last reviewed.
  final String asOf;

  /// The game version the dataset describes, when one is known.
  ///
  /// Null whenever Fortiq cannot point at an authoritative game-version
  /// record; an inferred version is never written here.
  final String? gameVersion;

  /// The sources the evidence came from.
  final List<ClanCastleSource> sources;

  /// Verified capacities, one per Town Hall.
  final List<ClanCastleCapacity> capacities;

  /// The troop roster.
  final List<ClanCastleTroop> troops;

  /// The published and inferred compositions.
  final List<ClanCastleComposition> compositions;

  /// The capacity record for [townHall], when one is known.
  ClanCastleCapacity? capacityFor(int townHall) {
    for (final capacity in capacities) {
      if (capacity.townHall == townHall) return capacity;
    }
    return null;
  }

  /// The verified housing capacity for [townHall].
  ///
  /// Returns 0 when no capacity is known, so a composition can never be
  /// treated as fitting an unverified Clan Castle.
  int verifiedCapacityFor(int townHall) =>
      capacityFor(townHall)?.housingCapacity ?? 0;

  /// Every composition published for [townHall].
  List<ClanCastleComposition> compositionsFor(int townHall) => compositions
      .where((composition) => composition.townHall == townHall)
      .toList(growable: false);

  /// The troop record for [id], when one is known.
  ClanCastleTroop? troop(String id) {
    for (final troop in troops) {
      if (troop.id == id) return troop;
    }
    return null;
  }

  /// Checks the dataset for internal contradictions.
  ///
  /// Returns one message per problem. An empty list means the dataset is
  /// internally sound.
  List<String> validate() {
    final problems = <String>[];

    final seenCapacities = <int>{};
    for (final capacity in capacities) {
      if (!seenCapacities.add(capacity.townHall)) {
        problems.add(
          'Duplicate Clan Castle capacity for Town Hall ${capacity.townHall}',
        );
      }
      if (capacity.housingCapacity < 0) {
        problems.add(
          'Negative Clan Castle capacity for Town Hall ${capacity.townHall}',
        );
      }
    }

    final seenTroops = <String>{};
    for (final troop in troops) {
      if (!seenTroops.add(troop.id)) {
        problems.add('Duplicate Clan Castle troop: ${troop.id}');
      }
      if (troop.isHero) {
        if (troop.housingSpace != null) {
          problems.add(
            'Hero ${troop.id} must not occupy housing space',
          );
        }
        if (troop.includeInRoster) {
          problems.add('Hero ${troop.id} must not be in the roster');
        }
      } else if (troop.housingSpace == null) {
        problems.add(
          'Troop ${troop.id} needs a housing space to be in the roster',
        );
      } else if (troop.housingSpace! <= 0) {
        problems.add(
          'Troop ${troop.id} needs a positive housing space',
        );
      }
    }

    final seenCompositions = <String>{};
    for (final composition in compositions) {
      if (!seenCompositions.add(composition.id)) {
        problems.add('Duplicate Clan Castle composition: ${composition.id}');
      }
      if (composition.units.isEmpty) {
        problems.add('Composition ${composition.id} has no units');
      }

      var computed = 0;
      var complete = true;
      for (final unit in composition.units) {
        if (unit.quantity <= 0) {
          problems.add(
            'Composition ${composition.id} has a non-positive quantity',
          );
        }
        final rosterTroop = troop(unit.troopId);
        if (rosterTroop == null) {
          problems.add(
            'Composition ${composition.id} references an unknown troop: '
            '${unit.troopId}',
          );
          complete = false;
          continue;
        }
        if (rosterTroop.isHero) {
          problems.add(
            'Composition ${composition.id} must not contain hero '
            '${rosterTroop.name}',
          );
        }
        final housing = rosterTroop.housingSpace;
        if (housing == null) {
          complete = false;
          continue;
        }
        computed += unit.quantity * housing;
      }

      final capacity = capacityFor(composition.townHall);
      if (capacity == null) {
        problems.add(
          'Composition ${composition.id} has no verified capacity for '
          'Town Hall ${composition.townHall}',
        );
      } else {
        if (composition.capacityHousingSpace != null &&
            composition.capacityHousingSpace != capacity.housingCapacity) {
          problems.add(
            'Composition ${composition.id} records the wrong capacity for '
            'Town Hall ${composition.townHall}',
          );
        }
        if (complete && computed > capacity.housingCapacity) {
          problems.add(
            'Composition ${composition.id} exceeds the verified Clan Castle '
            'capacity for Town Hall ${composition.townHall} '
            '($computed of ${capacity.housingCapacity})',
          );
        }
      }

      if (complete &&
          composition.totalHousingSpace != null &&
          composition.totalHousingSpace != computed) {
        problems.add(
          'Composition ${composition.id} records '
          '${composition.totalHousingSpace} housing spaces but the units '
          'total $computed',
        );
      }

      if (composition.isInferred &&
          composition.quantityStatus != 'inferred') {
        problems.add(
          'Composition ${composition.id} is inferred but its quantities are '
          'not marked as inferred',
        );
      }
      if (composition.quantityStatus == 'inferred' && !composition.isInferred) {
        problems.add(
          'Composition ${composition.id} marks inferred quantities without an '
          'inferred verification status',
        );
      }
    }

    return List<String>.unmodifiable(problems);
  }
}

int _requiredInt(Map<String, Object?> json, String key) {
  final value = json[key];
  if (value is! int) {
    throw FormatException('Clan Castle composition is missing "$key"');
  }
  return value;
}

List<String> _stringList(Map<String, Object?> json, String key) {
  final value = json[key];
  if (value == null) return const [];
  if (value is! List) {
    throw FormatException('Clan Castle "$key" must be a list');
  }
  final result = <String>[];
  for (final item in value) {
    if (item is! String || item.trim().isEmpty) {
      throw FormatException(
        'Clan Castle "$key" must contain non-empty strings',
      );
    }
    result.add(item.trim());
  }
  return List<String>.unmodifiable(result);
}
