/// Explore filtering and sorting models.
library;

import 'base_layout.dart';

const List<String> baseCategories = [
  'War',
  'CWL',
  'Trophy',
  'Farming',
  'Hybrid',
  'Progress',
  'Fun',
  'Anti 2 Star',
  'Anti 3 Star',
  'Anti Air',
  'Anti Everything',
  'Legend League',
  'Ranked',
];

/// Freshness options in the filter sheet.
enum Freshness { any, sevenDays, thirtyDays, currentMeta }

extension FreshnessX on Freshness {
  String get label => switch (this) {
        Freshness.any => 'Any',
        Freshness.sevenDays => '7 days',
        Freshness.thirtyDays => '30 days',
        Freshness.currentMeta => 'Current meta',
      };

  /// Maximum age in days a layout may have — lower is fresher.
  int get maxAgeDays => switch (this) {
        Freshness.any => 1 << 30,
        Freshness.sevenDays => 7,
        Freshness.thirtyDays => 30,
        Freshness.currentMeta => 7,
      };
}

/// Official OpenLayout slot filter (applies to Home Village layouts).
enum LayoutSlot { any, homeBase, warBase }

extension LayoutSlotX on LayoutSlot {
  String get label => switch (this) {
        LayoutSlot.any => 'Any slot',
        LayoutSlot.homeBase => 'Home Base',
        LayoutSlot.warBase => 'War Base',
      };
}

/// Result ordering for Explore.
enum BaseSort { topRated, mostCopied, newest, reviewed, hallHigh, nameAsc }

extension BaseSortX on BaseSort {
  String get label => switch (this) {
        BaseSort.topRated => 'Top rated',
        BaseSort.mostCopied => 'Most copied',
        BaseSort.newest => 'Newest',
        BaseSort.reviewed => 'Reviewed first',
        BaseSort.hallHigh => 'Highest hall',
        BaseSort.nameAsc => 'Name A–Z',
      };

  String get description => switch (this) {
        BaseSort.topRated => 'Highest rated first, then richer details.',
        BaseSort.mostCopied => 'Most copied first, then richer details.',
        BaseSort.newest => 'Most recently added layouts first.',
        BaseSort.reviewed => 'Fortiq-reviewed intelligence first.',
        BaseSort.hallHigh => 'Town Hall 19 down to Town Hall 4.',
        BaseSort.nameAsc => 'Alphabetical order by layout name.',
      };
}

/// A removable active-filter chip shown under Explore's search bar.
class ActiveFilterToken {
  const ActiveFilterToken({
    required this.id,
    required this.label,
    required this.kind,
    this.value,
  });

  final String id;
  final String label;
  final String kind;
  final Object? value;
}

/// Full filter state driving Explore results.
class ExploreFilters {
  ExploreFilters({
    Village? village = Village.home,
    Set<int>? hallLevels,
    Set<String>? categories,
    Set<String>? styles,
    Set<String>? sourceIds,
    this.freshness = Freshness.any,
    this.verifiedOnly = false,
    this.reviewedOnly = false,
    this.slot = LayoutSlot.any,
  })  : _village = village,
        hallLevels = hallLevels ?? {},
        categories = categories ?? {},
        styles = styles ?? {},
        sourceIds = sourceIds ?? {};

  /// Village scope, or `null` for both villages (the Explore "All" chip).
  Village? _village;
  Village? get village => _village;
  set village(Village? value) {
    if (_village == value) return;
    _village = value;
    hallLevels = {};
    if (value == Village.builder) slot = LayoutSlot.any;
  }

  Set<int> hallLevels;
  Set<String> categories;
  Set<String> styles;
  Set<String> sourceIds;
  Freshness freshness;
  bool verifiedOnly;
  bool reviewedOnly;
  LayoutSlot slot;

  /// The default view: Home Village, nothing else restricted.
  bool get isDefault =>
      village == Village.home &&
      hallLevels.isEmpty &&
      categories.isEmpty &&
      styles.isEmpty &&
      sourceIds.isEmpty &&
      freshness == Freshness.any &&
      !verifiedOnly &&
      !reviewedOnly &&
      slot == LayoutSlot.any;

  /// Number of filter groups touched — drives the badge on the Filters button.
  int get activeGroupCount =>
      (village != null && village != Village.home ? 1 : 0) +
      (hallLevels.isNotEmpty ? 1 : 0) +
      (categories.isNotEmpty ? 1 : 0) +
      (styles.isNotEmpty ? 1 : 0) +
      (sourceIds.isNotEmpty ? 1 : 0) +
      (freshness != Freshness.any ? 1 : 0) +
      (verifiedOnly ? 1 : 0) +
      (reviewedOnly ? 1 : 0) +
      (slot != LayoutSlot.any ? 1 : 0);

