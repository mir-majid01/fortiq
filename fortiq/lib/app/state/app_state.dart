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
import '../../data/repositories/base_repository.dart';
import '../../data/repositories/composite_base_repository.dart';
import '../../data/repositories/queries.dart';
import '../../features/updates/controllers/update_controller.dart';
import '../../features/updates/services/update_service.dart';
import '../settings/app_settings.dart';
import '../tabs.dart';
import '../theme/app_palette.dart';

/// Session state for the whole app: loaded data, navigation tab, persisted
/// favourites, and the Explore search/filter/sort pipeline. Lightweight
/// `ChangeNotifier` — no external state-management dependency needed.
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

  /// Fortiq's curated Base Intelligence dataset.
  ///
  /// It is deliberately separate from the upstream catalogue: a catalogue
  /// sync never overwrites a reviewed intelligence entry.
  final IntelligenceRepository _intelligenceRepository;

  /// Loads the packaged Clan Castle dataset.
  final ClanCastleDatasetLoader _clanCastleLoader;

  /// The packaged Clan Castle dataset, once it has loaded.
  ///
  /// It stays null when the asset cannot be read, so the detail screen shows
  /// an honest unavailable state rather than invented numbers.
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

  /// The user's appearance and behaviour preferences.
  AppSettings get settings => _settings;

  /// Publishes settings changes to the app root, which owns the theme.
  ///
  /// A dedicated listenable keeps a theme switch from rebuilding the whole
  /// shell on every unrelated state change (search, tabs, favourites).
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

  /// When the catalogue was last read successfully.
  DateTime? get lastCatalogueSync => _lastCatalogueSync;

  /// The evidence-backed intelligence for [base].
  ///
  /// Source metadata always contributes; the curated dataset adds anything
  /// Fortiq has reviewed. A catalogue refresh never changes this.
  BaseIntelligence intelligenceFor(BaseLayout base) => buildBaseIntelligence(
        base: base,
        curated: _intelligenceRepository.lookup(base.id),
      );

  /// Number of curated intelligence entries currently loaded.
  int get curatedIntelligenceCount => _intelligenceRepository.curatedCount;

  /// The packaged Clan Castle dataset, when it is available.
  ClanCastleDataset? get clanCastleDataset => _clanCastleDataset;

  /// Number of Clan Castle compositions in the packaged dataset.
  int get clanCastleCompositionCount =>
      _clanCastleDataset?.compositions.length ?? 0;

  /// The upstream sources represented in the loaded catalogue.
  ///
  /// Derived from the records themselves, so it always reflects what is
  /// actually on screen rather than a hard-coded label.
  List<String> get catalogueSources {
    final sources = <String>{};
    for (final base in _bases) {
      final id = base.sourceId?.trim();
      if (id != null && id.isNotEmpty) sources.add(id);
    }
    final ordered = sources.toList()..sort();
    return List.unmodifiable(ordered);
  }

  BaseLayout? baseById(String? id) {
    if (id == null) return null;
    return _baseIndex[id];
  }

  void _invalidateCatalogueCaches() {
    final index = <String, BaseLayout>{};
    for (final base in _bases) {
      index.putIfAbsent(base.id, () => base);
    }
    _baseIndex = Map.unmodifiable(index);
    _homeFeedCache = null;
    _homeTrendingCache = null;
    _homeRecentSelectionCache = null;
    _builderFeedCache = null;
    _builderRecentCache = null;
    _builderTrendingCache = null;
    _builderRecentSelectionCache = null;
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
    // The curated datasets are packaged assets, not part of the catalogue.
    // They load behind the catalogue so a slow or unavailable asset never
    // delays the first screenful of bases, and the detail screen refreshes
    // when the data arrives.
    unawaited(_loadCuratedDatasets());
  }

  /// Loads Fortiq's curated datasets and publishes them when they arrive.
  ///
  /// Each loader is failure-tolerant: an unreadable asset leaves that dataset
  /// unavailable rather than taking the catalogue down with it.
  Future<void> _loadCuratedDatasets() async {
    await _loadIntelligence();
    await _loadClanCastleDataset();
    if (!_disposed) notifyListeners();
  }

  /// Re-reads the catalogue and rebuilds Fortiq's local index.
  ///
  /// The catalogue ships inside the app, so this re-reads the bundled
  /// rights-cleared snapshot rather than downloading bases at runtime. The
  /// screen keeps showing the current data while the refresh runs, and the
  /// timestamp only advances when the read actually succeeded.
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

  /// Loads the curated intelligence dataset once per session.
  ///
  /// A failure here must never stop the catalogue from working: the detail
  /// screen then shows source metadata only.
  Future<void> _loadIntelligence() async {
    try {
      await _intelligenceRepository.load();
    } catch (e) {
      debugPrint('Fortiq: curated intelligence could not be loaded — $e');
    }
  }

  /// Loads the packaged Clan Castle dataset once per session.
  ///
  /// Like the intelligence dataset, a failure here must never stop the
  /// catalogue: the detail screen then reports the Clan Castle information as
  /// unavailable rather than guessing at it.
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

  /// Records the timestamp of the last successful catalogue read.
  ///
  /// The in-memory timestamp is published immediately so the interface can
  /// report the real read time. The disk write is best-effort and never
  /// blocks the catalogue: a slow or unavailable preference store must not
  /// hold the first screenful of bases hostage.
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
    _invalidateCatalogueCaches();
    _invalidateResults();
    notifyListeners();
  }

  // ---- Flow ---------------------------------------------------------------
  bool _onboarded = false;
  bool get onboarded => _onboarded;
  bool get isRestoringPersistedState => _loadingPersistedState;
  bool get isPersistedStateLoaded => _persistedStateLoaded;

  /// Loads onboarding and favourite IDs once. Concurrent callers share the
  /// same restoration so a favourite edit cannot race ahead of saved IDs.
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
      if (_disposed) return;
      _onboarded = complete;
      _favoriteIds
        ..clear()
        ..addAll(favouriteIds);
      _lastCatalogueSync = lastSync;
      // Restoring the stored preferences must not undo a choice the user
      // already made in this session: the lazy restore can be triggered by a
      // favourite edit long after the app is on screen.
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

  /// Called only by the onboarding Finish/Skip callback. The session changes
  /// only after LocalStore has accepted the write. A failed preference read
  /// does not prevent onboarding completion, but favourite edits still retry
  /// restoration rather than overwriting IDs that could not be read.
  Future<void> completeOnboarding() async {
    if (_disposed || _onboarded) return;
    try {
      await loadPersistedState();
    } catch (_) {
      // Onboarding can still be completed; the root already handles read
      // failures and subsequent favourite edits will retry restoration.
    }
    if (_disposed || _onboarded) return;
    await _store.completeOnboarding();
    if (_disposed) return;
    _onboarded = true;
    notifyListeners();
  }

  // ---- Settings -----------------------------------------------------------

  /// True once the user has picked a village, a hall or a sort in this
  /// session. A later restore of the stored preferences must not undo it.
  bool _sessionSelectionTouched = false;

  /// Applies settings to the live state.
  ///
  /// The stored preferences are published immediately. The *default* village
  /// and the *default* Explore sort only reach the live session when they
  /// actually changed — changing an unrelated preference (haptics, image
  /// quality, …) must not reset what the user is currently looking at.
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

  /// Persists [next] and publishes it once the write has been accepted.
  ///
  /// The preference only changes in the interface when it was actually
  /// stored, so the UI never claims a setting the device refused to keep.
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

  /// Restores every preference to its factory default.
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

  /// Drops every memoised Home/Builder feed so a village or hall change is
  /// reflected immediately.
  void _invalidateFeedCaches() {
    _homeFeedCache = null;
    _homeTrendingCache = null;
    _homeRecentSelectionCache = null;
    _builderFeedCache = null;
    _builderRecentCache = null;
    _builderTrendingCache = null;
    _builderRecentSelectionCache = null;
  }

  String get greetingTitle {
    if (isLoading) return 'Loading layouts…';
    if (loadError != null || catalogueUnavailable)
      return 'Catalogue unavailable';
    if (builderHallIsEmpty) {
      return 'No ${_village.hallName} $_hallLevel layouts yet';
    }
    return 'Fresh ${_village.hallPrefix} $_hallLevel layouts today';
  }

  /// True when the Builder Base is selected but the catalogue carries no
  /// official layout for that Builder Hall yet.
  bool get builderHallIsEmpty =>
      _village == Village.builder && _builderFeed.isEmpty;

  /// Opens Explore scoped to the Home selection — the chosen village and hall
  /// level, narrowed to [category] when a category pill was tapped.
  ///
  /// [allHalls] drops the hall filter, which is used by the Builder Hall
  /// empty state to offer every Builder Base layout instead of an empty list.
  void openExploreFromHome({String? category, bool allHalls = false}) {
    filters
      ..reset()
      ..village = _village
      ..hallLevels = allHalls ? {} : {_hallLevel};
    if (category != null) filters.categories = {category};
    _tabIndex = AppTab.explore;
    _invalidateResults();
    notifyListeners();
  }

  // ---- Explore search / filters / sort -------------------------------------
  /// Single source of truth for the search box text.
  final TextEditingController searchController = TextEditingController();

  String get query => searchController.text;

  final ExploreFilters filters = ExploreFilters();
  BaseSort _sort = BaseSort.topRated;
  BaseSort get sort => _sort;

  List<BaseLayout>? _results;
  List<String> _suggestions = const [];
  bool _suggestionsValid = false;

  void _invalidateResults() {
    _results = null;
    _suggestionsValid = false;
  }

  void setQuery(String _) => _searchChanged();

  /// Replaces the search text (suggestion tap, clear button, Home handoff).
  /// The keyboard is dismissed so the results are visible.
  void setSearch(String value) {
    searchController.value = TextEditingValue(
      text: value,
      selection: TextSelection.collapsed(offset: value.length),
    );
    _searchChanged();
    FocusManager.instance.primaryFocus?.unfocus();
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

  /// Commits the filter sheet's draft.
  void applyFilters(ExploreFilters draft) {
    filters.village = draft.village;
    filters.hallLevels = {...draft.hallLevels};
    filters.categories = {...draft.categories};
    filters.styles = {...draft.styles};
    filters.freshness = draft.freshness;
    filters.verifiedOnly = draft.verifiedOnly;
    _invalidateResults();
    notifyListeners();
  }

  /// Re-runs Explore after the quick chips have mutated [filters] directly.
  void notifyFilterChanged() {
    _invalidateResults();
    notifyListeners();
  }

  /// Explore results for the current search, filters and sort.
  /// Computed once per change, not per rebuild.
  List<BaseLayout> get exploreResults {
    final cached = _results;
    if (cached != null) return cached;
    final results = queryBases(
      _bases,
      query: query,
      filters: filters,
      sort: _sort,
    );
    _results = results;
    return results;
  }

  /// Up to four base names and two creators matching the current search.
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

  List<BaseLayout> get _homeFeed {
    final cached = _homeFeedCache;
    if (cached != null) return cached;
    final feed = [
      ..._bases.where(
        (base) => base.village == Village.home && base.hallLevel == _hallLevel,
      ),
    ]..sort((a, b) {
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

  /// The curated design picks cover the Home Village. For the Builder Base,
  /// picks are derived from the dataset: the selected Builder Hall first,
  /// then best rated and most copied.
  ///
  /// The feed is scoped to the selected Builder Hall. Showing another hall's
  /// layouts would be as wrong as showing Home Village bases here, so an
  /// unavailable hall yields an empty feed and an explicit empty state.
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
        return byRating != 0
            ? byRating
            : (b.copies ?? 0).compareTo(a.copies ?? 0);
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
    return _homeTrendingCache ??= List.unmodifiable(_homeFeed.skip(1).take(3));
  }

  List<BaseLayout> get recent {
    if (_village == Village.builder) {
      return _builderRecentSelectionCache ??=
          List.unmodifiable(_builderRecent.take(3));
    }
    if (_useCuratedHomePicks) {
      return [
        for (final id in repository.recentIds)
          if (baseById(id) case final base?) base,
      ];
    }
    return _homeRecentSelectionCache ??= List.unmodifiable(_homeFeed.take(3));
  }

  // ---- Favourites ----------------------------------------------------------
  final Set<String> _favoriteIds = {};

  /// Saved IDs in insertion order, including IDs absent from the catalogue.
  Set<String> get favoriteIds => Set<String>.unmodifiable(_favoriteIds);

  bool isFavorite(String id) => _favoriteIds.contains(id);

  /// Persists a toggle before committing it to session state. Writes are
  /// serialized so concurrent edits cannot overwrite each other's snapshots.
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
}
