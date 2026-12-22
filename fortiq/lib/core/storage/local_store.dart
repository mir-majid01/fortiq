import 'dart:convert';

import 'package:shared_preferences/shared_preferences.dart';

/// Versioned, app-local persistence for onboarding, saved base IDs, custom
/// collections, personal notes, browsing history, recent searches, and user
/// preferences.
class LocalStore {
  const LocalStore();

  static const onboardingCompletedKey = 'fortiq.onboarding.completed.v1';
  static const favouriteIdsKey = 'fortiq.favourites.ids.v1';
  static const settingsKey = 'fortiq.settings.v1';
  static const catalogueSyncKey = 'fortiq.catalogue.last_sync.v1';
  static const collectionsKey = 'fortiq.collections.v1';
  static const notesKey = 'fortiq.notes.v1';
  static const recentViewedKey = 'fortiq.recent_viewed.v1';
  static const recentSearchesKey = 'fortiq.recent_searches.v1';

  Future<SharedPreferences> get _prefs => SharedPreferences.getInstance();

  Future<bool> loadOnboardingComplete() async {
    final prefs = await _prefs;
    final value = prefs.get(onboardingCompletedKey);
    return value is bool && value;
  }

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

  Future<void> saveSettings(Map<String, Object?> settings) async {
    final prefs = await _prefs;
    final encoded = jsonEncode(settings);
    final saved = await prefs.setString(settingsKey, encoded);
    if (!saved) throw StateError('Could not persist settings.');
  }

  Future<DateTime?> loadCatalogueSyncTime() async {
    final prefs = await _prefs;
    final millis = prefs.getInt(catalogueSyncKey);
    if (millis == null) return null;
    return DateTime.fromMillisecondsSinceEpoch(millis, isUtc: true);
  }

  Future<void> saveCatalogueSyncTime(DateTime value) async {
    final prefs = await _prefs;
    final saved = await prefs.setInt(
      catalogueSyncKey,
      value.millisecondsSinceEpoch,
    );
    if (!saved) throw StateError('Could not persist catalogue sync time.');
  }

  Future<List<Map<String, Object?>>> loadCollections() async {
    final prefs = await _prefs;
    final raw = prefs.get(collectionsKey);
    if (raw is! String || raw.isEmpty) return const [];
    try {
      final decoded = jsonDecode(raw);
      if (decoded is! List) return const [];
      return decoded
          .whereType<Map>()
          .map((m) => m.map((k, v) => MapEntry(k.toString(), v)))
          .toList(growable: false);
    } on FormatException {
      return const [];
    }
  }

  Future<void> saveCollections(List<Map<String, Object?>> collections) async {
    final prefs = await _prefs;
    final saved = await prefs.setString(collectionsKey, jsonEncode(collections));
    if (!saved) throw StateError('Could not persist collections.');
  }

  Future<Map<String, String>> loadNotes() async {
    final prefs = await _prefs;
    final raw = prefs.get(notesKey);
    if (raw is! String || raw.isEmpty) return const {};
    try {
      final decoded = jsonDecode(raw);
      if (decoded is! Map) return const {};
      final result = <String, String>{};
      decoded.forEach((key, value) {
        if (value is String && value.trim().isNotEmpty) {
          result[key.toString()] = value.trim();
        }
      });
      return result;
    } on FormatException {
      return const {};
    }
  }

  Future<void> saveNotes(Map<String, String> notes) async {
    final prefs = await _prefs;
    final saved = await prefs.setString(notesKey, jsonEncode(notes));
    if (!saved) throw StateError('Could not persist base notes.');
  }

  Future<List<String>> loadRecentViewedIds() async {
    final prefs = await _prefs;
    final value = prefs.get(recentViewedKey);
    if (value is! List) return const [];
    return List<String>.unmodifiable(value.whereType<String>());
  }

  Future<void> saveRecentViewedIds(List<String> ids) async {
    final prefs = await _prefs;
    await prefs.setStringList(recentViewedKey, ids);
  }

  Future<List<String>> loadRecentSearches() async {
    final prefs = await _prefs;
    final value = prefs.get(recentSearchesKey);
    if (value is! List) return const [];
    return List<String>.unmodifiable(value.whereType<String>());
  }

  Future<void> saveRecentSearches(List<String> queries) async {
    final prefs = await _prefs;
    await prefs.setStringList(recentSearchesKey, queries);
  }
}
