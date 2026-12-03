import 'package:flutter/material.dart';

import 'app_palette.dart';

/// Fortiq typography.
///
/// Manrope carries headings, branding and prominent numbers.
/// Inter carries body text, labels and supporting information.
/// Sizes, weights and letter-spacing mirror the approved HTML reference;
/// colours come from the active [FortiqPalette] so text follows the theme.
///
/// Every style is resolved once per theme, so widgets can hold on to them
/// without re-allocating on each build.
class FortiqTypography {
  FortiqTypography(this.palette)
      : splashTagline = _style(
          fontFamily: body,
          fontSize: 11,
          height: 1.0,
          fontWeight: FontWeight.w500,
          letterSpacing: 2.64, // .24em @ 11px
          color: palette.textSecondary,
        ),
        greetingLabel = _style(
          fontFamily: body,
          fontSize: 13,
          height: 1.0,
          fontWeight: FontWeight.w400,
          color: palette.textSecondary,
        ),
        greetingTitle = _style(
          fontFamily: display,
          fontSize: 22,
          height: 1.0,
          fontWeight: FontWeight.w800,
          color: palette.textPrimary,
        ),
        sectionTitle = _style(
          fontFamily: display,
          fontSize: 17,
          height: 1.0,
          fontWeight: FontWeight.w700,
          color: palette.textPrimary,
        ),
        sectionAction = _style(
          fontFamily: body,
          fontSize: 13,
          height: 1.0,
          fontWeight: FontWeight.w600,
          color: palette.accentBase,
        ),
        chipSelected = _style(
          fontFamily: body,
          fontSize: 13,
          height: 1.0,
          fontWeight: FontWeight.w700,
          fontFeatures: const [FontFeature.tabularFigures()],
          color: palette.textPrimary,
        ),
        chipUnselected = _style(
          fontFamily: body,
          fontSize: 13,
          height: 1.0,
          fontWeight: FontWeight.w600,
          fontFeatures: const [FontFeature.tabularFigures()],
          color: palette.textSecondary,
        ),
        categoryChip = _style(
          fontFamily: body,
          fontSize: 13,
          height: 1.0,
          fontWeight: FontWeight.w600,
          color: palette.textPrimary,
        ),
        hallBadge = _style(
          fontFamily: body,
          fontSize: 12,
          height: 1.0,
          fontWeight: FontWeight.w700,
          fontFeatures: const [FontFeature.tabularFigures()],
          color: palette.accentBase,
        ),
        exploreBadge = _style(
          fontFamily: body,
          fontSize: 11,
          height: 1.0,
          fontWeight: FontWeight.w700,
          fontFeatures: const [FontFeature.tabularFigures()],
          color: palette.accentBase,
        ),
        featuredTitle = _style(
          fontFamily: display,
          fontSize: 22,
          height: 1.1,
          fontWeight: FontWeight.w800,
          color: palette.textPrimary,
        ),
        featuredSubtle = _style(
          fontFamily: body,
          fontSize: 12,
          height: 1.0,
          fontWeight: FontWeight.w400,
          color: palette.textCardSubtle,
        ),
        freshnessLabel = _style(
          fontFamily: body,
          fontSize: 11,
          height: 1.0,
          fontWeight: FontWeight.w600,
          color: palette.success,
        ),
        cardTitle = _style(
          fontFamily: body,
          fontSize: 15,
          height: 1.0,
          fontWeight: FontWeight.w600,
          color: palette.textPrimary,
        ),
        cardSubtitle = _style(
          fontFamily: body,
          fontSize: 12,
          height: 1.0,
          fontWeight: FontWeight.w400,
          color: palette.textSecondary,
        ),
        cardTime = _style(
          fontFamily: body,
          fontSize: 11,
          height: 1.0,
          fontWeight: FontWeight.w600,
          color: palette.success,
        ),
        copiesLabel = _style(
          fontFamily: body,
          fontSize: 11,
          height: 1.0,
          fontWeight: FontWeight.w600,
          fontFeatures: const [FontFeature.tabularFigures()],
          color: palette.textOnImage,
        ),
        screenTitle = _style(
          fontFamily: display,
          fontSize: 24,
          height: 1.0,
          fontWeight: FontWeight.w800,
          color: palette.textPrimary,
        ),
        searchField = _style(
          fontFamily: body,
          fontSize: 14,
          height: 1.0,
          fontWeight: FontWeight.w400,
          color: palette.textPrimary,
        ),
        searchHint = _style(
          fontFamily: body,
          fontSize: 14,
          height: 1.0,
          fontWeight: FontWeight.w400,
          color: palette.textSecondary,
        ),
        resultCount = _style(
          fontFamily: body,
          fontSize: 13,
          height: 1.0,
          fontWeight: FontWeight.w400,
          fontFeatures: const [FontFeature.tabularFigures()],
          color: palette.textSecondary,
        ),
        resultName = _style(
          fontFamily: body,
          fontSize: 14,
          height: 1.0,
          fontWeight: FontWeight.w600,
          color: palette.textPrimary,
        ),
        ratingLabel = _style(
          fontFamily: body,
          fontSize: 12,
          height: 1.0,
          fontWeight: FontWeight.w600,
          fontFeatures: const [FontFeature.tabularFigures()],
          color: palette.textPrimary,
        ),
        countBadge = _style(
          fontFamily: body,
          fontSize: 10,
          height: 1.0,
          fontWeight: FontWeight.w700,
          fontFeatures: const [FontFeature.tabularFigures()],
          color: palette.accentBase,
        ),
        filtersTitle = _style(
          fontFamily: display,
          fontSize: 20,
          height: 1.0,
          fontWeight: FontWeight.w800,
          color: palette.textPrimary,
        ),
        filterGroup = _style(
          fontFamily: body,
          fontSize: 12,
          height: 1.0,
          fontWeight: FontWeight.w600,
          letterSpacing: 1.2, // .1em @ 12px
          color: palette.textSecondary,
        ),
        switchLabel = _style(
          fontFamily: body,
          fontSize: 14,
          height: 1.0,
          fontWeight: FontWeight.w600,
          color: palette.textPrimary,
        ),
        detailTitle = _style(
          fontFamily: display,
          fontSize: 26,
          height: 1.1,
          fontWeight: FontWeight.w800,
          color: palette.textPrimary,
        ),
        detailChipActive = _style(
          fontFamily: body,
          fontSize: 11,
          height: 1.0,
          fontWeight: FontWeight.w700,
          fontFeatures: const [FontFeature.tabularFigures()],
          color: palette.accentBase,
        ),
        detailChip = _style(
          fontFamily: body,
          fontSize: 11,
          height: 1.0,
          fontWeight: FontWeight.w600,
          fontFeatures: const [FontFeature.tabularFigures()],
          color: palette.textCardSubtle,
        ),
        creatorName = _style(
          fontFamily: body,
          fontSize: 13,
          height: 1.0,
          fontWeight: FontWeight.w400,
          color: palette.textCardSubtle,
        ),
        statStrong = _style(
          fontFamily: body,
          fontSize: 13,
          height: 1.0,
          fontWeight: FontWeight.w600,
          fontFeatures: const [FontFeature.tabularFigures()],
          color: palette.textPrimary,
        ),
        statLabel = _style(
          fontFamily: body,
          fontSize: 13,
          height: 1.0,
          fontWeight: FontWeight.w400,
          fontFeatures: const [FontFeature.tabularFigures()],
          color: palette.textSecondary,
        ),
        verifiedLine = _style(
          fontFamily: body,
          fontSize: 12,
          height: 1.0,
          fontWeight: FontWeight.w400,
          color: palette.textSecondary,
        ),
        onboardingKicker = _style(
          fontFamily: body,
          fontSize: 12,
          height: 1.0,
          fontWeight: FontWeight.w600,
          letterSpacing: 1.44, // .12em @ 12px
          color: palette.accentBase,
        ),
        onboardingTitle = _style(
          fontFamily: display,
          fontSize: 30,
          height: 1.12,
          fontWeight: FontWeight.w800,
          color: palette.textPrimary,
        ),
        onboardingBody = _style(
          fontFamily: body,
          fontSize: 15,
          height: 1.55,
          fontWeight: FontWeight.w400,
          color: palette.textSecondary,
        ),
        navLabel = _style(
          fontFamily: body,
          fontSize: 11,
          height: 1.0,
          fontWeight: FontWeight.w600,
          color: palette.textPrimary,
        ),
        buttonLarge = _style(
          fontFamily: body,
          fontSize: 16,
          height: 1.0,
          fontWeight: FontWeight.w700,
          color: palette.onAccent,
        ),
        buttonMedium = _style(
          fontFamily: body,
          fontSize: 14,
          height: 1.0,
          fontWeight: FontWeight.w700,
          color: palette.onAccent,
        ),
        buttonReset = _style(
          fontFamily: body,
          fontSize: 15,
          height: 1.0,
          fontWeight: FontWeight.w600,
          color: palette.textPrimary,
        ),
        skipLabel = _style(
          fontFamily: body,
          fontSize: 14,
          height: 1.0,
          fontWeight: FontWeight.w600,
          color: palette.textSecondary,
        );

