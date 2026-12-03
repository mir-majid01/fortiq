import 'dart:io';
import 'dart:typed_data';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:fortiq/app/theme/app_theme.dart';
import 'package:fortiq/core/widgets/troop_glyph.dart';
import 'package:fortiq/data/clan_castle/clan_castle_dataset.dart';
import 'package:fortiq/data/models/clan_castle_defence.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  late ClanCastleDataset dataset;

  setUpAll(() async {
    dataset = await ClanCastleDatasetLoader(
      assetBundle: _FileAssetBundle(),
    ).load();
  });

  test('the packaged Clan Castle dataset is internally sound', () {
    expect(dataset.validate(), isEmpty);
  });

  test('published compositions preserve their totals and fit capacity', () {
    final published = dataset.compositions
        .where((composition) => composition.verificationStatus == 'source-published')
        .toList(growable: false);

    expect(published, isNotEmpty);
    for (final composition in published) {
      expect(
        composition.housingSpaceTotal,
        composition.totalHousingSpace,
        reason: composition.id,
      );
      expect(
        composition.housingSpaceTotal,
        lessThanOrEqualTo(dataset.verifiedCapacityFor(composition.townHall)),
        reason: composition.id,
      );
    }
  });

  test('Winter1203 TH6 underfilled composition remains published as written', () {
    final composition = dataset.compositions.firstWhere(
      (candidate) => candidate.id == 'winter1203-th6-wizards-archers',
    );

    expect(composition.townHall, 6);
    expect(composition.housingSpaceTotal, 15);
    expect(composition.totalHousingSpace, 15);
    expect(composition.capacityHousingSpace, 20);
    expect(composition.totalStatus, 'underfills-capacity');
    expect(composition.verificationStatus, 'source-published');
    expect(composition.quantityStatus, 'published');
  });

  test('TH15 and TH17 high-capacity compositions are explicitly inferred', () {
    final inferred = dataset.compositions
        .where((composition) => composition.verificationStatus == 'fortiq-inferred')
        .toList(growable: false);

    expect(inferred, hasLength(2));
    expect(inferred.map((composition) => composition.townHall), containsAll([15, 17]));
    expect(
      inferred.every((composition) => composition.quantityStatus == 'inferred'),
      isTrue,
    );
    expect(inferred.every((composition) => composition.isInferred), isTrue);
  });

  test('halls without attributable presets remain empty', () {
    for (final townHall in [14, 16, 18, 19]) {
      expect(
        dataset.compositionsFor(townHall),
        isEmpty,
        reason: 'Town Hall $townHall has no attributable or inferred preset',
      );
    }
  });

  test('heroes are separate from the housing-space roster', () {
    final heroes = dataset.troops.where((troop) => troop.isHero).toList();
    final heroIds = heroes.map((troop) => troop.id).toSet();

    expect(heroes, hasLength(6));
    expect(
      heroes.every(
        (hero) => hero.housingSpace == null && !hero.includeInRoster,
      ),
      isTrue,
    );
    for (final composition in dataset.compositions) {
      expect(
        composition.units.any((unit) => heroIds.contains(unit.troopId)),
        isFalse,
        reason: composition.id,
      );
    }
  });

  test('validate detects excess capacity and unknown troop references', () {
    final broken = ClanCastleDataset(
      schemaVersion: ClanCastleDataset.supportedSchemaVersion,
      datasetVersion: 'test',
      asOf: '2026-11-27',
      gameVersion: null,
      sources: const [],
      capacities: [
        ClanCastleCapacity(
          townHall: 1,
          clanCastleLevel: 0,
          housingCapacity: 0,
          evidenceStatus: 'verified',
          sourceRefs: const [],
        ),
      ],
      troops: [
        ClanCastleTroop(
          id: 'barbarian',
          dataId: 1000000,
          name: 'Barbarian',
          kind: 'troop',
          housingSpace: 1,
          eligibility: ClanCastleEligibility.eligible,
          eligibilityNote: '',
          includeInRoster: true,
          sourceRefs: const [],
        ),
      ],
      compositions: [
        ClanCastleComposition(
          id: 'broken-over-capacity',
          title: 'Standard Defence',
          purpose: 'Test fixture that exceeds capacity.',
          townHall: 1,
          units: [
            const ClanCastleCompositionUnit(troopId: 'barbarian', quantity: 2),
          ],
          totalHousingSpace: 2,
          capacityHousingSpace: 0,
          quantityStatus: 'published',
          totalStatus: 'exceeds-capacity',
          verificationStatus: 'source-published',
          gameVersion: null,
          explanation: null,
          sourceRefs: const [],
        ),
        ClanCastleComposition(
          id: 'broken-unknown-troop',
          title: 'Alternative Composition',
          purpose: 'Test fixture that references an unknown troop.',
          townHall: 1,
          units: [
            const ClanCastleCompositionUnit(troopId: 'missing-troop', quantity: 1),
          ],
          totalHousingSpace: null,
          capacityHousingSpace: 0,
          quantityStatus: 'published',
          totalStatus: 'unknown',
          verificationStatus: 'source-published',
          gameVersion: null,
          explanation: null,
          sourceRefs: const [],
        ),
      ],
    );

    final violations = broken.validate();

    expect(violations, isNotEmpty);
    expect(
      violations.any((violation) => violation.contains('exceeds')),
      isTrue,
    );
    expect(
      violations.any((violation) => violation.contains('unknown troop')),
      isTrue,
    );
  });

  test('Town Hall lookups return the expected Clan Castle records', () {
    expect(dataset.compositionsFor(6), isNotEmpty);
    expect(
      dataset.compositionsFor(6).every((composition) => composition.townHall == 6),
      isTrue,
    );
    expect(dataset.capacityFor(13)?.housingCapacity, 45);
  });

  test('the dataset does not claim an authoritative game version', () {
    expect(dataset.gameVersion, isNull);
    expect(
      dataset.compositions.every((composition) => composition.gameVersion == null),
      isTrue,
    );
  });

  testWidgets('TroopGlyph paints known and unknown troop ids safely', (
    tester,
  ) async {
    await tester.pumpWidget(
      MaterialApp(
        theme: buildFortiqTheme(),
        home: const Scaffold(
          body: Row(
            children: [
              TroopGlyph(troopId: 'dragon'),
              TroopGlyph(troopId: 'not-a-real-troop'),
            ],
          ),
        ),
      ),
    );
    await tester.pump();

    expect(find.byType(TroopGlyph), findsNWidgets(2));
    final painters = tester
        .widgetList<CustomPaint>(find.byType(CustomPaint))
        .where((paint) => paint.painter is TroopGlyphPainter)
        .toList(growable: false);
    expect(painters, hasLength(2));
    expect(tester.takeException(), isNull);
  });
}

class _FileAssetBundle extends CachingAssetBundle {
  @override
  Future<ByteData> load(String key) async {
    final file = File(key);
    if (!file.existsSync()) {
      throw FlutterError('Missing test asset: $key');
    }
    final bytes = await file.readAsBytes();
    return ByteData.sublistView(Uint8List.fromList(bytes));
  }
}
