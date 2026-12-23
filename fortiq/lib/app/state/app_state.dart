import 'dart:async';
import 'dart:io';

import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart' show TextEditingValue, TextSelection;
import 'package:flutter/widgets.dart' show FocusManager, TextEditingController;

import '../../core/storage/local_store.dart';
import '../../data/clan_castle/clan_castle_dataset.dart';
import '../../data/intelligence/base_intelligence_builder.dart';
import '../../data/intelligence/intelligence_repository.dart';
import '../../data/models/base_intelligence.dart';
import '../../data/models/base_layout.dart';
import '../../data/models/clan_castle_defence.dart';
import '../../data/models/filters.dart';
import '../../data/models/saved_collection.dart';
import '../../data/repositories/base_repository.dart';
import '../../data/repositories/composite_base_repository.dart';
import '../../data/repositories/queries.dart';
import '../../features/updates/controllers/update_controller.dart';
import '../../features/updates/services/update_service.dart';
import '../settings/app_settings.dart';
import '../tabs.dart';
import '../theme/app_palette.dart';

/// Display mode for Explore results.
enum ExploreViewMode { grid, list }

/// Session state for the whole app: loaded data, navigation tab, persisted
/// favourites, custom collections, personal notes, browsing history, compare
/// tray, and the Explore search/filter/sort pipeline.
class AppState extends ChangeNotifier {
  AppState({
    BaseRepository? repository,
    LocalStore? store,
    IntelligenceRepository? intelligenceRepository,
    ClanCastleDatasetLoader? clanCastleLoader,
  })  : repository = repository ?? repositoryProvider(),
        _store = store ?? const LocalStore(),
        _intelligenceRepository =
            intelligenceRepository ?? IntelligenceRepository(),
        _clanCastleLoader = clanCastleLoader ?? const ClanCastleDatasetLoader();

  final BaseRepository repository;
  final LocalStore _store;
  final IntelligenceRepository _intelligenceRepository;
  final ClanCastleDatasetLoader _clanCastleLoader;

  ClanCastleDataset? _clanCastleDataset;
  bool _disposed = false;
  bool _loading = false;
  bool _refreshingCatalogue = false;
  DateTime? _lastCatalogueSync;
  bool _loadingPersistedState = false;
  bool _persistedStateLoaded = false;
  Future<void>? _persistedStateRestoration;
  Future<void> _favouriteWriteQueue = Future<void>.value();
  UpdateController? _updateController;

  // ---- Settings -----------------------------------------------------------
  AppSettings _settings = AppSettings.defaults;
  final ValueNotifier<AppSettings> _settingsNotifier =
      ValueNotifier<AppSettings>(AppSettings.defaults);

  AppSettings get settings => _settings;
  ValueListenable<AppSettings> get settingsListenable => _settingsNotifier;

  UpdateController get updateController =>
      _updateController ??= UpdateController(updateService: UpdateService());

  @override
  void dispose() {
    _disposed = true;
    _updateController?.dispose();
    _settingsNotifier.dispose();
    searchController.dispose();
    super.dispose();
  }

  // ---- Data ---------------------------------------------------------------
  List<BaseLayout> _bases = const [];
  bool _loaded = false;
  String? _loadError;
  Map<String, BaseLayout> _baseIndex = const {};
  Map<Village, Map<int, int>> _hallCounts = const {};
  Map<Village, int> _villageCounts = const {};
  List<BaseLayout>? _homeFeedCache;
  List<BaseLayout>? _homeTrendingCache;
  List<BaseLayout>? _homeRecentSelectionCache;
  List<BaseLayout>? _builderFeedCache;
  List<BaseLayout>? _builderRecentCache;
  List<BaseLayout>? _builderTrendingCache;
  List<BaseLayout>? _builderRecentSelectionCache;

  List<BaseLayout> get bases => _bases;
  bool get isLoaded => _loaded;
  bool get isLoading => _loading;
  bool get isRefreshingCatalogue => _refreshingCatalogue;
  String? get loadError => _loadError;
  bool get catalogueUnavailable => _loaded && repository.isCatalogueUnavailable;
  DateTime? get lastCatalogueSync => _lastCatalogueSync;

  BaseIntelligence intelligenceFor(BaseLayout base) => buildBaseIntelligence(
        base: base,
        curated: _intelligenceRepository.lookup(base.id),
      );

  /// Base IDs with Fortiq-reviewed curated intelligence.
  Set<String> get reviewedIds => _intelligenceRepository.curatedIds;

  bool isReviewed(String baseId) => reviewedIds.contains(baseId);

  int get curatedIntelligenceCount => _intelligenceRepository.curatedCount;
  ClanCastleDataset? get clanCastleDataset => _clanCastleDataset;
  int get clanCastleCompositionCount =>
      _clanCastleDataset?.compositions.length ?? 0;

