import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:fortiq/app/app.dart';
import 'package:fortiq/app/router.dart';
import 'package:fortiq/app/settings/app_settings.dart';
import 'package:fortiq/app/state/app_state.dart';
import 'package:fortiq/app/theme/app_palette.dart';
import 'package:fortiq/app/theme/app_spacing.dart';
import 'package:fortiq/app/theme/app_theme.dart';
import 'package:fortiq/core/icons/fortiq_icons.dart';
import 'package:fortiq/core/storage/local_store.dart';
import 'package:fortiq/core/widgets/chips.dart';
import 'package:fortiq/core/widgets/state_scope.dart';
import 'package:fortiq/data/models/base_layout.dart';
import 'package:fortiq/data/models/filters.dart';
import 'package:fortiq/data/sources/sample_base_source.dart';
import 'package:fortiq/features/home/home_screen.dart';
import 'package:fortiq/features/settings/about_screen.dart';
import 'package:fortiq/features/settings/settings_screen.dart';
import 'package:fortiq/features/settings/widgets/settings_rows.dart';
import 'package:fortiq/features/splash/splash_screen.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  setUp(() {
    SharedPreferences.setMockInitialValues(<String, Object>{});
  });

  group('AppSettings model', () {
    test('defaults to the approved dark, gold, comfortable appearance', () {
      expect(AppSettings.defaults.themeMode, FortiqThemeMode.dark);
      expect(AppSettings.defaults.accent, AppAccent.gold);
      expect(AppSettings.defaults.density, FortiqDensity.comfortable);
      expect(AppSettings.defaults.reducedMotion, isFalse);
      expect(AppSettings.defaults.hapticsEnabled, isTrue);
      expect(AppSettings.defaults.confirmExternalLinks, isTrue);
      expect(AppSettings.defaults.imageLoading, ImageLoadingMode.automatic);
      expect(AppSettings.defaults.defaultExploreSort, BaseSort.topRated);
      expect(AppSettings.defaults.defaultVillage, Village.home);
    });

    test('round-trips every preference through a map', () {
      const settings = AppSettings(
        themeMode: FortiqThemeMode.system,
        accent: AppAccent.jade,
        density: FortiqDensity.compact,
        reducedMotion: true,
        hapticsEnabled: false,
        confirmExternalLinks: false,
        imageLoading: ImageLoadingMode.reduced,
        defaultExploreSort: BaseSort.newest,
        defaultVillage: Village.builder,
      );

      expect(AppSettings.fromMap(settings.toMap()), settings);
    });

    test('falls back to defaults for unreadable stored values', () {
      final restored = AppSettings.fromMap(<String, Object?>{
        'themeMode': 'neon',
        'accent': 7,
        'density': null,
        'reducedMotion': 'yes',
        'imageLoading': 'ultra',
        'defaultExploreSort': 'random',
        'defaultVillage': 'castle',
      });

      expect(restored, AppSettings.defaults);
    });

    test('copyWith changes only the requested preference', () {
      final next = AppSettings.defaults.copyWith(themeMode: FortiqThemeMode.light);

      expect(next.themeMode, FortiqThemeMode.light);
      expect(next.accent, AppAccent.gold);
      expect(next.density, FortiqDensity.comfortable);
    });
  });

  group('Settings persistence', () {
    test('the store writes and reads the settings payload', () async {
      const store = LocalStore();
      const settings = AppSettings(
        themeMode: FortiqThemeMode.light,
        accent: AppAccent.azure,
        density: FortiqDensity.compact,
        reducedMotion: true,
        hapticsEnabled: false,
        confirmExternalLinks: false,
        imageLoading: ImageLoadingMode.full,
        defaultExploreSort: BaseSort.mostCopied,
        defaultVillage: Village.builder,
      );

      await store.saveSettings(settings.toMap());

      expect(AppSettings.fromMap(await store.loadSettings()), settings);
    });

    test('a missing settings record yields the defaults', () async {
      expect(
        AppSettings.fromMap(await const LocalStore().loadSettings()),
        AppSettings.defaults,
      );
    });

    test('the app state restores persisted settings on start-up', () async {
      const stored = AppSettings(
        themeMode: FortiqThemeMode.system,
        accent: AppAccent.jade,
        density: FortiqDensity.compact,
        imageLoading: ImageLoadingMode.reduced,
      );
      await const LocalStore().saveSettings(stored.toMap());

      final state = AppState(repository: SampleBaseRepository());
      addTearDown(state.dispose);
      await state.loadPersistedState();

      expect(state.settings.themeMode, FortiqThemeMode.system);
      expect(state.settings.accent, AppAccent.jade);
      expect(state.settings.density, FortiqDensity.compact);
      expect(state.settings.imageLoading, ImageLoadingMode.reduced);
    });

    test('a settings change is written to disk before it is published',
        () async {
      final state = AppState(repository: SampleBaseRepository());
      addTearDown(state.dispose);
      await state.loadPersistedState();

      await state.setThemeMode(FortiqThemeMode.light);

      expect(state.settings.themeMode, FortiqThemeMode.light);
      final stored = AppSettings.fromMap(await const LocalStore().loadSettings());
      expect(stored.themeMode, FortiqThemeMode.light);
    });

    test('restore defaults returns every preference to its factory value',
        () async {
      final state = AppState(repository: SampleBaseRepository());
      addTearDown(state.dispose);
      await state.loadPersistedState();

      await state.setThemeMode(FortiqThemeMode.light);
      await state.setAccent(AppAccent.azure);
      await state.setDensity(FortiqDensity.compact);
      await state.setReducedMotion(true);
      await state.setHapticsEnabled(false);
      await state.setConfirmExternalLinks(false);
      await state.setImageLoading(ImageLoadingMode.full);
      await state.setDefaultExploreSort(BaseSort.newest);
      await state.setDefaultVillage(Village.builder);

      await state.restoreDefaultSettings();

      expect(state.settings, AppSettings.defaults);
      final stored = AppSettings.fromMap(await const LocalStore().loadSettings());
      expect(stored, AppSettings.defaults);
    });
  });

  group('Theme', () {
    testWidgets('changing the theme mode repaints every screen at once',
        (tester) async {
      tester.view.devicePixelRatio = 1;
      tester.view.physicalSize = const Size(390, 844);
      addTearDown(tester.view.reset);

      final state = await _pumpApp(tester);

      expect(
        Theme.of(tester.element(find.byType(MainShell))).brightness,
        Brightness.dark,
      );
      final darkBackground =
          tester.element(find.byType(MainShell)).palette.background;

      await state.setThemeMode(FortiqThemeMode.light);
      await tester.pumpAndSettle();

      expect(
        Theme.of(tester.element(find.byType(MainShell))).brightness,
        Brightness.light,
      );
      final lightBackground =
          tester.element(find.byType(MainShell)).palette.background;
      expect(lightBackground, isNot(darkBackground));
    });

    testWidgets('the light design is its own palette, not an inverted dark one',
        (tester) async {
      final dark = FortiqPalette.resolve(
        brightness: Brightness.dark,
        accent: AppAccent.gold,
      );
      final light = FortiqPalette.resolve(
        brightness: Brightness.light,
        accent: AppAccent.gold,
      );

      expect(dark.background.computeLuminance(),
          lessThan(light.background.computeLuminance()));
      expect(dark.textPrimary.computeLuminance(),
          greaterThan(light.textPrimary.computeLuminance()));
      expect(light.background, isNot(dark.background));
      expect(light.textPrimary, isNot(dark.textPrimary));
      expect(light.accentBase, isNot(dark.accentBase));
    });

    testWidgets('an icon without an explicit colour follows the theme',
        (tester) async {
      late BuildContext lightContext;
      await tester.pumpWidget(
        MaterialApp(
          theme: buildFortiqTheme(brightness: Brightness.light),
          home: Builder(
            builder: (context) {
              lightContext = context;
              return const SizedBox.shrink();
            },
          ),
        ),
      );

      expect(
        FortiqIcon.resolveColor(lightContext, null),
        lightContext.palette.textPrimary,
      );
      expect(
        FortiqIcon.resolveColor(lightContext, null),
        isNot(const Color(0xFFFFFFFF)),
        reason: 'a default icon must stay visible on a light surface',
      );
      expect(
        FortiqIcon.resolveColor(lightContext, const Color(0xFF123456)),
        const Color(0xFF123456),
        reason: 'an explicit colour always wins',
      );
    });

    testWidgets('the hairline border stays visible on a light surface',
        (tester) async {
      final light = FortiqPalette.resolve(
        brightness: Brightness.light,
        accent: AppAccent.gold,
      );

      expect(
        light.borderHairline,
        isNot(const Color(0xFFFFFFFF)),
        reason: 'a white hairline would vanish on the light surface',
      );
      expect(
        light.borderHairline.computeLuminance(),
        lessThan(light.surface.computeLuminance()),
      );
      // The dark palette keeps the exact hairline the Home screen was using.
      expect(FortiqPalette.dark().borderHairline, const Color(0x0DFFFFFF));
    });

    testWidgets('the accent choice reaches every screen', (tester) async {
      final state = await _pumpApp(tester);

      expect(
        tester.element(find.byType(MainShell)).palette.accent,
        AppAccent.gold,
      );

      await state.setAccent(AppAccent.jade);
      await tester.pumpAndSettle();

      expect(
        tester.element(find.byType(MainShell)).palette.accent,
        AppAccent.jade,
      );
    });

    testWidgets('reduced motion is published to the whole tree',
        (tester) async {
      final state = await _pumpApp(tester);

      expect(
        MediaQuery.of(tester.element(find.byType(MainShell))).disableAnimations,
        isFalse,
      );

      await state.setReducedMotion(true);
      await tester.pumpAndSettle();

      expect(
        MediaQuery.of(tester.element(find.byType(MainShell))).disableAnimations,
        isTrue,
      );
    });

    test('the compact density tightens the shared spacing scale', () {
      final comfortable = buildFortiqTheme(
        brightness: Brightness.dark,
        density: FortiqDensity.comfortable,
      );
      final compact = buildFortiqTheme(
        brightness: Brightness.dark,
        density: FortiqDensity.compact,
      );

      final comfortableSpacing =
          comfortable.extension<FortiqSpacingExtension>();
      final compactSpacing = compact.extension<FortiqSpacingExtension>();
      expect(comfortableSpacing, isNotNull);
      expect(compactSpacing, isNotNull);
      final comfortableScale = comfortableSpacing!.spacing.scale;
      final compactScale = compactSpacing!.spacing.scale;
      expect(compactScale, lessThan(comfortableScale));
      expect(compactSpacing.spacing.gap(20), lessThan(20));
      expect(comfortableSpacing.spacing.gap(20), 20);
    });
  });

  group('Settings screen', () {
    testWidgets('the home header opens Settings and no profile tab exists',
        (tester) async {
      final semantics = tester.ensureSemantics();
      tester.view.devicePixelRatio = 1;
      tester.view.physicalSize = const Size(390, 844);
      addTearDown(tester.view.reset);

      final state = AppState(repository: SampleBaseRepository());
      addTearDown(state.dispose);
      await state.load();

      await tester.pumpWidget(
        StateScope(
          state: state,
          child: MaterialApp(
            theme: buildFortiqTheme(),
            home: const HomeScreen(),
          ),
        ),
      );
      await tester.pumpAndSettle();

      final gear = find.byKey(const Key('home-settings'));
      expect(gear, findsOneWidget);
      expect(tester.getSemantics(gear).label, 'Open settings');
      expect(tester.getSize(gear).width, greaterThanOrEqualTo(44));
      expect(tester.getSize(gear).height, greaterThanOrEqualTo(44));

      await tester.tap(gear);
      await tester.pumpAndSettle();

      expect(find.byType(SettingsScreen), findsOneWidget);
      expect(find.byKey(const Key('home-profile')), findsNothing);
      expect(find.semantics.byLabel('Open profile'), findsNothing);
      semantics.dispose();
    });

    testWidgets('the screen is organised into the four intended sections',
        (tester) async {
      await _pumpSettings(tester);

      expect(find.text('Appearance'), findsOneWidget);

      await _scrollTo(tester, find.text('Catalogue & sync'));
      expect(find.text('Catalogue & sync'), findsOneWidget);

      await _scrollTo(tester, find.text('App behaviour'));
      expect(find.text('App behaviour'), findsOneWidget);

      await _scrollTo(tester, find.text('About Fortiq'));
      expect(find.text('About Fortiq'), findsOneWidget);
    });

    testWidgets('the theme control switches between Dark, Light and System',
        (tester) async {
      final state = await _pumpSettings(tester);

      final themeCard = find.ancestor(
        of: find.text('Theme'),
        matching: find.byType(SettingsCard),
      );
      expect(themeCard, findsWidgets);

      await tester.tap(_segment('Light', within: themeCard));
      await tester.pumpAndSettle();
      expect(state.settings.themeMode, FortiqThemeMode.light);

      await tester.tap(_segment('System', within: themeCard));
      await tester.pumpAndSettle();
      expect(state.settings.themeMode, FortiqThemeMode.system);

      await tester.tap(_segment('Dark', within: themeCard));
      await tester.pumpAndSettle();
      expect(state.settings.themeMode, FortiqThemeMode.dark);
    });

    testWidgets('the accent swatches select a different accent',
        (tester) async {
      final state = await _pumpSettings(tester);

      await tester.tap(find.byKey(const ValueKey('settings-accent-jade')));
      await tester.pumpAndSettle();

      expect(state.settings.accent, AppAccent.jade);
    });

    testWidgets('the density control switches between comfortable and compact',
        (tester) async {
      final state = await _pumpSettings(tester);

      final densityCard = find.ancestor(
        of: find.text('Density'),
        matching: find.byType(SettingsCard),
      );

      await tester.tap(_segment('Compact', within: densityCard));
      await tester.pumpAndSettle();

      expect(state.settings.density, FortiqDensity.compact);
    });

    testWidgets('the behaviour toggles are backed by real preferences',
        (tester) async {
      final state = await _pumpSettings(tester);

      expect(state.settings.hapticsEnabled, isTrue);
      expect(state.settings.confirmExternalLinks, isTrue);

      final haptics = find.ancestor(
        of: find.text('Haptics'),
        matching: find.byType(SettingsRow),
      );
      await _scrollTo(tester, find.text('Haptics'));
      await tester.tap(find.descendant(
        of: haptics,
        matching: find.byType(ToggleSwitch),
      ));
      await tester.pumpAndSettle();

      expect(state.settings.hapticsEnabled, isFalse);
    });

    testWidgets('the catalogue section reports the real catalogue facts',
        (tester) async {
      await _pumpSettings(tester);

      await _scrollTo(tester, find.text('Bases available'));
      expect(find.text('Bases available'), findsOneWidget);
      expect(find.text('Last successful sync'), findsOneWidget);
      expect(find.text('Sync status'), findsOneWidget);
      expect(find.text('Preview cache'), findsOneWidget);
      expect(find.text('Temporary files'), findsOneWidget);

      await _scrollTo(tester, find.text('Refresh catalogue'));
      expect(find.text('Refresh catalogue'), findsOneWidget);
    });

    testWidgets('clearing cached images asks for confirmation first',
        (tester) async {
      await _pumpSettings(tester);

      await _scrollTo(tester, find.byKey(const Key('settings-clear-images')));
      await tester.tap(find.byKey(const Key('settings-clear-images')));
      await tester.pumpAndSettle();

      expect(find.text('Clear cached images?'), findsOneWidget);
      expect(find.text('Cancel'), findsOneWidget);

      await tester.tap(find.text('Cancel'));
      await tester.pumpAndSettle();

      expect(find.text('Clear cached images?'), findsNothing);
    });

    testWidgets('the About screen links to the developer profile',
        (tester) async {
      await _pumpSettings(tester);

      await _scrollTo(tester, find.byKey(const Key('settings-about')));
      await tester.tap(find.byKey(const Key('settings-about')));
      // The About screen reads its attribution record from the packaged
      // asset, so it is pumped in bounded steps rather than settled.
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 400));

      expect(find.byType(AboutScreen), findsOneWidget);
      expect(find.textContaining('mir-majid01'), findsWidgets);
      expect(find.textContaining('github.com/mir-majid01'), findsWidgets);
      expect(find.textContaining('fortiq/issues'), findsWidgets);
      expect(find.text('Report an issue'), findsWidgets);
    });
  });
}

