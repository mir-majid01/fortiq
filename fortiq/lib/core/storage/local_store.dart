import 'dart:convert';

import 'package:shared_preferences/shared_preferences.dart';

/// Versioned, app-local persistence for onboarding, saved base IDs and the
/// user's appearance and behaviour preferences.
class LocalStore {
  const LocalStore();

  static const onboardingCompletedKey = 'fortiq.onboarding.completed.v1';
  static const favouriteIdsKey = 'fortiq.favourites.ids.v1';
  static const settingsKey = 'fortiq.settings.v1';
  static const catalogueSyncKey = 'fortiq.catalogue.last_sync.v1';

  Future<SharedPreferences> get _prefs => SharedPreferences.getInstance();

  /// Missing completion means this is a first launch.
  Future<bool> loadOnboardingComplete() async {
    final prefs = await _prefs;
    final value = prefs.get(onboardingCompletedKey);
    return value is bool && value;
  }

  /// Resolves only after the completion flag has been accepted for persistence.
  Future<void> completeOnboarding() async {
    final prefs = await _prefs;
    final saved = await prefs.setBool(onboardingCompletedKey, true);
    if (!saved) throw StateError('Could not persist onboarding completion.');
  }

  Future<List<String>> loadFavouriteIds() async {
    final prefs = await _prefs;
    final value = prefs.get(favouriteIdsKey);
    if (value is! List) return <String>[];
    if (value.any((id) => id is! String)) return <String>[];
    return List<String>.unmodifiable(value.cast<String>());
  }

  Future<void> saveFavouriteIds(List<String> ids) async {
    final prefs = await _prefs;
    final snapshot = List<String>.unmodifiable(ids);
    final saved = await prefs.setStringList(favouriteIdsKey, snapshot);
    if (!saved) throw StateError('Could not persist favourite IDs.');
  }

  /// Reads the stored settings payload.
  ///
  /// A missing or malformed record yields an empty map so the caller can fall
  /// back to defaults instead of failing the whole restore.
  Future<Map<String, Object?>> loadSettings() async {
    final prefs = await _prefs;
    final raw = prefs.get(settingsKey);
    if (raw is! String || raw.isEmpty) return <String, Object?>{};
    try {
      final decoded = jsonDecode(raw);
      if (decoded is! Map) return <String, Object?>{};
      return decoded.map(
        (key, value) => MapEntry(key.toString(), value),
      );
    } on FormatException {
      return <String, Object?>{};
    }
  }

  /// Writes the settings payload. Throws when the platform refuses the write
  /// so the caller can keep the UI in sync with what was actually stored.
  Future<void> saveSettings(Map<String, Object?> settings) async {
    final prefs = await _prefs;
    final encoded = jsonEncode(settings);
    final saved = await prefs.setString(settingsKey, encoded);
    if (!saved) throw StateError('Could not persist settings.');
  }

  /// The timestamp of the last successful catalogue read, if any.
  Future<DateTime?> loadCatalogueSyncTime() async {
    final prefs = await _prefs;
    final millis = prefs.getInt(catalogueSyncKey);
    if (millis == null) return null;
    return DateTime.fromMillisecondsSinceEpoch(millis, isUtc: true);
  }

  /// Records the timestamp of a successful catalogue read.
  Future<void> saveCatalogueSyncTime(DateTime value) async {
    final prefs = await _prefs;
    final saved = await prefs.setInt(
      catalogueSyncKey,
      value.millisecondsSinceEpoch,
    );
    if (!saved) throw StateError('Could not persist catalogue sync time.');
  }
}
