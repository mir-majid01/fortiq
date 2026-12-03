import 'package:flutter/foundation.dart';

import '../../data/models/base_layout.dart';
import '../../data/models/filters.dart';
import '../theme/app_palette.dart';

/// How Fortiq chooses between its dark and light designs.
enum FortiqThemeMode {
  dark('Dark'),
  light('Light'),
  system('System');

  const FortiqThemeMode(this.label);

  /// Human-readable name shown in Settings.
  final String label;
}

/// Vertical rhythm used by catalogue cards and list rows.
enum FortiqDensity {
  comfortable('Comfortable'),
  compact('Compact');

  const FortiqDensity(this.label);

  /// Human-readable name shown in Settings.
  final String label;
}

/// How much image data Fortiq may spend on catalogue previews.
enum ImageLoadingMode {
  automatic('Automatic'),
  reduced('Reduced'),
  full('Full quality');

  const ImageLoadingMode(this.label);

  /// Human-readable name shown in Settings.
  final String label;
}

/// Every user preference Fortiq persists.
///
/// The model is immutable: a change produces a new value, which the app
/// state writes to disk and publishes to the widget tree. Unknown or
/// malformed stored values fall back to the defaults rather than failing.
@immutable
class AppSettings {
  const AppSettings({
    this.themeMode = FortiqThemeMode.dark,
    this.accent = AppAccent.gold,
    this.density = FortiqDensity.comfortable,
    this.reducedMotion = false,
    this.hapticsEnabled = true,
    this.confirmExternalLinks = true,
    this.imageLoading = ImageLoadingMode.automatic,
    this.defaultExploreSort = BaseSort.topRated,
    this.defaultVillage = Village.home,
  });

  /// Dark, Light or follow the device.
  final FortiqThemeMode themeMode;

  /// Accent family used across the interface.
  final AppAccent accent;

  /// Compact or comfortable spacing.
  final FortiqDensity density;

  /// Disables route and page animations.
  final bool reducedMotion;

  /// Enables tactile feedback on supported devices.
  final bool hapticsEnabled;

  /// Asks before leaving Fortiq through an external link.
  final bool confirmExternalLinks;

  /// Preview image quality / data usage.
  final ImageLoadingMode imageLoading;

  /// Sorting applied to Explore when the app starts.
  final BaseSort defaultExploreSort;

  /// Village selected when the app starts.
  final Village defaultVillage;

  /// The factory defaults, used by "Restore defaults".
  static const AppSettings defaults = AppSettings();

  AppSettings copyWith({
    FortiqThemeMode? themeMode,
    AppAccent? accent,
    FortiqDensity? density,
    bool? reducedMotion,
    bool? hapticsEnabled,
    bool? confirmExternalLinks,
    ImageLoadingMode? imageLoading,
    BaseSort? defaultExploreSort,
    Village? defaultVillage,
  }) {
    return AppSettings(
      themeMode: themeMode ?? this.themeMode,
      accent: accent ?? this.accent,
      density: density ?? this.density,
      reducedMotion: reducedMotion ?? this.reducedMotion,
      hapticsEnabled: hapticsEnabled ?? this.hapticsEnabled,
      confirmExternalLinks: confirmExternalLinks ?? this.confirmExternalLinks,
      imageLoading: imageLoading ?? this.imageLoading,
      defaultExploreSort: defaultExploreSort ?? this.defaultExploreSort,
      defaultVillage: defaultVillage ?? this.defaultVillage,
    );
  }

  /// Serialises the settings for storage.
  Map<String, Object?> toMap() => <String, Object?>{
        'themeMode': themeMode.name,
        'accent': accent.name,
        'density': density.name,
        'reducedMotion': reducedMotion,
        'hapticsEnabled': hapticsEnabled,
        'confirmExternalLinks': confirmExternalLinks,
        'imageLoading': imageLoading.name,
        'defaultExploreSort': defaultExploreSort.name,
        'defaultVillage': defaultVillage.name,
      };

  /// Rebuilds settings from stored values, ignoring anything unreadable.
  static AppSettings fromMap(Map<String, Object?> map) {
    return AppSettings(
      themeMode: _enum(
        map['themeMode'],
        FortiqThemeMode.values,
        FortiqThemeMode.dark,
      ),
      accent: _enum(map['accent'], AppAccent.values, AppAccent.gold),
      density: _enum(
        map['density'],
        FortiqDensity.values,
        FortiqDensity.comfortable,
      ),
      reducedMotion: _bool(map['reducedMotion'], false),
      hapticsEnabled: _bool(map['hapticsEnabled'], true),
      confirmExternalLinks: _bool(map['confirmExternalLinks'], true),
      imageLoading: _enum(
        map['imageLoading'],
        ImageLoadingMode.values,
        ImageLoadingMode.automatic,
      ),
      defaultExploreSort: _enum(
        map['defaultExploreSort'],
        BaseSort.values,
        BaseSort.topRated,
      ),
      defaultVillage: _enum(map['defaultVillage'], Village.values, Village.home),
    );
  }

  static T _enum<T extends Enum>(Object? raw, List<T> values, T fallback) {
    if (raw is! String) return fallback;
    for (final value in values) {
      if (value.name == raw) return value;
    }
    return fallback;
  }

  static bool _bool(Object? raw, bool fallback) => raw is bool ? raw : fallback;

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is AppSettings &&
          other.themeMode == themeMode &&
          other.accent == accent &&
          other.density == density &&
          other.reducedMotion == reducedMotion &&
          other.hapticsEnabled == hapticsEnabled &&
          other.confirmExternalLinks == confirmExternalLinks &&
          other.imageLoading == imageLoading &&
          other.defaultExploreSort == defaultExploreSort &&
          other.defaultVillage == defaultVillage;

  @override
  int get hashCode => Object.hash(
        themeMode,
        accent,
        density,
        reducedMotion,
        hapticsEnabled,
        confirmExternalLinks,
        imageLoading,
        defaultExploreSort,
        defaultVillage,
      );
}