  List<String> get catalogueSources {
    final sources = <String>{};
    for (final base in _bases) {
      final id = base.sourceId?.trim();
      if (id != null && id.isNotEmpty) sources.add(id);
    }
    final ordered = sources.toList()..sort();
    return List.unmodifiable(ordered);
  }

  int get importedCount => _bases.where((b) => b.isImported).length;

  int villageCount(Village village) => _villageCounts[village] ?? 0;

  int countForHall(Village village, int level) =>
      _hallCounts[village]?[level] ?? 0;

  Map<int, int> hallBreakdown(Village village) =>
      Map.unmodifiable(_hallCounts[village] ?? const <int, int>{});

  int countForCategory(Village village, String category, {int? hall}) {
    var count = 0;
    for (final b in _bases) {
      if (b.village != village) continue;
      if (hall != null && b.hallLevel != hall) continue;
      if (b.categories.contains(category)) count++;
    }
    return count;
  }

  int countForSource(String sourceId) {
    var count = 0;
    for (final b in _bases) {
      if (b.sourceId == sourceId) count++;
    }
    return count;
  }

  int countMatchingFilters(ExploreFilters draft, {String query = ''}) =>
      queryBases(
        _bases,
        query: query,
        filters: draft,
        sort: _sort,
        reviewedIds: reviewedIds,
      ).length;

  BaseLayout? baseById(String? id) {
    if (id == null) return null;
    return _baseIndex[id];
  }

  /// Finds up to [limit] related bases in the same village & hall (falling back
  /// to neighbouring halls) prioritizing shared categories/tags and reviewed
  /// intelligence.
  List<BaseLayout> relatedBases(BaseLayout target, {int limit = 6}) {
    final targetCats = target.categories.toSet();
    final targetTags = target.displayTags.map((t) => t.toLowerCase()).toSet();
    final scored = <(int, BaseLayout)>[];
    for (final b in _bases) {
      if (b.id == target.id) continue;
      if (b.village != target.village) continue;
      var score = 0;
      if (b.hallLevel != null && target.hallLevel != null) {
        final diff = (b.hallLevel! - target.hallLevel!).abs();
        if (diff == 0) {
          score += 40;
        } else if (diff == 1) {
          score += 12;
        } else {
          continue;
        }
      }
      if (b.layoutSlotMarker != null &&
          b.layoutSlotMarker == target.layoutSlotMarker) {
        score += 10;
      }
      for (final c in b.categories) {
        if (targetCats.contains(c)) score += 15;
      }
      for (final t in b.displayTags) {
        if (targetTags.contains(t.toLowerCase())) score += 5;
      }
      if (reviewedIds.contains(b.id)) score += 14;
      if (b.layoutStyle.isNotEmpty && b.layoutStyle == target.layoutStyle) {
        score += 8;
      }
      if (score > 0) scored.add((score, b));
    }
    scored.sort((a, b) {
      final byScore = b.$1.compareTo(a.$1);
      if (byScore != 0) return byScore;
      final at = a.$2.updatedAt ?? a.$2.addedAt;
      final bt = b.$2.updatedAt ?? b.$2.addedAt;
      if (at == null && bt == null) return a.$2.name.compareTo(b.$2.name);
      if (at == null) return 1;
      if (bt == null) return -1;
      return bt.compareTo(at);
    });
    return scored.take(limit).map((e) => e.$2).toList(growable: false);
  }

  void _invalidateCatalogueCaches() {
    final index = <String, BaseLayout>{};
    final hallMap = <Village, Map<int, int>>{
      Village.home: {},
      Village.builder: {},
    };
    final villageMap = <Village, int>{
      Village.home: 0,
      Village.builder: 0,
      Village.unknown: 0,
    };
    for (final base in _bases) {
      index.putIfAbsent(base.id, () => base);
      villageMap[base.village] = (villageMap[base.village] ?? 0) + 1;
      final hall = base.hallLevel;
      if (hall != null && hallMap.containsKey(base.village)) {
        final levels = hallMap[base.village]!;
        levels[hall] = (levels[hall] ?? 0) + 1;
      }
    }
    _baseIndex = Map.unmodifiable(index);
    _hallCounts = hallMap;
    _villageCounts = villageMap;
    _invalidateFeedCaches();
  }