  static const String display = 'Manrope';
  static const String body = 'Inter';

  /// The palette these styles were resolved against.
  final FortiqPalette palette;

  // ---- Branding -----------------------------------------------------------
  /// FORTIQ wordmark. Reference sizes: 32 (Splash), 15 (Home), 14 (Onboarding).
  TextStyle brand(double size, {double letterSpacingEm = 0.2}) => TextStyle(
        fontFamily: display,
        fontSize: size,
        height: 1.0,
        fontWeight: FontWeight.w800,
        letterSpacing: size * letterSpacingEm,
        color: palette.textPrimary,
      );

  // ---- Home ---------------------------------------------------------------
  final TextStyle splashTagline;
  final TextStyle greetingLabel;
  final TextStyle greetingTitle;
  final TextStyle sectionTitle;
  final TextStyle sectionAction;

  // ---- Chips & badges ------------------------------------------------------
  final TextStyle chipSelected;
  final TextStyle chipUnselected;
  final TextStyle categoryChip;
  final TextStyle hallBadge;
  final TextStyle exploreBadge;

  // ---- Cards ---------------------------------------------------------------
  final TextStyle featuredTitle;
  final TextStyle featuredSubtle;
  final TextStyle freshnessLabel;
  final TextStyle cardTitle;
  final TextStyle cardSubtitle;
  final TextStyle cardTime;
  final TextStyle copiesLabel;

