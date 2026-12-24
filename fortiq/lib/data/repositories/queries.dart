import '../models/base_layout.dart';
import '../models/filters.dart';

/// Search + filter + sort pipeline shared by Explore and its tests.
///
/// Supports multi-token search (e.g. `"th17 anti 3"`), exact-name boosting,
/// reviewed-intelligence filtering, and deterministic tie-breaking when real
/// catalogue entries lack live rating or copy counts.
/// Counts bases matching [query] and [filters] without sorting (used by
/// FiltersSheet live previews so tapping chips stays instantaneous).
int countBases(
  List<BaseLayout> bases, {
  String query = '',
  required ExploreFilters filters,
  Set<String> reviewedIds = const {},
}) {
  return _filterBases(
    bases,
    query: query,
    filters: filters,
    reviewedIds: reviewedIds,
  ).length;
}

Iterable<BaseLayout> _filterBases(
  List<BaseLayout> bases, {
  required String query,
  required ExploreFilters filters,
  required Set<String> reviewedIds,
}) {
  final q = query.trim().toLowerCase();
  final tokens = q.isEmpty
      ? const <String>[]
      : q.split(RegExp(r'\s+')).where((t) => t.isNotEmpty).toList();

  Iterable<BaseLayout> result = bases.where(
    (b) => filters.matches(b, reviewedIds: reviewedIds),
  );
  if (tokens.isNotEmpty) {
    result = result.where((b) {
      final haystack = [
        b.name,
        b.hallBadge,
        if (b.hallLevel != null) 'th${b.hallLevel}',
        if (b.hallLevel != null && b.village == Village.builder)
          'bh${b.hallLevel}',
        if (b.layoutSlotLabel != null) b.layoutSlotLabel!,
        b.sourceDisplayName,
        b.creator.name,
        b.layoutStyle,
        ...b.categories,
        ...b.sourceCategories,
        ...b.sourceTags,
        ...b.displayTags,
        if (b.sourceAttribution != null) b.sourceAttribution!,
        if (b.description != null) b.description!,
      ].join(' ').toLowerCase();
      return tokens.every(haystack.contains);
    });
  }
  return result;
}

List<BaseLayout> queryBases(
  List<BaseLayout> bases, {
  String query = '',
  required ExploreFilters filters,
  BaseSort sort = BaseSort.topRated,
  Set<String> reviewedIds = const {},
  int limit = 0,
}) {
  final q = query.trim().toLowerCase();
  final result = _filterBases(
    bases,
    query: query,
    filters: filters,
    reviewedIds: reviewedIds,
  );

  final List<BaseLayout> exact, rest;
  if (q.isNotEmpty) {
    exact = result.where((b) => b.name.toLowerCase() == q).toList();
    rest = result.where((b) => b.name.toLowerCase() != q).toList();
  } else {
    exact = <BaseLayout>[];
    rest = result.toList();
  }

  final cmp = _comparator(sort, reviewedIds);
  exact.sort(cmp);
  rest.sort(cmp);
  final merged = [...exact, ...rest];
  return limit > 0 ? merged.take(limit).toList() : merged;
}

final RegExp _noveltiesPattern = RegExp(
  r'\b(fwa|farm war alliance|rising dawn|free win|troll|art base|letter|spelling|meme|joke|funny|emoji|heart shape)\b',
  caseSensitive: false,
);

const Set<String> _freshTopSources = {
  'cocbases',
  'clashofclanslayouts',
  'clashofclans-layouts',
  'basemelon',
};

bool _isNoveltyBase(BaseLayout b) {
  if (b.categories.length == 1 && b.categories.first == 'Fun') return true;
  final text = '${b.name} ${b.description ?? ''} ${b.sourceTags.join(' ')}';
  return _noveltiesPattern.hasMatch(text);
}

int _richnessScore(BaseLayout b, Set<String> reviewedIds) {
  var score = 0;
  final isNovelty = _isNoveltyBase(b);
  if (isNovelty) score -= 200;
  if (_freshTopSources.contains(b.sourceId) && !isNovelty) score += 80;
  if (reviewedIds.contains(b.id) && !isNovelty) score += 60;
  if (b.verified) score += 20;
  if (b.layoutStyle.isNotEmpty) score += 8;
  score += b.categories.length * 4;
  if (b.sourceAttribution?.trim().isNotEmpty == true) score += 3;
  score += b.displayTags.length.clamp(0, 5);
  return score;
}

int _compareNewest(BaseLayout a, BaseLayout b) {
  final at = a.updatedAt ?? a.addedAt;
  final bt = b.updatedAt ?? b.addedAt;
  if (at == null && bt == null) return a.name.compareTo(b.name);
  if (at == null) return 1;
  if (bt == null) return -1;
  final byDate = bt.compareTo(at);
  return byDate != 0 ? byDate : a.name.compareTo(b.name);
}

Comparator<BaseLayout> _comparator(BaseSort sort, Set<String> reviewedIds) {
  switch (sort) {
    case BaseSort.topRated:
      return (a, b) {
        final r = (b.rating ?? -1).compareTo(a.rating ?? -1);
        if (r != 0) return r;
        final c = (b.copies ?? 0).compareTo(a.copies ?? 0);
        if (c != 0) return c;
        final rich = _richnessScore(b, reviewedIds)
            .compareTo(_richnessScore(a, reviewedIds));
        if (rich != 0) return rich;
        final dateCmp = _compareNewest(a, b);
        if (dateCmp != 0) return dateCmp;
        final h = (b.hallLevel ?? -1).compareTo(a.hallLevel ?? -1);
        if (h != 0) return h;
        return a.name.compareTo(b.name);
      };
    case BaseSort.mostCopied:
      return (a, b) {
        final c = (b.copies ?? 0).compareTo(a.copies ?? 0);
        if (c != 0) return c;
        final r = (b.rating ?? -1).compareTo(a.rating ?? -1);
        if (r != 0) return r;
        final rich = _richnessScore(b, reviewedIds)
            .compareTo(_richnessScore(a, reviewedIds));
        if (rich != 0) return rich;
        return _compareNewest(a, b);
      };
    case BaseSort.newest:
      return _compareNewest;
    case BaseSort.reviewed:
      return (a, b) {
        final ra = reviewedIds.contains(a.id) ? 1 : 0;
        final rb = reviewedIds.contains(b.id) ? 1 : 0;
        if (ra != rb) return rb.compareTo(ra);
        final rich = _richnessScore(b, reviewedIds)
            .compareTo(_richnessScore(a, reviewedIds));
        if (rich != 0) return rich;
        final h = (b.hallLevel ?? -1).compareTo(a.hallLevel ?? -1);
        if (h != 0) return h;
        return _compareNewest(a, b);
      };
    case BaseSort.hallHigh:
      return (a, b) {
        final h = (b.hallLevel ?? -1).compareTo(a.hallLevel ?? -1);
        if (h != 0) return h;
        final rich = _richnessScore(b, reviewedIds)
            .compareTo(_richnessScore(a, reviewedIds));
        if (rich != 0) return rich;
        return _compareNewest(a, b);
      };
    case BaseSort.nameAsc:
      return (a, b) => a.name.toLowerCase().compareTo(b.name.toLowerCase());
  }
}