  Future<void> load() async {
    if (_disposed || _loaded || _loading) return;
    _loading = true;
    _loadError = null;
    notifyListeners();
    try {
      final bases = await repository.loadAll();
      if (_disposed) return;
      _bases = bases;
      _loaded = true;
      _invalidateCatalogueCaches();
      _recordCatalogueSync();
    } catch (e) {
      if (_disposed) return;
      _bases = const [];
      _loadError = 'The base catalogue could not be loaded.';
      _invalidateCatalogueCaches();
      debugPrint('Fortiq: catalogue load failed — $e');
    } finally {
      if (!_disposed) {
        _loading = false;
        _invalidateResults();
        notifyListeners();
      }
    }
    unawaited(_loadCuratedDatasets());
  }

  Future<void> _loadCuratedDatasets() async {
    final prevCurated = _intelligenceRepository.curatedCount;
    await _loadIntelligence();
    await _loadClanCastleDataset();
    if (!_disposed) {
      if (_intelligenceRepository.curatedCount != prevCurated) {
        _homeFeedCache = null;
        _homeTrendingCache = null;
        _homeRecentSelectionCache = null;
        _invalidateResults();
      }
      notifyListeners();
    }
  }

  Future<bool> refreshCatalogue() async {
    if (_disposed || _refreshingCatalogue) return false;
    _refreshingCatalogue = true;
    notifyListeners();
    var succeeded = false;
    try {
      await repository.refresh();
      final bases = await repository.loadAll();
      if (_disposed) return false;
      _bases = bases;
      _loaded = true;
      _loadError = null;
      _invalidateCatalogueCaches();
      _invalidateResults();
      _recordCatalogueSync();
      succeeded = true;
    } catch (e) {
      if (_disposed) return false;
      _loadError = 'The base catalogue could not be refreshed.';
      debugPrint('Fortiq: catalogue refresh failed — $e');
    } finally {
      if (!_disposed) {
        _refreshingCatalogue = false;
        notifyListeners();
      }
    }
    return succeeded;
  }

  Future<void> _loadIntelligence() async {
    try {
      await _intelligenceRepository.load();
    } catch (e) {
      debugPrint('Fortiq: curated intelligence could not be loaded — $e');
    }
  }

  Future<void> _loadClanCastleDataset() async {
    try {
      final dataset = await _clanCastleLoader.load();
      if (_disposed) return;
      final problems = dataset.validate();
      if (problems.isNotEmpty) {
        debugPrint(
          'Fortiq: Clan Castle dataset failed validation — '
          '${problems.join('; ')}',
        );
        return;
      }
      _clanCastleDataset = dataset;
    } catch (e) {
      debugPrint('Fortiq: Clan Castle dataset could not be loaded — $e');
    }
  }

  void _recordCatalogueSync() {
    final now = DateTime.now().toUtc();
    _lastCatalogueSync = now;
    unawaited(_persistCatalogueSyncTime(now));
  }

  Future<void> _persistCatalogueSyncTime(DateTime value) async {
    try {
      await _store.saveCatalogueSyncTime(value);
    } catch (_) {
      // The in-memory timestamp is still accurate for this session.
    }
  }

  Future<BaseLayout> importBase({
    required String link,
    required String name,
    String? attribution,
    String? description,
    required File preview,
  }) async {
    final repository = this.repository;
    if (repository is! CompositeBaseRepository) {
      throw UnsupportedError('This repository does not support imports.');
    }
    final base = await repository.importBase(
      link: link,
      name: name,
      attribution: attribution,
      description: description,
      preview: preview,
    );
    if (_disposed) return base;
    _bases = await repository.loadAll();
    _loaded = true;
    _loadError = null;
    _invalidateCatalogueCaches();
    _invalidateResults();
    notifyListeners();
    return base;
  }

  Future<void> deleteImportedBase(String id) async {
    final repository = this.repository;
    if (repository is! CompositeBaseRepository) return;
    await repository.deleteImportedBase(id);
    if (_disposed) return;
    _bases = await repository.loadAll();
    _favoriteIds.remove(id);
    _recentViewedIds.remove(id);
    _compareIds.remove(id);
    _invalidateCatalogueCaches();
    _invalidateResults();
    notifyListeners();
  }

  // ---- Flow ---------------------------------------------------------------
  bool _onboarded = false;
  bool get onboarded => _onboarded;
  bool get isRestoringPersistedState => _loadingPersistedState;
  bool get isPersistedStateLoaded => _persistedStateLoaded;

  Future<void> loadPersistedState() {
    if (_disposed || _persistedStateLoaded) return Future<void>.value();
    final pending = _persistedStateRestoration;
    if (pending != null) return pending;

    late final Future<void> restoration;
    restoration = _restorePersistedState().whenComplete(() {
      if (identical(_persistedStateRestoration, restoration)) {
        _persistedStateRestoration = null;
      }
    });
    _persistedStateRestoration = restoration;
    return restoration;
  }