  /// Removable tokens for the active filter strip in Explore.
  List<ActiveFilterToken> get activeTokens {
    final prefix = (village ?? Village.home).hallPrefix;
    final sortedHalls = hallLevels.toList()..sort((a, b) => b.compareTo(a));
    return [
      if (village == Village.builder)
        const ActiveFilterToken(
          id: 'village-builder',
          label: 'Builder Base',
          kind: 'village',
        ),
      for (final h in sortedHalls)
        ActiveFilterToken(
          id: 'hall-$h',
          label: '$prefix $h',
          kind: 'hall',
          value: h,
        ),
      if (slot != LayoutSlot.any)
        ActiveFilterToken(
          id: 'slot-${slot.name}',
          label: slot.label,
          kind: 'slot',
        ),
      for (final c in categories)
        ActiveFilterToken(
          id: 'cat-$c',
          label: c,
          kind: 'category',
          value: c,
        ),
      for (final s in styles)
        ActiveFilterToken(
          id: 'style-$s',
          label: s,
          kind: 'style',
          value: s,
        ),
      for (final src in sourceIds)
        ActiveFilterToken(
          id: 'source-$src',
          label: switch (src) {
            'clash-bases' => 'Clash Bases',
            'basemelon' => 'BaseMelon',
            'cocbases' => 'CocBases',
            'clashofclanslayouts' => 'CoC Layouts (.org)',
            'clashofclans-layouts' => 'CoC Layouts (.com)',
            'user-import' => 'Imported',
            _ => src,
          },
          kind: 'source',
          value: src,
        ),
      if (freshness != Freshness.any)
        ActiveFilterToken(
          id: 'freshness-${freshness.name}',
          label: freshness.label,
          kind: 'freshness',
        ),
      if (reviewedOnly)
        const ActiveFilterToken(
          id: 'reviewed',
          label: 'Reviewed only',
          kind: 'reviewed',
        ),
      if (verifiedOnly)
        const ActiveFilterToken(
          id: 'verified',
          label: 'Verified only',
          kind: 'verified',
        ),
    ];
  }

  /// Drops one active filter token.
  void removeToken(ActiveFilterToken token) {
    switch (token.kind) {
      case 'village':
        village = Village.home;
      case 'hall':
        hallLevels.remove(token.value);
      case 'slot':
        slot = LayoutSlot.any;
      case 'category':
        categories.remove(token.value);
      case 'style':
        styles.remove(token.value);
      case 'source':
        sourceIds.remove(token.value);
      case 'freshness':
        freshness = Freshness.any;
      case 'reviewed':
        reviewedOnly = false;
      case 'verified':
        verifiedOnly = false;
    }
  }

  void reset() {
    village = Village.home;
    hallLevels = {};
    categories = {};
    styles = {};
    sourceIds = {};
    freshness = Freshness.any;
    verifiedOnly = false;
    reviewedOnly = false;
    slot = LayoutSlot.any;
  }

  /// A deep copy (the filter sheet edits a draft without mutating state).
  ExploreFilters copy() => ExploreFilters(
        village: village,
        hallLevels: {...hallLevels},
        categories: {...categories},
        styles: {...styles},
        sourceIds: {...sourceIds},
        freshness: freshness,
        verifiedOnly: verifiedOnly,
        reviewedOnly: reviewedOnly,
        slot: slot,
      );

  bool matches(BaseLayout b, {Set<String> reviewedIds = const {}}) {
    final v = village;
    if (v != null && b.village != v) return false;
    if (hallLevels.isNotEmpty && !hallLevels.contains(b.hallLevel)) {
      return false;
    }
    if (categories.isNotEmpty && !b.categories.any(categories.contains)) {
      return false;
    }
    if (styles.isNotEmpty && !styles.contains(b.layoutStyle)) return false;
    if (sourceIds.isNotEmpty && !sourceIds.contains(b.sourceId)) return false;
    if (slot == LayoutSlot.homeBase && !b.isHomeSlot) return false;
    if (slot == LayoutSlot.warBase && !b.isWarSlot) return false;
    if (verifiedOnly && !b.creator.verified) return false;
    if (reviewedOnly && !reviewedIds.contains(b.id)) return false;
    if (freshness != Freshness.any) {
      final updated = b.updatedAt ?? b.addedAt;
      if (updated == null) return false;
      final age = DateTime.now().difference(updated).inDays;
      if (age > freshness.maxAgeDays) return false;
    }
    return true;
  }
}
