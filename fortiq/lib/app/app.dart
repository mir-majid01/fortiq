import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../core/widgets/state_scope.dart';
import '../features/onboarding/onboarding_screen.dart';
import '../features/splash/splash_screen.dart';
import 'router.dart';
import 'settings/app_settings.dart';
import 'state/app_state.dart';
import 'theme/app_theme.dart';

/// Root widget: splash → persisted onboarding/main route, cross-faded.
class FortiqApp extends StatefulWidget {
  const FortiqApp({super.key, this.state});

  /// Optional injection keeps one AppState owner in tests and embeddings.
  final AppState? state;

  @override
  State<FortiqApp> createState() => _FortiqAppState();
}

enum _Phase { splash, onboarding, main }

class _FortiqAppState extends State<FortiqApp> {
  late final AppState _state;
  late final bool _ownsState;
  _Phase _phase = _Phase.splash;
  late final Future<void> _restoration;

  @override
  void initState() {
    super.initState();
    _ownsState = widget.state == null;
    _state = widget.state ?? AppState();
    // Both loads run behind the splash; routing waits for restoration.
    // Handle read failures immediately so they cannot escape during the delay.
    _restoration = _state.loadPersistedState().onError(
      (Object error, StackTrace _) {
        if (mounted) {
          debugPrint('Fortiq: persisted state restore failed — $error');
        }
      },
    );
    _state.load();
    unawaited(_state.updateController.initialize());
  }

  @override
  void dispose() {
    if (_ownsState) _state.dispose();
    super.dispose();
  }

  Future<void> _splashDone() async {
    await _restoration;
    if (!mounted) return;
    _to(_state.onboarded ? _Phase.main : _Phase.onboarding);
  }

  Future<void> _onboardingFinished() async {
    try {
      await _state.completeOnboarding();
    } catch (error) {
      if (!mounted) return;
      ScaffoldMessenger.maybeOf(context)?.showSnackBar(
        const SnackBar(
          content: Text('Could not save your progress. Please try again.'),
        ),
      );
      debugPrint('Fortiq: onboarding persistence failed — $error');
      return;
    }
    if (!mounted) return;
    _to(_Phase.main);
  }

  void _to(_Phase phase) => setState(() => _phase = phase);

  /// Maps the stored preference onto Flutter's theme modes.
  ThemeMode _themeMode(FortiqThemeMode mode) => switch (mode) {
        FortiqThemeMode.dark => ThemeMode.dark,
        FortiqThemeMode.light => ThemeMode.light,
        FortiqThemeMode.system => ThemeMode.system,
      };

  @override
  Widget build(BuildContext context) {
    return StateScope(
      state: _state,
      child: ValueListenableBuilder<AppSettings>(
        valueListenable: _state.settingsListenable,
        builder: (context, settings, _) {
          final reducedMotion = settings.reducedMotion;
          return MaterialApp(
            title: 'Fortiq',
            debugShowCheckedModeBanner: false,
            theme: buildFortiqTheme(
              brightness: Brightness.light,
              accent: settings.accent,
              density: settings.density,
            ),
            darkTheme: buildFortiqTheme(
              brightness: Brightness.dark,
              accent: settings.accent,
              density: settings.density,
            ),
            themeMode: _themeMode(settings.themeMode),
            builder: (context, child) {
              final media = MediaQuery.of(context);
              final scoped = reducedMotion
                  ? media.copyWith(disableAnimations: true)
                  : media;
              return MediaQuery(
                data: scoped,
                child: AnnotatedRegion<SystemUiOverlayStyle>(
                  value: fortiqSystemUiFor(Theme.of(context).brightness),
                  child: child ?? const SizedBox.shrink(),
                ),
              );
            },
            home: AnimatedSwitcher(
              duration: reducedMotion
                  ? Duration.zero
                  : const Duration(milliseconds: 380),
              switchInCurve: Curves.easeOutCubic,
              switchOutCurve: Curves.easeInCubic,
              child: KeyedSubtree(
                key: ValueKey<_Phase>(_phase),
                child: switch (_phase) {
                  _Phase.splash => SplashScreen(
                      onDone: () => unawaited(_splashDone()),
                    ),
                  _Phase.onboarding => OnboardingScreen(
                      onFinished: () => unawaited(_onboardingFinished()),
                    ),
                  _Phase.main => MainShell(
                      listenable: _state,
                      tabIndex: () => _state.tabIndex,
                    ),
                },
              ),
            ),
          );
        },
      ),
    );
  }
}