  Future<void> _restorePersistedState() async {
    _loadingPersistedState = true;
    try {
      final complete = await _store.loadOnboardingComplete();
      final favouriteIds = await _store.loadFavouriteIds();
      final storedSettings = await _store.loadSettings();
      final lastSync = await _store.loadCatalogueSyncTime();
      final storedCollections = await _store.loadCollections();
      final storedNotes = await _store.loadNotes();
      final storedRecentViewed = await _store.loadRecentViewedIds();
      final storedRecentSearches = await _store.loadRecentSearches();
      if (_disposed) return;
      _onboarded = complete;
      _favoriteIds
        ..clear()
        ..addAll(favouriteIds);
      _collections
        ..clear()
        ..addAll(
          storedCollections
              .map(SavedCollection.fromMap)
              .whereType<SavedCollection>(),
        );
      _notes
        ..clear()
        ..addAll(storedNotes);
      _recentViewedIds
        ..clear()
        ..addAll(storedRecentViewed);
      _recentSearches
        ..clear()
        ..addAll(storedRecentSearches);
      _lastCatalogueSync = lastSync;
      _applySettings(
        AppSettings.fromMap(storedSettings),
        applySelectionDefaults: !_sessionSelectionTouched,
      );
      _persistedStateLoaded = true;
      notifyListeners();
    } finally {
      if (!_disposed) _loadingPersistedState = false;
    }
  }

  Future<void> completeOnboarding() async {
    if (_disposed || _onboarded) return;
    try {
      await loadPersistedState();
    } catch (_) {
      // Onboarding can still complete.
    }
    if (_disposed || _onboarded) return;
    await _store.completeOnboarding();
    if (_disposed) return;
    _onboarded = true;
    notifyListeners();
  }

  // ---- Settings -----------------------------------------------------------
  bool _sessionSelectionTouched = false;

  void _applySettings(
    AppSettings next, {
    AppSettings? previous,
    bool applySelectionDefaults = false,
  }) {
    _settings = next;
    _settingsNotifier.value = next;
    if (!applySelectionDefaults) return;

    final villageChanged =
        previous == null || previous.defaultVillage != next.defaultVillage;
    if (villageChanged && _village != next.defaultVillage) {
      _village = next.defaultVillage;
      _hallLevel = _village.maxHall;
      _invalidateFeedCaches();
    }

    final sortChanged = previous == null ||
        previous.defaultExploreSort != next.defaultExploreSort;
    if (sortChanged && _sort != next.defaultExploreSort) {
      _sort = next.defaultExploreSort;
      _invalidateResults();
    }
  }

  Future<void> _commitSettings(AppSettings next) async {
    if (next == _settings) return;
    await _store.saveSettings(next.toMap());
    if (_disposed) return;
    _applySettings(next, previous: _settings, applySelectionDefaults: true);
    notifyListeners();
  }

  Future<void> setThemeMode(FortiqThemeMode mode) =>
      _commitSettings(_settings.copyWith(themeMode: mode));

  Future<void> setAccent(AppAccent accent) =>
      _commitSettings(_settings.copyWith(accent: accent));

  Future<void> setDensity(FortiqDensity density) =>
      _commitSettings(_settings.copyWith(density: density));

  Future<void> setReducedMotion(bool enabled) =>
      _commitSettings(_settings.copyWith(reducedMotion: enabled));

  Future<void> setHapticsEnabled(bool enabled) =>
      _commitSettings(_settings.copyWith(hapticsEnabled: enabled));

  Future<void> setConfirmExternalLinks(bool enabled) =>
      _commitSettings(_settings.copyWith(confirmExternalLinks: enabled));

  Future<void> setImageLoading(ImageLoadingMode mode) =>
      _commitSettings(_settings.copyWith(imageLoading: mode));

  Future<void> setDefaultExploreSort(BaseSort sort) =>
      _commitSettings(_settings.copyWith(defaultExploreSort: sort));

  Future<void> setDefaultVillage(Village village) =>
      _commitSettings(_settings.copyWith(defaultVillage: village));

  Future<void> restoreDefaultSettings() =>
      _commitSettings(AppSettings.defaults);

  int _tabIndex = 0;
  int get tabIndex => _tabIndex;

  set tabIndex(int i) {
    final clamped = i < AppTab.home
        ? AppTab.home
        : i > AppTab.collections
            ? AppTab.collections
            : i;
    if (_tabIndex == clamped) return;
    _tabIndex = clamped;
    notifyListeners();
  }

  // ---- Village & hall selection (Home) ------------------------------------
  Village _village = Village.home;
  Village get village => _village;

  int _hallLevel = 16;
  int get hallLevel => _hallLevel;

