import 'package:flutter/material.dart';

/// Alpha fractions for the accent tints, expressed exactly as the 8-bit
/// values the approved design was authored against.
///
/// Flutter stores colour components as floating point numbers, so `0.1` and
/// `26 / 255` are different values even though both round to the same 8-bit
/// alpha. Compositing uses the float, so using the rounded fraction changes
/// the rendered result by a single unit per channel. Keeping the exact
/// fractions preserves the approved dark rendering pixel for pixel.
const double accentWash10Alpha = 26 / 255;
const double accentWash12Alpha = 31 / 255;
const double accentWash18Alpha = 46 / 255;
const double borderAccentSoftAlpha = 115 / 255;

/// Accent families offered in Settings.
///
/// Every accent is defined for both brightnesses so a switch never leaves a
/// token undefined or below the contrast floor.
enum AppAccent {
  gold('Gold'),
  jade('Jade'),
  azure('Azure');

  const AppAccent(this.label);

  /// Human-readable name shown in Settings.
  final String label;
}

/// Colour tokens for one appearance mode.
///
/// Fortiq renders exclusively through these tokens: no screen hardcodes a
/// colour. The dark palette is the approved design contract; the light
/// palette is a purpose-built counterpart (never an inversion), with its own
/// surfaces, borders and text ramp.
@immutable
class FortiqPalette {
  const FortiqPalette({
    required this.brightness,
    required this.accent,
    required this.background,
    required this.surface,
    required this.card,
    required this.navBackground,
    required this.scrim,
    required this.accentBase,
    required this.accentBright,
    required this.onAccent,
    required this.textPrimary,
    required this.textSecondary,
    required this.textCardSubtle,
    required this.textOnImage,
    required this.success,
    required this.error,
    required this.border,
    required this.borderStrong,
    required this.borderEmphasis,
    required this.borderAction,
    required this.borderNav,
    required this.borderHairline,
    required this.borderAccentSoft,
    required this.accentWash10,
    required this.accentWash12,
    required this.accentWash18,
    required this.segmentSelected,
    required this.segmentSelectedSheet,
    required this.chipInactive,
    required this.badgeBackdrop,
    required this.controlBackdrop,
    required this.previewScrim30,
    required this.previewScrim40,
    required this.previewScrim50,
    required this.previewScrim55,
    required this.previewScrim80,
    required this.previewScrim85,
    required this.previewScrim94,
  });

  final Brightness brightness;
  final AppAccent accent;

  // Surfaces
  final Color background;
  final Color surface;
  final Color card;
  final Color navBackground;
  final Color scrim;

  // Brand accent
  final Color accentBase;
  final Color accentBright;
  final Color onAccent;

  // Text
  final Color textPrimary;
  final Color textSecondary;
  final Color textCardSubtle;
  final Color textOnImage;

  // Semantic
  final Color success;
  final Color error;

  // Borders
  final Color border;
  final Color borderStrong;
  final Color borderEmphasis;
  final Color borderAction;
  final Color borderNav;

  /// The faintest hairline border, used for the quietest container edges.
  ///
  /// It is the one border weight that must stay visible on a white surface,
  /// so the light palette darkens it instead of leaving a white hairline.
  final Color borderHairline;
  final Color borderAccentSoft;

  // Accent washes
  final Color accentWash10;
  final Color accentWash12;
  final Color accentWash18;

  // Controls
  final Color segmentSelected;
  final Color segmentSelectedSheet;
  final Color chipInactive;

  // Overlays that sit on top of preview images. These stay dark in both
  // modes so image legibility never depends on the page theme.
  final Color badgeBackdrop;
  final Color controlBackdrop;
  final Color previewScrim30;
  final Color previewScrim40;
  final Color previewScrim50;
  final Color previewScrim55;
  final Color previewScrim80;
  final Color previewScrim85;
  final Color previewScrim94;

  bool get isDark => brightness == Brightness.dark;

  // ---- Accent aliases -----------------------------------------------------
  // Call sites keep reading "gold" while the underlying token stays accent
  // family neutral, so switching accent needs no screen-level edits.
  Color get gold => accentBase;
  Color get goldBright => accentBright;
  Color get onGold => onAccent;
  Color get goldWash10 => accentWash10;
  Color get goldWash12 => accentWash12;
  Color get goldWash18 => accentWash18;
  Color get borderGoldSoft => borderAccentSoft;

  /// Builds the palette for [brightness] using [accent].
  factory FortiqPalette.resolve({
    required Brightness brightness,
    required AppAccent accent,
  }) {
    if (brightness == Brightness.dark) {
      return FortiqPalette.dark(accent: accent);
    }
    return FortiqPalette.light(accent: accent);
  }