/// Scrolls the settings list until [finder] is on screen.
Future<void> _scrollTo(WidgetTester tester, Finder finder) async {
  await tester.dragUntilVisible(
    finder,
    find.byType(ListView),
    const Offset(0, -260),
  );
  await tester.pumpAndSettle();
}

/// Finds the segment carrying [label] inside [within].
Finder _segment(String label, {required Finder within}) {
  return find.descendant(
    of: within,
    matching: find.text(label),
  );
}

/// Pumps the settings screen with a loaded sample catalogue.
Future<AppState> _pumpSettings(WidgetTester tester) async {
  tester.view.devicePixelRatio = 1;
  tester.view.physicalSize = const Size(390, 844);
  addTearDown(tester.view.reset);

  final state = AppState(repository: SampleBaseRepository());
  addTearDown(state.dispose);
  await state.load();

  await tester.pumpWidget(
    StateScope(
      state: state,
      child: MaterialApp(
        theme: buildFortiqTheme(),
        home: const SettingsScreen(),
      ),
    ),
  );
  await tester.pumpAndSettle();
  return state;
}

/// Pumps the real application root and waits for the main shell.
Future<AppState> _pumpApp(WidgetTester tester) async {
  tester.view.devicePixelRatio = 1;
  tester.view.physicalSize = const Size(390, 844);
  addTearDown(tester.view.reset);

  SharedPreferences.setMockInitialValues(<String, Object>{
    LocalStore.onboardingCompletedKey: true,
  });

  final state = AppState(repository: SampleBaseRepository());
  addTearDown(state.dispose);

  await tester.pumpWidget(FortiqApp(state: state));
  await tester.pump(SplashScreen.duration);
  await tester.pumpAndSettle();

  expect(find.byType(MainShell), findsOneWidget);
  return state;
}