  /// All hall levels for the active village (descending), so Home never hides
  /// lower Town Halls like TH4–TH11.
  List<int> get availableHallLevels {
    final maxHall = _village.maxHall;
    final minHall = _village.minHall;
    return [for (var l = maxHall; l >= minHall; l--) l];
  }

  void selectVillage(Village v) {
    if (_village == v) return;
    _sessionSelectionTouched = true;
    _village = v;
    _hallLevel = v.maxHall;
    _invalidateFeedCaches();
    notifyListeners();
  }

  void selectHallLevel(int level) {
    if (_hallLevel == level) return;
    _sessionSelectionTouched = true;
    _hallLevel = level;
    _invalidateFeedCaches();
    notifyListeners();
  }

  void _invalidateFeedCaches() {
    _homeFeedCache = null;
    _homeTrendingCache = null;
    _homeRecentSelectionCache = null;
    _builderFeedCache = null;
    _builderRecentCache = null;
    _builderTrendingCache = null;
    _builderRecentSelectionCache = null;
  }

  /// Friendly time-of-day greeting for Home.
  String get timeGreeting {
    final hour = DateTime.now().hour;
    if (hour < 12) return 'Good morning, Chief';
    if (hour < 18) return 'Good afternoon, Chief';
    return 'Good evening, Chief';
  }

  String get greetingTitle {
    if (isLoading) return 'Loading layouts…';
    if (loadError != null || catalogueUnavailable) {
      return 'Catalogue unavailable';
    }
    if (builderHallIsEmpty) {
      return 'No ${_village.hallName} $_hallLevel layouts yet';
    }
    return 'Fresh ${_village.hallPrefix} $_hallLevel layouts today';
  }

  bool get builderHallIsEmpty =>
      _village == Village.builder && _builderFeed.isEmpty;

  void openExploreFromHome({
    String? category,
    bool allHalls = false,
    bool reviewedOnly = false,
    LayoutSlot slot = LayoutSlot.any,
  }) {
    filters
      ..reset()
      ..village = _village
      ..hallLevels = allHalls ? {} : {_hallLevel}
      ..reviewedOnly = reviewedOnly
      ..slot = slot;
    if (category != null) filters.categories = {category};
    _tabIndex = AppTab.explore;
    _invalidateResults();
    notifyListeners();
  }

  /// Jumps straight to Explore with a search query (e.g. from a detail tag).
  void openExploreWithQuery(String value, {Village? village}) {
    filters
      ..reset()
      ..village = village;
    searchController.value = TextEditingValue(
      text: value,
      selection: TextSelection.collapsed(offset: value.length),
    );
    _recordSearch(value);
    _tabIndex = AppTab.explore;
    _invalidateResults();
    notifyListeners();
  }

  // ---- Explore search / filters / sort / view mode -------------------------
  final TextEditingController searchController = TextEditingController();
  String get query => searchController.text;

  final ExploreFilters filters = ExploreFilters();
  BaseSort _sort = BaseSort.topRated;
  BaseSort get sort => _sort;

  ExploreViewMode _exploreViewMode = ExploreViewMode.grid;
  ExploreViewMode get exploreViewMode => _exploreViewMode;

  void setExploreViewMode(ExploreViewMode mode) {
    if (_exploreViewMode == mode) return;
    _exploreViewMode = mode;
    notifyListeners();
  }

  List<BaseLayout>? _results;
  List<String> _suggestions = const [];
  bool _suggestionsValid = false;

  void _invalidateResults() {
    _results = null;
    _suggestionsValid = false;
  }

  void setQuery(String _) => _searchChanged();

  void setSearch(String value) {
    searchController.value = TextEditingValue(
      text: value,
      selection: TextSelection.collapsed(offset: value.length),
    );
    _recordSearch(value);
    _searchChanged();
    FocusManager.instance.primaryFocus?.unfocus();
  }

  void commitSearch() {
    _recordSearch(searchController.text);
    FocusManager.instance.primaryFocus?.unfocus();
    notifyListeners();
  }

  void clearSearch() {
    if (searchController.text.isEmpty) return;
    searchController.clear();
    _searchChanged();
  }

  void _searchChanged() {
    _invalidateResults();
    notifyListeners();
  }

  void setSort(BaseSort s) {
    if (_sort == s) return;
    _sessionSelectionTouched = true;
    _sort = s;
    _invalidateResults();
    notifyListeners();
  }

  void applyFilters(ExploreFilters draft) {
    filters.village = draft.village;
    filters.hallLevels = {...draft.hallLevels};
    filters.categories = {...draft.categories};
    filters.styles = {...draft.styles};
    filters.sourceIds = {...draft.sourceIds};
    filters.freshness = draft.freshness;
    filters.verifiedOnly = draft.verifiedOnly;
    filters.reviewedOnly = draft.reviewedOnly;
    filters.slot = draft.slot;
    _invalidateResults();
    notifyListeners();
  }