  /// The approved dark palette.
  factory FortiqPalette.dark({AppAccent accent = AppAccent.gold}) {
    final (base, bright, on) = switch (accent) {
      AppAccent.gold =>
        (const Color(0xFFD6A84F), const Color(0xFFE6BF68), const Color(0xFF14100A)),
      AppAccent.jade =>
        (const Color(0xFF6DAE8B), const Color(0xFF8AC6A7), const Color(0xFF08120D)),
      AppAccent.azure =>
        (const Color(0xFF6C9BE0), const Color(0xFF93B8EF), const Color(0xFF07101A)),
    };
    return FortiqPalette(
      brightness: Brightness.dark,
      accent: accent,
      background: const Color(0xFF0B0D10),
      surface: const Color(0xFF11151A),
      card: const Color(0xFF171C23),
      navBackground: const Color(0xF5171C23),
      scrim: const Color(0xFF050607),
      accentBase: base,
      accentBright: bright,
      onAccent: on,
      textPrimary: const Color(0xFFF2F4F7),
      textSecondary: const Color(0xFF929BA8),
      textCardSubtle: const Color(0xFFC9CFD8),
      textOnImage: const Color(0xFFE3E7ED),
      success: const Color(0xFF6DAE8B),
      error: const Color(0xFFE36B6B),
      border: const Color(0x0FFFFFFF),
      borderStrong: const Color(0x14FFFFFF),
      borderEmphasis: const Color(0x1AFFFFFF),
      borderAction: const Color(0x24FFFFFF),
      borderNav: const Color(0x12FFFFFF),
      borderHairline: const Color(0x0DFFFFFF),
      borderAccentSoft: base.withValues(alpha: borderAccentSoftAlpha),
      accentWash10: base.withValues(alpha: accentWash10Alpha),
      accentWash12: base.withValues(alpha: accentWash12Alpha),
      accentWash18: base.withValues(alpha: accentWash18Alpha),
      segmentSelected: const Color(0xFF1E2530),
      segmentSelectedSheet: const Color(0xFF252D3A),
      chipInactive: const Color(0xFF2A323D),
      badgeBackdrop: const Color(0xCC0B0D10),
      controlBackdrop: const Color(0xBF0B0D10),
      previewScrim30: const Color(0x4D0B0D10),
      previewScrim40: const Color(0x660B0D10),
      previewScrim50: const Color(0x800B0D10),
      previewScrim55: const Color(0x8C0B0D10),
      previewScrim80: const Color(0xCC0B0D10),
      previewScrim85: const Color(0xD90B0D10),
      previewScrim94: const Color(0xF00B0D10),
    );
  }

  /// The light palette. Surfaces, text ramp and borders are designed for a
  /// light canvas rather than derived from the dark values.
  factory FortiqPalette.light({AppAccent accent = AppAccent.gold}) {
    final (base, bright, on) = switch (accent) {
      AppAccent.gold =>
        (const Color(0xFF8A6212), const Color(0xFF6F4F0C), const Color(0xFFFFFFFF)),
      AppAccent.jade =>
        (const Color(0xFF1F6B4B), const Color(0xFF18553C), const Color(0xFFFFFFFF)),
      AppAccent.azure =>
        (const Color(0xFF245C9E), const Color(0xFF1D4A82), const Color(0xFFFFFFFF)),
    };
    return FortiqPalette(
      brightness: Brightness.light,
      accent: accent,
      background: const Color(0xFFF3F5F8),
      surface: const Color(0xFFFFFFFF),
      card: const Color(0xFFFFFFFF),
      navBackground: const Color(0xF2FFFFFF),
      scrim: const Color(0xFF1F232A),
      accentBase: base,
      accentBright: bright,
      onAccent: on,
      textPrimary: const Color(0xFF13161B),
      textSecondary: const Color(0xFF59616D),
      textCardSubtle: const Color(0xFF3A414B),
      textOnImage: const Color(0xFFF2F4F7),
      success: const Color(0xFF1F6B4B),
      error: const Color(0xFFB3261E),
      border: const Color(0x14000000),
      borderStrong: const Color(0x1F000000),
      borderEmphasis: const Color(0x26000000),
      borderAction: const Color(0x33000000),
      borderNav: const Color(0x14000000),
      borderHairline: const Color(0x14000000),
      borderAccentSoft: base.withValues(alpha: borderAccentSoftAlpha),
      accentWash10: base.withValues(alpha: accentWash10Alpha),
      accentWash12: base.withValues(alpha: accentWash12Alpha),
      accentWash18: base.withValues(alpha: accentWash18Alpha),
      segmentSelected: const Color(0xFFE3E7ED),
      segmentSelectedSheet: const Color(0xFFEAEDF2),
      chipInactive: const Color(0xFFD2D8E0),
      badgeBackdrop: const Color(0xCC0B0D10),
      controlBackdrop: const Color(0xBF0B0D10),
      previewScrim30: const Color(0x4D0B0D10),
      previewScrim40: const Color(0x660B0D10),
      previewScrim50: const Color(0x800B0D10),
      previewScrim55: const Color(0x8C0B0D10),
      previewScrim80: const Color(0xCC0B0D10),
      previewScrim85: const Color(0xD90B0D10),
      previewScrim94: const Color(0xF00B0D10),
    );
  }

