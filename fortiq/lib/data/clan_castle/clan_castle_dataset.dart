import 'dart:convert';

import 'package:flutter/services.dart';

import '../models/clan_castle_defence.dart';

/// Loads the packaged Clan Castle dataset.
///
/// The dataset is versioned and shipped inside the app. Fortiq never downloads
/// it at runtime: a refresh re-reads the same packaged asset, so the numbers
/// on screen always match the numbers that were reviewed.
class ClanCastleDatasetLoader {
  /// Creates a loader.
  const ClanCastleDatasetLoader({
    AssetBundle? assetBundle,
    this.assetPath = defaultAssetPath,
  }) : _assetBundle = assetBundle;

  /// Default packaged path for the Clan Castle dataset.
  static const String defaultAssetPath = 'assets/data/clan_castle_defence.json';

  /// The packaged asset path.
  final String assetPath;

  final AssetBundle? _assetBundle;

  /// Reads and parses the packaged dataset.
  ///
  /// Throws a [FormatException] when the asset is malformed or uses an
  /// unsupported schema version.
  Future<ClanCastleDataset> load() async {
    final bundle = _assetBundle ?? rootBundle;
    final raw = await bundle.loadString(assetPath);
    return parse(raw);
  }

  /// Parses a Clan Castle dataset from its JSON representation.
  ///
  /// The housing space of every composition unit is resolved from the troop
  /// roster, so a composition can never report a total that the roster does
  /// not support.
  static ClanCastleDataset parse(String raw) {
    final Object? decoded = jsonDecode(raw);
    if (decoded is! Map) {
      throw const FormatException(
        'Clan Castle dataset must contain a JSON object',
      );
    }
    final json = Map<String, Object?>.from(decoded);

    final schemaVersion = json['schemaVersion'];
    if (schemaVersion != ClanCastleDataset.supportedSchemaVersion) {
      throw const FormatException(
        'Unsupported Clan Castle dataset schema version',
      );
    }
    final datasetVersion = json['datasetVersion'];
    if (datasetVersion is! String || datasetVersion.trim().isEmpty) {
      throw const FormatException(
        'Clan Castle dataset has no datasetVersion',
      );
    }
    final asOf = json['asOf'];
    if (asOf is! String || asOf.trim().isEmpty) {
      throw const FormatException('Clan Castle dataset has no asOf');
    }
    final gameVersion = json['gameVersion'];
    if (gameVersion != null && gameVersion is! String) {
      throw const FormatException(
        'Clan Castle dataset gameVersion must be a string or null',
      );
    }

    final sources = _list(json, 'sources').map((value) {
      return ClanCastleSource.fromJson(Map<String, Object?>.from(value));
    }).toList(growable: false);
    final capacities = _list(json, 'capacities').map((value) {
      return ClanCastleCapacity.fromJson(Map<String, Object?>.from(value));
    }).toList(growable: false);
    final troops = _list(json, 'troops').map((value) {
      return ClanCastleTroop.fromJson(Map<String, Object?>.from(value));
    }).toList(growable: false);

    final roster = <String, ClanCastleTroop>{
      for (final troop in troops) troop.id: troop,
    };

    final compositions = _list(json, 'compositions').map((value) {
      final composition = ClanCastleComposition.fromJson(
        Map<String, Object?>.from(value),
      );
      return composition.copyWith(
        units: composition.units
            .map(
              (unit) => unit.copyWith(
                housingSpace: roster[unit.troopId]?.housingSpace,
              ),
            )
            .toList(growable: false),
      );
    }).toList(growable: false);

    return ClanCastleDataset(
      schemaVersion: schemaVersion as int,
      datasetVersion: datasetVersion.trim(),
      asOf: asOf.trim(),
      gameVersion: (gameVersion as String?)?.trim().isEmpty ?? true
          ? null
          : (gameVersion as String).trim(),
      sources: sources,
      capacities: capacities,
      troops: troops,
      compositions: compositions,
    );
  }

  static List<Map<String, Object?>> _list(
    Map<String, Object?> json,
    String key,
  ) {
    final value = json[key];
    if (value is! List) {
      throw FormatException('Clan Castle dataset has no "$key" list');
    }
    return value.map((entry) {
      if (entry is! Map) {
        throw FormatException('Clan Castle "$key" entries must be objects');
      }
      return Map<String, Object?>.from(entry);
    }).toList(growable: false);
  }
}