  void removeFilterToken(ActiveFilterToken token) {
    filters.removeToken(token);
    _invalidateResults();
    notifyListeners();
  }

  void notifyFilterChanged() {
    _invalidateResults();
    notifyListeners();
  }

  List<BaseLayout> get exploreResults {
    final cached = _results;
    if (cached != null) return cached;
    final results = queryBases(
      _bases,
      query: query,
      filters: filters,
      sort: _sort,
      reviewedIds: reviewedIds,
    );
    _results = results;
    return results;
  }

  List<String> get searchSuggestions {
    if (_suggestionsValid) return _suggestions;
    final q = query.trim().toLowerCase();
    if (q.isEmpty) {
      _suggestions = const [];
    } else {
      final names = <String>[];
      final creators = <String>[];
      for (final b in exploreResults) {
        if (names.length < 4 && b.name.toLowerCase().contains(q)) {
          names.add(b.name);
        }
        if (creators.length < 2 &&
            b.creator.name.toLowerCase().contains(q) &&
            !creators.contains(b.creator.name)) {
          creators.add(b.creator.name);
        }
        if (names.length >= 4 && creators.length >= 2) break;
      }
      _suggestions = [...names, ...creators];
    }
    _suggestionsValid = true;
    return _suggestions;
  }

  // ---- Home feed -----------------------------------------------------------
  bool get _useCuratedHomePicks =>
      baseById(repository.featuredId)?.isSample ?? false;

  static final RegExp _noveltyPattern = RegExp(
    r'\b(fwa|farm war alliance|rising dawn|free win|troll|art base|letter|spelling|meme|joke|funny|emoji|heart shape)\b',
    caseSensitive: false,
  );
  static const Set<String> _freshTopSources = {
    'cocbases',
    'clashofclanslayouts',
    'clashofclans-layouts',
    'basemelon',
  };

  bool _isNoveltyBase(BaseLayout b) {
    if (b.categories.length == 1 && b.categories.first == 'Fun') return true;
    final text = '${b.name} ${b.description ?? ''} ${b.sourceTags.join(' ')}';
    return _noveltyPattern.hasMatch(text);
  }

  int _homeQualityScore(BaseLayout b) {
    var score = 0;
    final novelty = _isNoveltyBase(b);
    if (novelty) score -= 200;
    if (_freshTopSources.contains(b.sourceId) && !novelty) score += 80;
    if (reviewedIds.contains(b.id) && !novelty) score += 60;
    if (b.layoutStyle.isNotEmpty) score += 12;
    score += b.categories.length * 6;
    score += b.displayTags.length.clamp(0, 4) * 3;
    if (b.sourceAttribution?.trim().isNotEmpty == true) score += 5;
    return score;
  }

  List<BaseLayout> get _homeFeed {
    final cached = _homeFeedCache;
    if (cached != null) return cached;
    final feed = [
      ..._bases.where(
        (base) => base.village == Village.home && base.hallLevel == _hallLevel,
      ),
    ]..sort((a, b) {
        final byQuality = _homeQualityScore(b).compareTo(_homeQualityScore(a));
        if (byQuality != 0) return byQuality;
        final at = a.updatedAt ?? a.addedAt;
        final bt = b.updatedAt ?? b.addedAt;
        if (at == null && bt == null) return a.id.compareTo(b.id);
        if (at == null) return 1;
        if (bt == null) return -1;
        final byDate = bt.compareTo(at);
        return byDate != 0 ? byDate : a.id.compareTo(b.id);
      });
    return _homeFeedCache = List.unmodifiable(feed);
  }

  List<BaseLayout> get _homeRecent {
    final feed = [
      ..._bases.where(
        (base) => base.village == Village.home && base.hallLevel == _hallLevel,
      ),
    ]..sort((a, b) {
        final na = _isNoveltyBase(a) ? 1 : 0;
        final nb = _isNoveltyBase(b) ? 1 : 0;
        if (na != nb) return na.compareTo(nb);
        final sa = _freshTopSources.contains(a.sourceId) ? 0 : 1;
        final sb = _freshTopSources.contains(b.sourceId) ? 0 : 1;
        if (sa != sb) return sa.compareTo(sb);
        final at = a.updatedAt ?? a.addedAt;
        final bt = b.updatedAt ?? b.addedAt;
        if (at == null && bt == null) return a.id.compareTo(b.id);
        if (at == null) return 1;
        if (bt == null) return -1;
        final byDate = bt.compareTo(at);
        return byDate != 0 ? byDate : a.id.compareTo(b.id);
      });
    return feed;
  }

