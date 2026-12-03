import 'package:flutter/material.dart';

import '../settings/app_settings.dart';

/// Spacing tokens for the active density.
///
/// Fortiq ships two rhythms: the comfortable default used by the approved
/// design, and a compact rhythm that tightens vertical gaps so more of a
/// catalogue card list fits on screen. Only vertical rhythm changes — the
/// horizontal grid, type sizes and hit targets stay exactly as designed.
@immutable
class FortiqSpacing {
  const FortiqSpacing({required this.density});

  /// The density this spacing was resolved for.
  final FortiqDensity density;

  /// Factor applied to vertical rhythm.
  double get scale => density == FortiqDensity.compact ? 0.8 : 1.0;

  /// Scales a vertical gap.
  double gap(double value) => value * scale;

  /// Builds vertical padding from the active rhythm.
  EdgeInsets vertical(double top, double bottom) =>
      EdgeInsets.only(top: gap(top), bottom: gap(bottom));
}

/// Gives every widget access to the active spacing rhythm.
extension FortiqSpacingScope on BuildContext {
  /// Spacing resolved against the active density.
  ///
  /// Falls back to the comfortable rhythm so isolated widget tests (which
  /// mount widgets under a bare [ThemeData]) keep the approved layout.
  FortiqSpacing get spacing {
    final extension = Theme.of(this).extension<FortiqSpacingExtension>();
    return extension?.spacing ??
        const FortiqSpacing(density: FortiqDensity.comfortable);
  }
}

/// Installs [FortiqSpacing] in the widget tree.
class FortiqSpacingExtension extends ThemeExtension<FortiqSpacingExtension> {
  const FortiqSpacingExtension(this.spacing);

  final FortiqSpacing spacing;

  @override
  FortiqSpacingExtension copyWith({FortiqSpacing? spacing}) =>
      FortiqSpacingExtension(spacing ?? this.spacing);

  @override
  FortiqSpacingExtension lerp(
    covariant FortiqSpacingExtension? other,
    double t,
  ) {
    if (other == null || t == 0) return this;
    // Density is a discrete choice; it switches rather than blends.
    return FortiqSpacingExtension(other.spacing);
  }
}
