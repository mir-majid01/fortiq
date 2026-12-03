import 'package:flutter/services.dart';

import '../../app/state/app_state.dart';

/// Tactile feedback for the interactions that benefit from it.
///
/// Feedback is opt-out: the user's "Haptics" preference in Settings decides
/// whether a tap is felt. Devices without a vibrator simply ignore the
/// request, so the calls are always safe to make.
abstract final class Haptics {
  /// A light tap for a primary action (open, apply, confirm).
  static void impact(AppState? state) {
    if (state == null || !state.settings.hapticsEnabled) return;
    HapticFeedback.lightImpact();
  }

  /// A tick for a selection change (segmented controls, switches).
  static void selection(AppState? state) {
    if (state == null || !state.settings.hapticsEnabled) return;
    HapticFeedback.selectionClick();
  }
}