  List<BaseLayout> get _builderFeed {
    final cached = _builderFeedCache;
    if (cached != null) return cached;
    final scoped = _bases
        .where((b) => b.village == Village.builder && b.hallLevel == _hallLevel)
        .toList();
    final feed = [
      ...scoped,
    ]..sort((a, b) {
        final byRating = (b.rating ?? -1).compareTo(a.rating ?? -1);
        if (byRating != 0) return byRating;
        final byCopies = (b.copies ?? 0).compareTo(a.copies ?? 0);
        if (byCopies != 0) return byCopies;
        final byQuality = _homeQualityScore(b).compareTo(_homeQualityScore(a));
        if (byQuality != 0) return byQuality;
        return a.name.compareTo(b.name);
      });
    return _builderFeedCache = List.unmodifiable(feed);
  }

  List<BaseLayout> get _builderRecent {
    final cached = _builderRecentCache;
    if (cached != null) return cached;
    final scoped = _bases
        .where((b) => b.village == Village.builder && b.hallLevel == _hallLevel)
        .toList();
    final recent = [
      ...scoped,
    ]..sort((a, b) =>
        (b.updatedAt ?? DateTime(0)).compareTo(a.updatedAt ?? DateTime(0)));
    return _builderRecentCache = List.unmodifiable(recent);
  }

  BaseLayout? get featured {
    if (_village == Village.builder) {
      final feed = _builderFeed;
      return feed.isEmpty ? null : feed.first;
    }
    if (_useCuratedHomePicks) return baseById(repository.featuredId);
    final feed = _homeFeed;
    return feed.isEmpty ? null : feed.first;
  }

  List<BaseLayout> get trending {
    if (_village == Village.builder) {
      return _builderTrendingCache ??= List.unmodifiable(
        _builderFeed.skip(1).take(3),
      );
    }
    if (_useCuratedHomePicks) {
      return [
        for (final id in repository.trendingIds)
          if (baseById(id) case final base?) base,
      ];
    }
    return _homeTrendingCache ??= List.unmodifiable(_homeFeed.skip(1).take(5));
  }

  List<BaseLayout> get recent {
    if (_village == Village.builder) {
      return _builderRecentSelectionCache ??=
          List.unmodifiable(_builderRecent.take(4));
    }
    if (_useCuratedHomePicks) {
      return [
        for (final id in repository.recentIds)
          if (baseById(id) case final base?) base,
      ];
    }
    return _homeRecentSelectionCache ??=
        List.unmodifiable(_homeRecent.take(4));
  }

  // ---- Favourites ----------------------------------------------------------
  final Set<String> _favoriteIds = {};

  Set<String> get favoriteIds => Set<String>.unmodifiable(_favoriteIds);
  bool isFavorite(String id) => _favoriteIds.contains(id);

  Future<void> toggleFavorite(String id) {
    final operation = _favouriteWriteQueue.then((_) => _persistFavorite(id));
    _favouriteWriteQueue = operation.then<void>(
      (_) {},
      onError: (Object _, StackTrace __) {},
    );
    return operation;
  }

  Future<void> _persistFavorite(String id) async {
    if (_disposed) return;
    await loadPersistedState();
    if (_disposed) return;

    final next = {..._favoriteIds};
    if (!next.remove(id)) next.add(id);
    await _store.saveFavouriteIds(next.toList(growable: false));
    if (_disposed) return;

    _favoriteIds
      ..clear()
      ..addAll(next);
    notifyListeners();
  }

  List<BaseLayout> get favoriteBases =>
      _bases.where((b) => _favoriteIds.contains(b.id)).toList();

  // ---- Custom Collections / Folders ---------------------------------------
  final List<SavedCollection> _collections = [];
  List<SavedCollection> get collections => List.unmodifiable(_collections);

  Future<SavedCollection> createCollection({
    required String name,
    String iconKey = 'folder',
    List<String> initialBaseIds = const [],
  }) async {
    final trimmed = name.trim();
    if (trimmed.isEmpty) {
      throw const FormatException('Enter a folder name.');
    }
    final collection = SavedCollection(
      id: 'col_${DateTime.now().microsecondsSinceEpoch}',
      name: trimmed,
      iconKey: iconKey,
      baseIds: List<String>.unmodifiable(initialBaseIds),
      createdAt: DateTime.now().toUtc(),
    );
    final next = [..._collections, collection];
    await _store.saveCollections(next.map((c) => c.toMap()).toList());
    if (_disposed) return collection;
    _collections
      ..clear()
      ..addAll(next);
    notifyListeners();
    return collection;
  }