  /// Linearly interpolates every token toward [other] for [t] in 0..1.
  ///
  /// Used by [FortiqPaletteExtension.lerp] so a theme switch animates
  /// instead of snapping.
  FortiqPalette lerp(FortiqPalette other, double t) {
    Color c(Color a, Color b) => Color.lerp(a, b, t)!;
    return FortiqPalette(
      brightness: t < 0.5 ? brightness : other.brightness,
      accent: t < 0.5 ? accent : other.accent,
      background: c(background, other.background),
      surface: c(surface, other.surface),
      card: c(card, other.card),
      navBackground: c(navBackground, other.navBackground),
      scrim: c(scrim, other.scrim),
      accentBase: c(accentBase, other.accentBase),
      accentBright: c(accentBright, other.accentBright),
      onAccent: c(onAccent, other.onAccent),
      textPrimary: c(textPrimary, other.textPrimary),
      textSecondary: c(textSecondary, other.textSecondary),
      textCardSubtle: c(textCardSubtle, other.textCardSubtle),
      textOnImage: c(textOnImage, other.textOnImage),
      success: c(success, other.success),
      error: c(error, other.error),
      border: c(border, other.border),
      borderStrong: c(borderStrong, other.borderStrong),
      borderEmphasis: c(borderEmphasis, other.borderEmphasis),
      borderAction: c(borderAction, other.borderAction),
      borderNav: c(borderNav, other.borderNav),
      borderHairline: c(borderHairline, other.borderHairline),
      borderAccentSoft: c(borderAccentSoft, other.borderAccentSoft),
      accentWash10: c(accentWash10, other.accentWash10),
      accentWash12: c(accentWash12, other.accentWash12),
      accentWash18: c(accentWash18, other.accentWash18),
      segmentSelected: c(segmentSelected, other.segmentSelected),
      segmentSelectedSheet: c(segmentSelectedSheet, other.segmentSelectedSheet),
      chipInactive: c(chipInactive, other.chipInactive),
      badgeBackdrop: c(badgeBackdrop, other.badgeBackdrop),
      controlBackdrop: c(controlBackdrop, other.controlBackdrop),
      previewScrim30: c(previewScrim30, other.previewScrim30),
      previewScrim40: c(previewScrim40, other.previewScrim40),
      previewScrim50: c(previewScrim50, other.previewScrim50),
      previewScrim55: c(previewScrim55, other.previewScrim55),
      previewScrim80: c(previewScrim80, other.previewScrim80),
      previewScrim85: c(previewScrim85, other.previewScrim85),
      previewScrim94: c(previewScrim94, other.previewScrim94),
    );
  }
}

/// Gives every widget access to the active palette.
extension FortiqPaletteScope on BuildContext {
  /// The palette installed by the app root for the current theme.
  ///
  /// Falls back to the approved dark palette so isolated widget tests (which
  /// mount widgets under a bare [ThemeData]) still resolve real tokens.
  FortiqPalette get palette {
    final extension = Theme.of(this).extension<FortiqPaletteExtension>();
    return extension?.palette ?? FortiqPalette.dark();
  }
}

/// Installs a [FortiqPalette] in the widget tree.
///
/// The palette is carried by the [ThemeData] itself so widgets resolve the
/// right tokens after a theme or accent change without any extra plumbing.
class FortiqPaletteExtension extends ThemeExtension<FortiqPaletteExtension> {
  const FortiqPaletteExtension(this.palette);

  final FortiqPalette palette;

  @override
  FortiqPaletteExtension copyWith({FortiqPalette? palette}) =>
      FortiqPaletteExtension(palette ?? this.palette);

  @override
  FortiqPaletteExtension lerp(
    covariant FortiqPaletteExtension? other,
    double t,
  ) {
    if (other == null || t == 0) return this;
    return FortiqPaletteExtension(palette.lerp(other.palette, t));
  }
}
