import 'dart:io';
import 'dart:typed_data';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:fortiq/app/theme/app_theme.dart';
import 'package:fortiq/core/widgets/troop_glyph.dart';
import 'package:fortiq/data/clan_castle/clan_castle_dataset.dart';
import 'package:fortiq/data/models/base_layout.dart';
import 'package:fortiq/data/models/clan_castle_defence.dart';
import 'package:fortiq/features/base_detail/widgets/clan_castle_section.dart';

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

  test('every Town Hall carries the published Clan Castle level and capacity', () {
    // Read from the Clash of Clans Wiki Clan Castle statistics table,
    // permanent revision 626623 (2026-11-19). The level is the one the Town
    // Hall unlocks, not the level one above it: Town Hall 5 still has a level
    // 2 Clan Castle and Town Hall 18 still has a level 14 Clan Castle.
    const expected = <int, (int, int)>{
      1: (0, 0),
      2: (1, 10),
      3: (1, 10),
      4: (2, 15),
      5: (2, 15),
      6: (3, 20),
      7: (3, 20),
      8: (4, 25),
      9: (5, 30),
      10: (6, 35),
      11: (7, 35),
      12: (8, 40),
      13: (9, 45),
      14: (10, 45),
      15: (11, 50),
      16: (12, 50),
      17: (13, 55),
      18: (14, 55),
      19: (15, 60),
    };

    expect(dataset.capacities, hasLength(expected.length));
    for (final entry in expected.entries) {
      final capacity = dataset.capacityFor(entry.key);
      expect(capacity, isNotNull, reason: 'Town Hall ${entry.key}');
      expect(
        capacity!.clanCastleLevel,
        entry.value.$1,
        reason: 'Clan Castle level for Town Hall ${entry.key}',
      );
      expect(
        capacity.housingCapacity,
        entry.value.$2,
        reason: 'Housing capacity for Town Hall ${entry.key}',
      );
    }
  });

  test('every rostered troop keeps its published housing-space cost', () {
    // The Clan Castle deployment-order list on the wiki publishes the housing
    // space of every troop that can be housed, so the whole roster can be
    // locked against it.
    const expected = <String, int>{
      'barbarian': 1,
      'archer': 1,
      'goblin': 1,
      'wall-breaker': 2,
      'minion': 2,
      'sneaky-goblin': 3,
      'wizard': 4,
      'giant': 5,
      'balloon': 5,
      'hog-rider': 5,
      'super-barbarian': 5,
      'bowler': 6,
      'miner': 6,
      'headhunter': 6,
      'valkyrie': 8,
      'super-wall-breaker': 8,
      'rocket-balloon': 8,
      'baby-dragon': 10,
      'super-giant': 10,
      'super-wizard': 10,
      'witch': 12,
      'super-archer': 12,
      'super-minion': 12,
      'super-hog-rider': 12,
      'healer': 14,
      'ice-golem': 15,
      'inferno-dragon': 15,
      'druid': 16,
      'thrower': 16,
      'yeti': 18,
      'furnace': 18,
      'dragon': 20,
      'super-valkyrie': 20,
      'apprentice-warden': 20,
      'root-rider': 20,
      'super-miner': 24,
      'pekka': 25,
      'dragon-rider': 25,
      'golem': 30,
      'lava-hound': 30,
      'electro-dragon': 30,
      'super-bowler': 30,
      'electro-titan': 32,
      'super-yeti': 35,
      'meteor-golem': 40,
      'super-witch': 40,
      'ice-hound': 40,
      'super-dragon': 40,
      'ruin-witch': 26,
    };

    for (final entry in expected.entries) {
      final troop = dataset.troop(entry.key);
      expect(troop, isNotNull, reason: entry.key);
      expect(troop!.housingSpace, entry.value, reason: entry.key);
      expect(troop.includeInRoster, isTrue, reason: entry.key);
    }
  });

  test('the Ruin Witch is recorded as a discouraged Clan Castle troop', () {
    final ruinWitch = dataset.troop('ruin-witch');

    expect(ruinWitch, isNotNull);
    expect(ruinWitch!.housingSpace, 26);
    expect(ruinWitch.eligibility, ClanCastleEligibility.limited);
    expect(ruinWitch.eligibilityNote, isNotEmpty);
  });

  test('every source reference resolves and every source URL is live', () {
    const liveUrls = {
      'https://clashofclans.fandom.com/wiki/Clan_Castle',
      'https://clashofclans.fandom.com/wiki/Clan_Castle/Guide/Winter1203',
      'https://clashofclans.fandom.com/wiki/Clan_Castle/Guide/VexMania',
      'https://clashofclans.fandom.com/wiki/Clan_Castle/Guide/Micah_Martins_4_July',
      'https://clashofclans.fandom.com/wiki/Hero_Hall',
    };

    final sourceIds = dataset.sources.map((source) => source.id).toSet();
    expect(sourceIds, hasLength(dataset.sources.length));

    for (final source in dataset.sources) {
      expect(
        liveUrls,
        contains(source.url),
        reason: '${source.id} points at an unverified or dead URL',
      );
    }

    final referenced = <String>{};
    for (final capacity in dataset.capacities) {
      referenced.addAll(capacity.sourceRefs);
    }
    for (final troop in dataset.troops) {
      referenced.addAll(troop.sourceRefs);
    }
    for (final composition in dataset.compositions) {
      referenced.addAll(composition.sourceRefs);
    }
    for (final id in referenced) {
      expect(sourceIds, contains(id), reason: 'Undeclared source: $id');
    }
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

  testWidgets('the panel shows the published Clan Castle level for a hall', (
    tester,
  ) async {
    tester.view.devicePixelRatio = 1;
    tester.view.physicalSize = const Size(390, 844);
    addTearDown(tester.view.reset);

    const base = BaseLayout(
      id: 'cc-th15',
      name: 'Clan Castle Fixture',
      village: Village.home,
      hallLevel: 15,
      categories: ['War'],
      layoutStyle: '',
      previewSeed: 1,
      creator: Creator(name: 'Fixture Builder'),
      isSample: false,
      gameLink: 'https://link.clashofclans.com/en?action=OpenLayout&id=x',
    );

    await tester.pumpWidget(
      MaterialApp(
        theme: buildFortiqTheme(),
        home: Scaffold(
          body: SingleChildScrollView(
            child: ClanCastleSection(base: base, dataset: dataset),
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();

    // Town Hall 15 unlocks a level 11 Clan Castle, not a level 13 one.
    expect(find.text('Level 11'), findsOneWidget);
    expect(find.text('Level 13'), findsNothing);
    expect(find.text('50 housing spaces'), findsOneWidget);
  });

  testWidgets('the panel describes the published deployment order', (
    tester,
  ) async {
    tester.view.devicePixelRatio = 1;
    tester.view.physicalSize = const Size(390, 844);
    addTearDown(tester.view.reset);

    const base = BaseLayout(
      id: 'cc-th6',
      name: 'Clan Castle Fixture',
      village: Village.home,
      hallLevel: 6,
      categories: ['War'],
      layoutStyle: '',
      previewSeed: 1,
      creator: Creator(name: 'Fixture Builder'),
      isSample: false,
      gameLink: 'https://link.clashofclans.com/en?action=OpenLayout&id=x',
    );

    await tester.pumpWidget(
      MaterialApp(
        theme: buildFortiqTheme(),
        home: Scaffold(
          body: SingleChildScrollView(
            child: ClanCastleSection(base: base, dataset: dataset),
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();

    final behaviour = tester
        .widgetList<Text>(find.byType(Text))
        .map((text) => text.data ?? '')
        .where((data) => data.contains('Clan Castle behaviour'))
        .toList(growable: false);

    expect(behaviour, isNotEmpty);
    expect(behaviour.first, contains('internal order'));
    expect(behaviour.first, contains('Guard Mode'));
    expect(behaviour.first, isNot(contains('at random')));
    expect(behaviour.first, isNot(contains('Official')));
  });

  testWidgets('the behaviour note is shown even without a composition', (
    tester,
  ) async {
    tester.view.devicePixelRatio = 1;
    tester.view.physicalSize = const Size(390, 844);
    addTearDown(tester.view.reset);

    // Town Hall 19 has a verified Clan Castle but no attributable preset.
    const base = BaseLayout(
      id: 'cc-th19',
      name: 'Clan Castle Fixture',
      village: Village.home,
      hallLevel: 19,
      categories: ['War'],
      layoutStyle: '',
      previewSeed: 1,
      creator: Creator(name: 'Fixture Builder'),
      isSample: false,
      gameLink: 'https://link.clashofclans.com/en?action=OpenLayout&id=x',
    );

    await tester.pumpWidget(
      MaterialApp(
        theme: buildFortiqTheme(),
        home: Scaffold(
          body: SingleChildScrollView(
            child: ClanCastleSection(base: base, dataset: dataset),
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.byKey(const Key('clan-castle-empty')), findsOneWidget);
    expect(find.textContaining('Clan Castle behaviour'), findsOneWidget);
    expect(find.text('Level 15'), findsOneWidget);
    expect(find.text('60 housing spaces'), findsOneWidget);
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
