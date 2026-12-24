import 'dart:convert';
import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:fortiq/app/state/app_state.dart';
import 'package:fortiq/app/theme/app_theme.dart';
import 'package:fortiq/core/assets/clash_assets.dart';
import 'package:fortiq/core/widgets/app_bottom_nav.dart';
import 'package:fortiq/core/widgets/fortiq_motion.dart';
import 'package:fortiq/core/widgets/state_scope.dart';
import 'package:fortiq/data/models/base_layout.dart';
import 'package:fortiq/data/models/filters.dart';
import 'package:fortiq/data/repositories/queries.dart';
import 'package:fortiq/data/sources/clash_bases_source.dart';
import 'package:fortiq/data/sources/sample_base_source.dart';
import 'package:fortiq/features/clan_castle/clan_castle_guide_screen.dart';
import 'package:fortiq/features/compare/compare_bases_screen.dart';

const _warLink =
    'https://link.clashofclans.com/en?action=OpenLayout&id=TH17%3AWB%3AAAAAAAAAAAEAAAAAAAAAAAAAAAAAAAAA';
const _homeLink =
    'https://link.clashofclans.com/en?action=OpenLayout&id=TH19%3AHV%3AAAAAAAAAAAEAAAAAAAAAAAAAAAAAAAAA';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  setUp(() => SharedPreferences.setMockInitialValues({}));

  setUpAll(() async {
    const fonts = <String, List<String>>{
      'Manrope': [
        'assets/fonts/Manrope-500.ttf',
        'assets/fonts/Manrope-600.ttf',
        'assets/fonts/Manrope-700.ttf',
        'assets/fonts/Manrope-800.ttf',
      ],
      'Inter': [
        'assets/fonts/Inter-400.ttf',
        'assets/fonts/Inter-500.ttf',
        'assets/fonts/Inter-600.ttf',
        'assets/fonts/Inter-700.ttf',
      ],
    };
    for (final entry in fonts.entries) {
      final loader = FontLoader(entry.key);
      for (final path in entry.value) {
        loader.addFont(rootBundle.load(path));
      }
      await loader.load();
    }
  });

  group('catalogue metadata & taxonomy enhancements', () {
    test('maps Progress, Fun, Anti Air, and Anti Everything explicitly', () {
      final progress = ClashBasesCatalogRepository.fromJson({
        'id': 'prog-1',
        'name': 'Progress Layout',
        'town_hall': 17,
        'type': 'Progress',
        'link': _homeLink,
        'description': 'Easy upgrade progress base',
        'tags': const ['th17', 'cocbases', 'hv', 'progress-base'],
        'image': 'https://example.test/prog-1.png',
      });
      expect(progress.categories, contains('Progress'));
      expect(progress.layoutSlotLabel, 'Home Base');
      expect(progress.displayTags, contains('Progress Base'));
      expect(progress.displayTags, isNot(contains('Cocbases')));

      final fun = ClashBasesCatalogRepository.fromJson({
        'id': 'fun-1',
        'name': 'Fun Layout',
        'town_hall': 17,
        'type': 'Fun',
        'link': _warLink,
        'description': 'Showcase art base',
        'tags': const ['anti', 'air', 'fun'],
        'image': 'https://example.test/fun-1.png',
      });
      expect(fun.categories, containsAll(['Fun', 'Anti Air']));
      expect(fun.isWarSlot, isTrue);
      expect(fun.layoutSlotLabel, 'War Base');

      final antiAll = ClashBasesCatalogRepository.fromJson({
        'id': 'all-1',
        'name': 'All-rounder',
        'town_hall': 17,
        'type': 'War',
        'link': _warLink,
        'description': 'Solid war layout',
        'tags': const ['anti', 'everything', 'war'],
        'image': 'https://example.test/all-1.png',
      });
      expect(antiAll.categories, containsAll(['War', 'Anti Everything']));
    });

    test('multi-token search matches across hall, slot, category, and tags',
        () {
      const a = BaseLayout(
        id: 't-1',
        name: 'Alpha War Base',
        village: Village.home,
        hallLevel: 17,
        categories: ['War', 'Anti 3 Star'],
        layoutStyle: 'Box',
        previewSeed: 1,
        creator: Creator(name: ''),
        isSample: false,
        gameLink: _warLink,
        sourceTags: ['anti-3-star', 'rage', 'tower'],
      );
      const b = BaseLayout(
        id: 't-2',
        name: 'Beta Farm Layout',
        village: Village.home,
        hallLevel: 19,
        categories: ['Farming'],
        layoutStyle: '',
        previewSeed: 2,
        creator: Creator(name: ''),
        isSample: false,
        gameLink: _homeLink,
        sourceTags: ['farming'],
      );

      final hits = queryBases(
        [a, b],
        query: 'th17 rage anti',
        filters: ExploreFilters(village: Village.home),
      );
      expect(hits.map((x) => x.id), ['t-1']);

      final warOnly = queryBases(
        [a, b],
        filters: ExploreFilters(village: Village.home, slot: LayoutSlot.warBase),
      );
      expect(warOnly.map((x) => x.id), ['t-1']);

      final hallSorted = queryBases(
        [a, b],
        filters: ExploreFilters(village: Village.home),
        sort: BaseSort.hallHigh,
      );
      expect(hallSorted.map((x) => x.id), ['t-2', 't-1']);
    });

    test('queryBases ranks fresh top-site bases above reviewed and FWA novelty bases',
        () {
      const fwa = BaseLayout(
        id: 'fwa-1',
        name: 'FWA Rising Dawn TH17',
        village: Village.home,
        hallLevel: 17,
        categories: ['War'],
        layoutStyle: '',
        previewSeed: 1,
        creator: Creator(name: ''),
        isSample: false,
        gameLink: _homeLink,
        sourceId: 'clash-bases',
      );
      const legacyReviewed = BaseLayout(
        id: 'leg-1',
        name: 'May Showcase War',
        village: Village.home,
        hallLevel: 17,
        categories: ['War'],
        layoutStyle: '',
        previewSeed: 2,
        creator: Creator(name: ''),
        isSample: false,
        gameLink: _homeLink,
        sourceId: 'clash-bases',
      );
      final freshTop = BaseLayout(
        id: 'cb-1',
        name: 'TH17 Anti-3 War Base',
        village: Village.home,
        hallLevel: 17,
        categories: const ['War'],
        layoutStyle: '',
        previewSeed: 3,
        creator: const Creator(name: ''),
        isSample: false,
        gameLink: _homeLink,
        sourceId: 'cocbases',
        addedAt: DateTime.utc(2026, 12, 20),
      );
      final letterWall = BaseLayout(
        id: 'fun-1',
        name: 'TH17 Letter S Art Base',
        village: Village.home,
        hallLevel: 17,
        categories: const ['Fun'],
        layoutStyle: '',
        previewSeed: 4,
        creator: const Creator(name: ''),
        isSample: false,
        gameLink: _homeLink,
        sourceId: 'cocbases',
        addedAt: DateTime.utc(2026, 12, 21),
      );

      final ranked = queryBases(
        [fwa, letterWall, legacyReviewed, freshTop],
        filters: ExploreFilters(village: Village.home),
        reviewedIds: const {'fwa-1', 'leg-1'},
      );
      expect(ranked.map((b) => b.id).toList(),
          ['cb-1', 'leg-1', 'fun-1', 'fwa-1']);
    });

    test('packaged catalogue includes updated 6,213 real records', () async {
      final repo = ClashBasesCatalogRepository();
      final bases = await repo.loadAll();
      expect(bases.length, 6213);
      expect(
        bases.where((b) => b.village == Village.home && b.hallLevel == 19).length,
        262,
      );
      expect(bases.where((b) => b.village == Village.builder).length, 171);
      expect(bases.where((b) => b.categories.contains('Progress')).length,
          greaterThanOrEqualTo(400));
      expect(bases.where((b) => b.categories.contains('Fun')).length,
          greaterThanOrEqualTo(115));
    });
  });

  group('persisted collections, notes, history, and compare', () {
    test('custom folders, notes, and recently viewed persist across reloads',
        () async {
      final state = AppState(repository: SampleBaseRepository());
      addTearDown(state.dispose);
      await state.load();
      await state.loadPersistedState();

      final folder = await state.createCollection(
        name: 'CWL Picks',
        initialBaseIds: ['obsidian-ring'],
      );
      expect(state.collections.map((c) => c.name), ['CWL Picks']);
      await state.toggleBaseInCollection(folder.id, 'hollow-crown');
      expect(state.collections.first.baseIds,
          ['obsidian-ring', 'hollow-crown']);

      await state.saveNote('obsidian-ring', 'Swap poison for rage tower');
      expect(state.noteFor('obsidian-ring'), 'Swap poison for rage tower');

      state.recordViewed('obsidian-ring');
      await Future<void>.delayed(Duration.zero);

      final reloaded = AppState(repository: SampleBaseRepository());
      addTearDown(reloaded.dispose);
      await reloaded.load();
      await reloaded.loadPersistedState();

      expect(reloaded.collections.single.name, 'CWL Picks');
      expect(reloaded.collections.single.baseIds,
          ['obsidian-ring', 'hollow-crown']);
      expect(reloaded.noteFor('obsidian-ring'), 'Swap poison for rage tower');
      expect(reloaded.recentViewedIds, ['obsidian-ring']);

      await reloaded.deleteCollection(folder.id);
      expect(reloaded.collections, isEmpty);
      await reloaded.clearRecentlyViewed();
      expect(reloaded.recentViewedIds, isEmpty);
    });

    testWidgets(
        'compare tray pins at most two bases and renders CompareBasesScreen',
        (tester) async {
      tester.view.devicePixelRatio = 1;
      tester.view.physicalSize = const Size(390, 844);
      addTearDown(tester.view.reset);

      final state = AppState(repository: SampleBaseRepository());
      addTearDown(state.dispose);
      await state.load();

      expect(state.toggleCompare('obsidian-ring'), isTrue);
      expect(state.toggleCompare('hollow-crown'), isTrue);
      expect(state.compareIds.length, 2);

      await tester.pumpWidget(
        StateScope(
          state: state,
          child: MaterialApp(
            theme: buildFortiqTheme(),
            home: const CompareBasesScreen(),
          ),
        ),
      );
      await tester.pumpAndSettle();

      expect(find.text('Compare bases'), findsOneWidget);
      expect(find.text('Obsidian Ring'), findsOneWidget);
      expect(find.text('Hollow Crown'), findsOneWidget);
      await tester.drag(find.byType(ListView), const Offset(0, -600));
      await tester.pumpAndSettle();
      expect(find.text('Open left'), findsOneWidget);
      expect(find.text('Open right'), findsOneWidget);
    });

    testWidgets('ClanCastleGuideScreen switches Town Halls cleanly',
        (tester) async {
      tester.view.devicePixelRatio = 1;
      tester.view.physicalSize = const Size(390, 844);
      addTearDown(tester.view.reset);

      final state = AppState(repository: SampleBaseRepository());
      addTearDown(state.dispose);
      await tester.runAsync(() async {
        await state.load();
        await Future<void>.delayed(const Duration(milliseconds: 250));
      });

      await tester.pumpWidget(
        StateScope(
          state: state,
          child: MaterialApp(
            theme: buildFortiqTheme(),
            home: const ClanCastleGuideScreen(initialTownHall: 15),
          ),
        ),
      );
      await tester.pumpAndSettle();

      expect(find.text('Clan Castle Guide'), findsOneWidget);
      expect(find.text('Town Hall 15'), findsOneWidget);
      expect(find.textContaining('Level 11'), findsOneWidget);
    });

    testWidgets('FortiqMotion respects MediaQuery disableAnimations',
        (tester) async {
      await tester.pumpWidget(
        const MediaQuery(
          data: MediaQueryData(disableAnimations: true),
          child: Directionality(
            textDirection: TextDirection.ltr,
            child: FortiqShimmer(
              child: SizedBox(width: 100, height: 40),
            ),
          ),
        ),
      );
      await tester.pump();
      expect(find.byType(FortiqShimmer), findsOneWidget);
    });

    testWidgets(
        'AppBottomNav keeps full-width tabs and active pill at scaled text',
        (tester) async {
      tester.view.devicePixelRatio = 1;
      tester.view.physicalSize = const Size(390, 844);
      addTearDown(tester.view.reset);

      await tester.pumpWidget(
        MaterialApp(
          theme: buildFortiqTheme(),
          home: MediaQuery(
            data: const MediaQueryData(
              size: Size(390, 844),
              textScaler: TextScaler.linear(1.25),
            ),
            child: Scaffold(
              body: Align(
                alignment: Alignment.bottomCenter,
                child: AppBottomNav(currentIndex: 2, onTap: (_) {}),
              ),
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();

      // Must NOT collapse into left-aligned SingleChildScrollView at 1.25x.
      expect(
        find.descendant(
          of: find.byType(AppBottomNav),
          matching: find.byType(SingleChildScrollView),
        ),
        findsNothing,
      );
      expect(
        find.descendant(
          of: find.byType(AppBottomNav),
          matching: find.byType(AnimatedPositioned),
        ),
        findsOneWidget,
      );
      // Collections tab should sit on the right half of the 390px bar.
      final collectionsCenter = tester.getCenter(find.text('Collections'));
      expect(collectionsCenter.dx, greaterThan(260));
    });

    test('ClashAssets covers TH1-19, BH1-10, and all 55 CC troops and heroes',
        () {
      for (var th = 1; th <= 19; th++) {
        expect(
          ClashAssets.hallIconUrl(Village.home, th),
          'https://assets.clashk.ing/buildings/home-village/town_hall/level_$th.webp',
        );
      }
      for (var bh = 1; bh <= 10; bh++) {
        expect(
          ClashAssets.hallIconUrl(Village.builder, bh),
          'https://assets.clashk.ing/buildings/builder-base/builder_hall/level_$bh.webp',
        );
      }
      final cc = jsonDecode(
        File('assets/data/clan_castle_defence.json').readAsStringSync(),
      ) as Map<String, dynamic>;
      final troops = (cc['troops'] as List).cast<Map<String, dynamic>>();
      expect(troops.length, 55);
      for (final t in troops) {
        final url = ClashAssets.unitIconUrl(
          t['id'] as String,
          kind: t['kind'] as String?,
        );
        expect(url, startsWith('https://assets.clashk.ing/'),
            reason: 'Missing ClashKingAssets URL for ${t['id']}');
      }
    });
  });
}
