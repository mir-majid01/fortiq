import 'dart:convert';
import 'dart:io';

import 'package:flutter/foundation.dart' show FlutterError;
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:fortiq/data/intelligence/base_intelligence_builder.dart';
import 'package:fortiq/data/intelligence/intelligence_repository.dart';
import 'package:fortiq/data/models/base_intelligence.dart';
import 'package:fortiq/data/models/base_layout.dart';

const String _cataloguePath = 'assets/data/cleared_catalogue.json';
const String _intelligencePath = 'assets/data/base_intelligence.json';

BaseLayout _base({
  String id = 'fixture-base',
  String name = 'Fixture Base',
  Village village = Village.home,
  int? hallLevel = 17,
  List<String> categories = const ['War'],
  String layoutStyle = '',
  String? description,
  String? sourceId = 'clash-bases',
  List<String> sourceCategories = const ['War'],
  List<String> sourceTags = const ['war'],
  String? sourceAttribution = 'Fixture Creator',
}) =>
    BaseLayout(
      id: id,
      name: name,
      village: village,
      hallLevel: hallLevel,
      categories: categories,
      layoutStyle: layoutStyle,
      previewSeed: 0,
      creator: const Creator(name: ''),
      isSample: false,
      description: description,
      sourceId: sourceId,
      sourceCategories: sourceCategories,
      sourceTags: sourceTags,
      sourceAttribution: sourceAttribution,
    );

