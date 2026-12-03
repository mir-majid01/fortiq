import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../settings/app_settings.dart';
import 'app_palette.dart';
import 'app_spacing.dart';
import 'app_typography.dart';

/// Builds the Fortiq theme for a brightness + accent combination.
///
/// Screens style themselves through the [FortiqPalette] / [FortiqTypography]
/// tokens; this theme only supplies sane defaults (canvas colour, control
/// tint, no Material font leakage) and installs both token sets so a theme
/// switch repaints the entire app.
ThemeData buildFortiqTheme({
  Brightness brightness = Brightness.dark,
  AppAccent accent = AppAccent.gold,
  FortiqDensity density = FortiqDensity.comfortable,
}) {
  final palette = FortiqPalette.resolve(
    brightness: brightness,
    accent: accent,
  );
  final typography = FortiqTypography(palette);
  final spacing = FortiqSpacing(density: density);

  final scheme = brightness == Brightness.dark
      ? ColorScheme.dark(
          primary: palette.accentBase,
          onPrimary: palette.onAccent,
          surface: palette.background,
          onSurface: palette.textPrimary,
          error: palette.error,
        )
      : ColorScheme.light(
          primary: palette.accentBase,
          onPrimary: palette.onAccent,
          surface: palette.background,
          onSurface: palette.textPrimary,
          error: palette.error,
        );

  return ThemeData(
    useMaterial3: true,
    brightness: brightness,
    colorScheme: scheme,
    scaffoldBackgroundColor: palette.background,
    canvasColor: palette.background,
    splashFactory: InkSparkle.splashFactory,
    extensions: <ThemeExtension<dynamic>>[
      FortiqPaletteExtension(palette),
      FortiqTypographyExtension(typography),
      FortiqSpacingExtension(spacing),
    ],
    textTheme: const TextTheme(
      displayLarge: TextStyle(fontFamily: 'Manrope'),
      displayMedium: TextStyle(fontFamily: 'Manrope'),
      displaySmall: TextStyle(fontFamily: 'Manrope'),
      headlineLarge: TextStyle(fontFamily: 'Manrope'),
      headlineMedium: TextStyle(fontFamily: 'Manrope'),
      headlineSmall: TextStyle(fontFamily: 'Manrope'),
      titleLarge: TextStyle(fontFamily: 'Manrope'),
      titleMedium: TextStyle(fontFamily: 'Manrope'),
      bodyLarge: TextStyle(fontFamily: 'Inter'),
      bodyMedium: TextStyle(fontFamily: 'Inter'),
      bodySmall: TextStyle(fontFamily: 'Inter'),
      labelLarge: TextStyle(fontFamily: 'Inter'),
      labelMedium: TextStyle(fontFamily: 'Inter'),
      labelSmall: TextStyle(fontFamily: 'Inter'),
    ).apply(
      bodyColor: palette.textPrimary,
      displayColor: palette.textPrimary,
    ),
    snackBarTheme: SnackBarThemeData(
      backgroundColor: palette.card,
      behavior: SnackBarBehavior.floating,
      contentTextStyle: TextStyle(
        fontFamily: 'Inter',
        fontSize: 13,
        fontWeight: FontWeight.w500,
        color: palette.textPrimary,
      ),
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
    ),
    popupMenuTheme: PopupMenuThemeData(
      color: palette.card,
      elevation: 12,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(12),
        side: BorderSide(color: palette.borderEmphasis),
      ),
      textStyle: typography.chipSelected,
    ),
    bottomSheetTheme: BottomSheetThemeData(
      backgroundColor: palette.surface,
      modalBarrierColor: palette.scrim,
    ),
    dialogTheme: DialogThemeData(
      backgroundColor: palette.card,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
    ),
    dividerTheme: DividerThemeData(
      color: palette.border,
      space: 1,
      thickness: 1,
    ),
    switchTheme: SwitchThemeData(
      thumbColor: WidgetStateProperty.resolveWith((states) =>
          states.contains(WidgetState.selected)
              ? palette.onAccent
              : palette.textSecondary),
      trackColor: WidgetStateProperty.resolveWith((states) =>
          states.contains(WidgetState.selected)
              ? palette.accentBase
              : palette.chipInactive),
      trackOutlineColor: WidgetStatePropertyAll(palette.border),
    ),
    tooltipTheme: TooltipThemeData(
      decoration: BoxDecoration(
        color: palette.card,
        borderRadius: BorderRadius.circular(8),
        border: Border.all(color: palette.borderEmphasis),
      ),
      textStyle: TextStyle(
        fontFamily: 'Inter',
        fontSize: 12,
        color: palette.textPrimary,
      ),
    ),
  );
}

/// System-bar styling that follows the active brightness.
///
/// The navigation bar mirrors the app canvas so the floating bottom nav
/// reads correctly on both dark and light canvases.
SystemUiOverlayStyle fortiqSystemUiFor(Brightness brightness) {
  final isDark = brightness == Brightness.dark;
  final palette = isDark
      ? FortiqPalette.dark()
      : FortiqPalette.light();
  return SystemUiOverlayStyle(
    statusBarColor: Colors.transparent,
    statusBarIconBrightness: isDark ? Brightness.light : Brightness.dark,
    statusBarBrightness: isDark ? Brightness.dark : Brightness.light,
    systemNavigationBarColor: palette.background,
    systemNavigationBarIconBrightness:
        isDark ? Brightness.light : Brightness.dark,
  );
}