  Future<void> renameCollection(
    String collectionId, {
    required String name,
    String? iconKey,
  }) async {
    final trimmed = name.trim();
    if (trimmed.isEmpty) return;
    final next = _collections
        .map((c) => c.id == collectionId
            ? c.copyWith(name: trimmed, iconKey: iconKey ?? c.iconKey)
            : c)
        .toList();
    await _store.saveCollections(next.map((c) => c.toMap()).toList());
    if (_disposed) return;
    _collections
      ..clear()
      ..addAll(next);
    notifyListeners();
  }

  Future<void> deleteCollection(String collectionId) async {
    final next = _collections.where((c) => c.id != collectionId).toList();
    await _store.saveCollections(next.map((c) => c.toMap()).toList());
    if (_disposed) return;
    _collections
      ..clear()
      ..addAll(next);
    notifyListeners();
  }

  Future<void> toggleBaseInCollection(
    String collectionId,
    String baseId,
  ) async {
    final next = _collections.map((c) {
      if (c.id != collectionId) return c;
      final ids = [...c.baseIds];
      if (!ids.remove(baseId)) ids.add(baseId);
      return c.copyWith(baseIds: List<String>.unmodifiable(ids));
    }).toList();
    await _store.saveCollections(next.map((c) => c.toMap()).toList());
    if (_disposed) return;
    _collections
      ..clear()
      ..addAll(next);
    notifyListeners();
  }

  List<SavedCollection> collectionsContaining(String baseId) =>
      _collections.where((c) => c.baseIds.contains(baseId)).toList();

  // ---- Personal Base Notes ------------------------------------------------
  final Map<String, String> _notes = {};

  String? noteFor(String baseId) => _notes[baseId];
  int get noteCount => _notes.length;

  Future<void> saveNote(String baseId, String text) async {
    final trimmed = text.trim();
    final next = {..._notes};
    if (trimmed.isEmpty) {
      next.remove(baseId);
    } else {
      next[baseId] = trimmed;
    }
    await _store.saveNotes(next);
    if (_disposed) return;
    _notes
      ..clear()
      ..addAll(next);
    notifyListeners();
  }

  // ---- Recently Viewed History --------------------------------------------
  static const int maxRecentViewed = 30;
  final List<String> _recentViewedIds = [];

  List<String> get recentViewedIds => List.unmodifiable(_recentViewedIds);

  List<BaseLayout> get recentViewedBases => [
        for (final id in _recentViewedIds)
          if (baseById(id) case final base?) base,
      ];

  void recordViewed(String baseId) {
    final next = [
      baseId,
      ..._recentViewedIds.where((id) => id != baseId),
    ].take(maxRecentViewed).toList();
    if (listEquals(next, _recentViewedIds)) return;
    _recentViewedIds
      ..clear()
      ..addAll(next);
    unawaited(_store.saveRecentViewedIds(next));
    // Defer notification to avoid setState during route build.
    scheduleMicrotask(() {
      if (!_disposed) notifyListeners();
    });
  }

  Future<void> clearRecentlyViewed() async {
    _recentViewedIds.clear();
    await _store.saveRecentViewedIds(const []);
    if (!_disposed) notifyListeners();
  }

  // ---- Recent Searches ----------------------------------------------------
  static const int maxRecentSearches = 8;
  final List<String> _recentSearches = [];

  List<String> get recentSearches => List.unmodifiable(_recentSearches);

  void _recordSearch(String raw) {
    final trimmed = raw.trim();
    if (trimmed.length < 2) return;
    final next = [
      trimmed,
      ..._recentSearches.where((s) => s.toLowerCase() != trimmed.toLowerCase()),
    ].take(maxRecentSearches).toList();
    _recentSearches
      ..clear()
      ..addAll(next);
    unawaited(_store.saveRecentSearches(next));
  }

  Future<void> clearRecentSearches() async {
    _recentSearches.clear();
    await _store.saveRecentSearches(const []);
    if (!_disposed) notifyListeners();
  }

  // ---- Compare Tray (session, max 2 bases) --------------------------------
  final List<String> _compareIds = [];

  List<String> get compareIds => List.unmodifiable(_compareIds);
  bool isInCompare(String id) => _compareIds.contains(id);

  List<BaseLayout> get compareBases => [
        for (final id in _compareIds)
          if (baseById(id) case final base?) base,
      ];

  /// Pins or unpins a base in the 2-slot comparison tray.
  /// Returns true if added, false if removed.
  bool toggleCompare(String id) {
    if (_compareIds.remove(id)) {
      notifyListeners();
      return false;
    }
    if (_compareIds.length >= 2) {
      _compareIds.removeAt(0);
    }
    _compareIds.add(id);
    notifyListeners();
    return true;
  }

  void clearCompare() {
    if (_compareIds.isEmpty) return;
    _compareIds.clear();
    notifyListeners();
  }
}