Map<String, Object?> _readJson(String path) {
  final Object? decoded = jsonDecode(File(path).readAsStringSync());
  return Map<String, Object?>.from(decoded! as Map<String, Object?>);
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  test('source metadata supplies identity without a curated entry', () {
    final intelligence = buildBaseIntelligence(
      base: _base(name: 'Identity Base', hallLevel: 18),
    );

    expect(intelligence.baseName.value, 'Identity Base');
    expect(intelligence.baseName.provenance,
        IntelligenceProvenance.sourceMetadata);
    expect(intelligence.hallLevel.value, 'Town Hall 18');
    expect(intelligence.hallLevel.provenance,
        IntelligenceProvenance.sourceMetadata);
    expect(intelligence.villageType.value, 'Home Village');
    expect(intelligence.category.value, 'War');
    expect(intelligence.source.value, 'clash-bases');
    expect(intelligence.creator.value, 'Fixture Creator');
    expect(intelligence.layoutArchetype.display, 'Unavailable');
    expect(intelligence.hasCuratedIntelligence, isFalse);
  });

  test('creator composition becomes a creator-supplied defensive strategy', () {
    final intelligence = buildBaseIntelligence(
      base: _base(
        description: '2x Poison Towers; 4x Ground Bows; 3x Multi Inferno',
        sourceAttribution: 'isabelle1309/COCBaseShowcase (Apr \'25)',
      ),
    );

    final strategy = intelligence.defensiveStrategy;
    expect(strategy.provenance, IntelligenceProvenance.creatorSupplied);
    expect(strategy.value, contains('2 Poison Tower'));
    expect(strategy.value, contains('4 Ground Bow'));
    expect(strategy.value, contains('3 Multi Inferno'));
    expect(strategy.detail, 'isabelle1309/COCBaseShowcase (Apr \'25)');
  });

  test('only specific anti tags produce defensive priorities', () {
    final specific = buildBaseIntelligence(
      base: _base(sourceTags: const ['anti-3-star', 'anti-2-star']),
    );

    expect(
      specific.defensivePriorities.values,
      containsAll(<String>[
        'Holds against 2-star attacks',
        'Holds against 3-star attacks',
      ]),
    );
    expect(
      specific.resistedAttackStrategies.values,
      containsAll(<String>['2-star attacks', '3-star attacks']),
    );
    expect(specific.defensivePriorities.provenance,
        IntelligenceProvenance.sourceMetadata);

    final paired = buildBaseIntelligence(
      base: _base(sourceTags: const ['anti', 'stars']),
    );
    expect(paired.defensivePriorities.values,
        contains('Built against star-rated attacks'));
    expect(paired.resistedAttackStrategies.values,
        contains('Star-rated attacks'));

    final generic = buildBaseIntelligence(
      base: _base(sourceTags: const ['anti']),
    );
    expect(generic.defensivePriorities.isAvailable, isFalse);
    expect(generic.defensivePriorities.display, ['Unavailable']);
    expect(generic.resistedAttackStrategies.isAvailable, isFalse);
    expect(generic.resistedAttackStrategies.display, ['Unavailable']);
  });

  test('unknown values render the exact unavailable label', () {
    final intelligence = buildBaseIntelligence(base: _base());

    expect(intelligence.townHallPlacement.display, 'Unavailable');
    expect(intelligence.defensivePositioning.display, 'Unavailable');
    expect(intelligence.compartmentPathing.display, 'Unavailable');
    expect(intelligence.weaknesses.display, ['Unavailable']);
    expect(intelligence.vulnerabilities.display, ['Unavailable']);
    expect(intelligence.placementConsiderations.display, ['Unavailable']);
  });

  test('curated evidence overrides derived values and is labelled reviewed',
      () {
    const curated = BaseIntelligenceCurated(
      baseId: 'fixture-base',
      layoutArchetype: 'Ring',
      defensiveStrategy: 'Reviewed defensive strategy',
      townHallPlacement: 'Reviewed town hall placement',
      defensivePositioning: 'Reviewed defensive positioning',
      compartmentPathing: 'Reviewed compartment pathing',
      intendedUse: ['War'],
      defensivePriorities: ['Reviewed priority'],
      resistedAttackStrategies: ['Reviewed resisted strategy'],
      strengths: ['Reviewed strength'],
      weaknesses: ['Reviewed weakness'],
      vulnerabilities: ['Reviewed vulnerability'],
      placementConsiderations: ['Reviewed placement consideration'],
      designExplanation: 'Reviewed design explanation.',
      verificationStatus: 'Fortiq reviewed',
      sourceRefs: ['review: fixture'],
    );

    final intelligence = buildBaseIntelligence(base: _base(), curated: curated);

    expect(intelligence.layoutArchetype.value, 'Ring');
    expect(intelligence.layoutArchetype.provenance,
        IntelligenceProvenance.fortiqReviewed);
    expect(intelligence.defensiveStrategy.value, 'Reviewed defensive strategy');
    expect(intelligence.defensiveStrategy.provenance,
        IntelligenceProvenance.fortiqReviewed);
    expect(intelligence.townHallPlacement.provenance,
        IntelligenceProvenance.fortiqReviewed);
    expect(intelligence.defensivePositioning.provenance,
        IntelligenceProvenance.fortiqReviewed);
    expect(intelligence.compartmentPathing.provenance,
        IntelligenceProvenance.fortiqReviewed);
    expect(intelligence.intendedUse.provenance,
        IntelligenceProvenance.fortiqReviewed);
    expect(intelligence.defensivePriorities.provenance,
        IntelligenceProvenance.fortiqReviewed);
    expect(intelligence.resistedAttackStrategies.provenance,
        IntelligenceProvenance.fortiqReviewed);
    expect(intelligence.strengths.provenance,
        IntelligenceProvenance.fortiqReviewed);
    expect(intelligence.weaknesses.provenance,
        IntelligenceProvenance.fortiqReviewed);
    expect(intelligence.vulnerabilities.provenance,
        IntelligenceProvenance.fortiqReviewed);
    expect(intelligence.placementConsiderations.provenance,
        IntelligenceProvenance.fortiqReviewed);
    expect(intelligence.designExplanation.provenance,
        IntelligenceProvenance.fortiqReviewed);
    expect(intelligence.verificationStatus.provenance,
        IntelligenceProvenance.fortiqReviewed);
    expect(intelligence.hasCuratedIntelligence, isTrue);
  });

  test('repository parses the real curated asset and every ID exists upstream',
      () async {
    final repository = IntelligenceRepository(
      assetBundle: _FileAssetBundle(),
      assetPath: _intelligencePath,
    );

    await repository.load();

    expect(repository.curatedCount, greaterThan(0));
    expect(repository.lookup('not-a-real-base'), isNull);

    final curatedJson = _readJson(_intelligencePath);
    final catalogueJson = _readJson(_cataloguePath);
    final curatedEntries = curatedJson['entries']! as List<Object?>;
    final catalogueEntries = catalogueJson['bases']! as List<Object?>;
    final catalogueIds = catalogueEntries
        .map((entry) => (entry! as Map<String, Object?>)['id']! as String)
        .toSet();

    expect(curatedEntries, isNotEmpty);
    for (final value in curatedEntries) {
      final entry = value! as Map<String, Object?>;
      final baseId = entry['baseId']! as String;
      expect(catalogueIds, contains(baseId));
      expect(repository.lookup(baseId), isNotNull);
    }
  });

  test('curated dataset never claims unsupported placement or weakness facts',
      () {
    final curatedJson = _readJson(_intelligencePath);
    final entries = curatedJson['entries']! as List<Object?>;

    for (final value in entries) {
      final entry = value! as Map<String, Object?>;
      expect(entry['townHallPlacement'], isNull);
      expect(entry['defensivePositioning'], isNull);
      expect(entry['compartmentPathing'], isNull);
      expect(entry['weaknesses'], isEmpty);
      expect(entry['vulnerabilities'], isEmpty);
      expect(entry['placementConsiderations'], isEmpty);
    }
  });

  test('repository rejects an unsupported schema version', () async {
    final repository = IntelligenceRepository(
      assetBundle: _MemoryAssetBundle({
        _intelligencePath: jsonEncode({
          'schemaVersion': 2,
          'entries': <Object?>[],
        }),
      }),
      assetPath: _intelligencePath,
    );

    await expectLater(repository.load(), throwsA(isA<FormatException>()));
  });
}

class _FileAssetBundle extends CachingAssetBundle {
  @override
  Future<ByteData> load(String key) async {
    final bytes = await File(key).readAsBytes();
    return ByteData.sublistView(bytes);
  }
}

class _MemoryAssetBundle extends CachingAssetBundle {
  _MemoryAssetBundle(this.assets);

  final Map<String, String> assets;

  @override
  Future<ByteData> load(String key) async {
    final value = assets[key];
    if (value == null) throw FlutterError('Missing fixture asset: $key');
    final bytes = Uint8List.fromList(utf8.encode(value));
    return ByteData.sublistView(bytes);
  }
}