  // ---- Explore -------------------------------------------------------------
  final TextStyle screenTitle;
  final TextStyle searchField;
  final TextStyle searchHint;
  final TextStyle resultCount;
  final TextStyle resultName;
  final TextStyle ratingLabel;
  final TextStyle countBadge;

  // ---- Filters sheet -------------------------------------------------------
  final TextStyle filtersTitle;
  final TextStyle filterGroup;
  final TextStyle switchLabel;

  // ---- Base detail ---------------------------------------------------------
  final TextStyle detailTitle;
  final TextStyle detailChipActive;
  final TextStyle detailChip;
  final TextStyle creatorName;
  final TextStyle statStrong;
  final TextStyle statLabel;
  final TextStyle verifiedLine;

  // ---- Onboarding ----------------------------------------------------------
  final TextStyle onboardingKicker;
  final TextStyle onboardingTitle;
  final TextStyle onboardingBody;

  // ---- Bottom nav ----------------------------------------------------------
  final TextStyle navLabel;

  // ---- Buttons -------------------------------------------------------------
  final TextStyle buttonLarge;
  final TextStyle buttonMedium;
  final TextStyle buttonReset;
  final TextStyle skipLabel;

  // ---- Avatar --------------------------------------------------------------
  TextStyle avatarInitial(double size) => TextStyle(
        fontFamily: display,
        fontSize: size,
        height: 1.0,
        fontWeight: FontWeight.w700,
        color: palette.textPrimary,
      );

  static TextStyle _style({
    required String fontFamily,
    required double fontSize,
    required double height,
    required FontWeight fontWeight,
    required Color color,
    double? letterSpacing,
    List<FontFeature>? fontFeatures,
  }) =>
      TextStyle(
        fontFamily: fontFamily,
        fontSize: fontSize,
        height: height,
        fontWeight: fontWeight,
        letterSpacing: letterSpacing,
        fontFeatures: fontFeatures,
        color: color,
      );
}

/// Gives every widget access to the active typography.
extension FortiqTypographyScope on BuildContext {
  /// Typography resolved against the active palette.
  ///
  /// Falls back to the approved dark palette so isolated widget tests (which
  /// mount widgets under a bare [ThemeData]) still resolve real styles.
  FortiqTypography get typography {
    final extension = Theme.of(this).extension<FortiqTypographyExtension>();
    return extension?.typography ??
        FortiqTypography(FortiqPalette.dark());
  }
}

/// Installs [FortiqTypography] in the widget tree.
class FortiqTypographyExtension extends ThemeExtension<FortiqTypographyExtension> {
  const FortiqTypographyExtension(this.typography);

  final FortiqTypography typography;

  @override
  FortiqTypographyExtension copyWith({FortiqTypography? typography}) =>
      FortiqTypographyExtension(typography ?? this.typography);

  @override
  FortiqTypographyExtension lerp(
    covariant FortiqTypographyExtension? other,
    double t,
  ) {
    if (other == null || t == 0) return this;
    // Typography does not interpolate; the palette underneath it does.
    return FortiqTypographyExtension(other.typography);
  }
}
