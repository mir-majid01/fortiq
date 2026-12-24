import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart' show MatrixUtils;

import '../../app/state/app_state.dart';
import '../../app/theme/app_palette.dart';
import '../../app/theme/app_typography.dart';
import '../../core/icons/fortiq_emblem.dart';
import '../../core/icons/fortiq_icons.dart';
import '../../core/widgets/buttons.dart';
import '../../core/widgets/chips.dart';
import '../../core/widgets/expanded_tap_area.dart';
import '../../core/widgets/fortiq_motion.dart';
import '../../core/widgets/state_scope.dart';
import '../../core/widgets/tab_page.dart';
import '../../data/models/base_layout.dart';
import '../../data/models/filters.dart';
import '../base_detail/base_detail_screen.dart';
import '../filters/filters_sheet.dart';
import '../import/import_base_sheet.dart';
import '../shared/placeholder_tab.dart';
import 'widgets/explore_base_card.dart';
import 'widgets/search_suggestions.dart';

/// Explore — multi-token search, quick chips, removable active-filter pills,
/// live sort/filters toolbar, Grid/List toggle, Import action, and scroll-to-top.
class ExploreScreen extends StatefulWidget {
  const ExploreScreen({super.key});

  @override
  State<ExploreScreen> createState() => _ExploreScreenState();
}

class _ExploreScreenState extends State<ExploreScreen> {
  final _scrollController = ScrollController();
  bool _showScrollTop = false;

  @override
  void initState() {
    super.initState();
    _scrollController.addListener(_onScroll);
  }

  @override
  void dispose() {
    _scrollController
      ..removeListener(_onScroll)
      ..dispose();
    super.dispose();
  }

  void _onScroll() {
    final show = _scrollController.hasClients && _scrollController.offset > 420;
    if (show != _showScrollTop) setState(() => _showScrollTop = show);
  }

  void _scrollToTop() {
    if (!_scrollController.hasClients) return;
    _scrollController.animateTo(
      0,
      duration: FortiqMotion.of(context, FortiqMotion.emphasized),
      curve: FortiqMotion.easeOut,
    );
  }

  void _openFilters(BuildContext context) {
    showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      barrierColor: context.palette.scrim.withValues(alpha: 0.86),
      builder: (_) => const FiltersSheet(),
    );
  }

  void _openImport(BuildContext context) {
    showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      barrierColor: context.palette.scrim.withValues(alpha: 0.86),
      builder: (_) => const ImportBaseSheet(),
    );
  }

  @override
  Widget build(BuildContext context) {
    final state = StateScope.of(context);
    final isGrid = state.exploreViewMode == ExploreViewMode.grid;

    return TabPage(
      child: Stack(
        children: [
          Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const SizedBox(height: 2),
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 20),
                child: Row(
                  children: [
                    Text('Explore', style: context.typography.screenTitle),
                    const Spacer(),
                    Semantics(
                      key: const Key('explore-import'),
                      container: true,
                      excludeSemantics: true,
                      button: true,
                      label: 'Import a base',
                      child: ExpandedTapArea.toTarget(
                        size: 38,
                        child: FortiqPressable(
                          pressedScale: 0.91,
                          onTap: () => _openImport(context),
                          child: Container(
                            width: 38,
                            height: 38,
                            decoration: BoxDecoration(
                              color: context.palette.card,
                              borderRadius: BorderRadius.circular(11),
                              border: Border.all(color: context.palette.border),
                            ),
                            child: Center(
                              child: FortiqIcon(
                                FortiqIcons.plus,
                                size: 17,
                                color: context.palette.gold,
                              ),
                            ),
                          ),
                        ),
                      ),
                    ),
                    const SizedBox(width: 8),
                    Semantics(
                      key: const Key('explore-view-toggle'),
                      container: true,
                      excludeSemantics: true,
                      button: true,
                      label: isGrid
                          ? 'Switch to list view'
                          : 'Switch to grid view',
                      child: ExpandedTapArea.toTarget(
                        size: 38,
                        child: FortiqPressable(
                          pressedScale: 0.91,
                          haptic: true,
                          onTap: () => state.setExploreViewMode(
                            isGrid
                                ? ExploreViewMode.list
                                : ExploreViewMode.grid,
                          ),
                          child: Container(
                            width: 38,
                            height: 38,
                            decoration: BoxDecoration(
                              color: context.palette.card,
                              borderRadius: BorderRadius.circular(11),
                              border: Border.all(color: context.palette.border),
                            ),
                            child: Center(
                              child: AnimatedSwitcher(
                                duration:
                                    FortiqMotion.of(context, FortiqMotion.fast),
                                child: FortiqIcon(
                                  isGrid
                                      ? FortiqIcons.listView
                                      : FortiqIcons.gridView,
                                  key: ValueKey<bool>(isGrid),
                                  size: 17,
                                  color: context.palette.textPrimary,
                                ),
                              ),
                            ),
                          ),
                        ),
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 14),
              _SearchField(controller: state.searchController),
              const SizedBox(height: 8),
              const _QuickChips(),
              const _ActiveFiltersStrip(),
              const SizedBox(height: 6),
              _ResultToolbar(onFilters: () => _openFilters(context)),
              const SizedBox(height: 10),
              Expanded(
                child: _ResultsView(
                  controller: _scrollController,
                  onImport: () => _openImport(context),
                ),
              ),
            ],
          ),
          Positioned(
            right: 20,
            bottom: TabPage.contentBottomPadding(context) + 12,
            child: AnimatedScale(
              scale: _showScrollTop ? 1.0 : 0.0,
              duration: FortiqMotion.of(context, FortiqMotion.fast),
              curve: FortiqMotion.spring,
              child: AnimatedOpacity(
                opacity: _showScrollTop ? 1.0 : 0.0,
                duration: FortiqMotion.of(context, FortiqMotion.fast),
                child: IgnorePointer(
                  ignoring: !_showScrollTop,
                  child: FortiqPressable(
                    pressedScale: 0.9,
                    haptic: true,
                    onTap: _scrollToTop,
                    child: Container(
                      width: 42,
                      height: 42,
                      decoration: BoxDecoration(
                        color: context.palette.gold,
                        shape: BoxShape.circle,
                        boxShadow: const [
                          BoxShadow(
                            color: Color(0x40000000),
                            blurRadius: 12,
                            offset: Offset(0, 4),
                          ),
                        ],
                      ),
                      child: Center(
                        child: FortiqIcon(
                          FortiqIcons.arrowUp,
                          size: 18,
                          color: context.palette.onGold,
                          strokeWidth: 2.2,
                        ),
                      ),
                    ),
                  ),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _SearchField extends StatefulWidget {
  const _SearchField({required this.controller});

  final TextEditingController controller;

  @override
  State<_SearchField> createState() => _SearchFieldState();
}

class _SearchFieldState extends State<_SearchField> {
  final _suggestions = OverlayPortalController();
  final _focusNode = FocusNode();
  bool _focused = false;

  @override
  void initState() {
    super.initState();
    _focusNode.addListener(_onFocusChange);
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) _suggestions.show();
    });
  }

  void _onFocusChange() {
    if (_focusNode.hasFocus != _focused) {
      setState(() => _focused = _focusNode.hasFocus);
    }
  }

  @override
  void dispose() {
    _focusNode
      ..removeListener(_onFocusChange)
      ..dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final state = StateScope.of(context);
    final showSuggestions =
        (state.query.isNotEmpty && state.searchSuggestions.isNotEmpty) ||
            (_focused &&
                state.query.isEmpty &&
                state.recentSearches.isNotEmpty);

    return OverlayPortal.overlayChildLayoutBuilder(
      controller: _suggestions,
      overlayChildBuilder: (context, info) {
        if (!showSuggestions) return const SizedBox.shrink();
        final field = MatrixUtils.transformRect(
          info.childPaintTransform,
          Offset.zero & info.childSize,
        );
        final keyboardTop =
            info.overlaySize.height - MediaQuery.viewInsetsOf(context).bottom;
        final availableHeight = keyboardTop -
            TabPage.contentBottomPadding(context) -
            field.bottom -
            8;
        if (availableHeight < 44) return const SizedBox.shrink();

        return Positioned(
          left: field.left,
          top: field.bottom + 8,
          width: field.width,
          child: SearchSuggestions(
            query: state.query,
            maxHeight: math.min(availableHeight, 292),
          ),
        );
      },
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 20),
        child: AnimatedContainer(
          duration: FortiqMotion.of(context, FortiqMotion.fast),
          height: 46,
          padding: const EdgeInsets.symmetric(horizontal: 14),
          decoration: BoxDecoration(
            color: context.palette.card,
            borderRadius: BorderRadius.circular(12),
            border: Border.all(
              color: _focused ? context.palette.gold : context.palette.border,
            ),
          ),
          child: Row(
            children: [
              FortiqIcon(
                FortiqIcons.search,
                size: 18,
                color: _focused
                    ? context.palette.gold
                    : context.palette.textSecondary,
              ),
              const SizedBox(width: 10),
              Expanded(
                child: TextField(
                  controller: widget.controller,
                  focusNode: _focusNode,
                  style: context.typography.searchField,
                  onChanged: state.setQuery,
                  onSubmitted: (_) => state.commitSearch(),
                  textInputAction: TextInputAction.search,
                  cursorColor: context.palette.gold,
                  decoration: InputDecoration(
                    isCollapsed: true,
                    border: InputBorder.none,
                    hintMaxLines: 1,
                    hintStyle: context.typography.searchHint,
                    hintText: 'Search bases, creators, tags',
                    suffixIcon: state.query.isEmpty
                        ? null
                        : ExpandedTapArea.toTarget(
                            size: 16,
                            child: GestureDetector(
                              key: const Key('search-clear'),
                              behavior: HitTestBehavior.opaque,
                              onTap: state.clearSearch,
                              child: Semantics(
                                label: 'Clear search',
                                button: true,
                                child: FortiqIcon(
                                  FortiqIcons.close,
                                  size: 16,
                                  color: context.palette.textSecondary,
                                ),
                              ),
                            ),
                          ),
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _QuickChips extends StatelessWidget {
  const _QuickChips();

  static const List<String> _labels = [
    'All',
    'Home Village',
    'Builder Base',
    'War',
    'CWL',
    'Farming',
    'Trophy',
    'Hybrid',
    'Progress',
    'Fun',
    'Ranked',
    'Anti 3 Star',
    'Anti 2 Star',
    'Anti Air',
    'Anti Everything',
  ];

  @override
  Widget build(BuildContext context) {
    final state = StateScope.of(context);
    return SizedBox(
      height: 44,
      child: ListView.separated(
        scrollDirection: Axis.horizontal,
        padding: const EdgeInsets.symmetric(horizontal: 20),
        itemCount: _labels.length,
        separatorBuilder: (_, __) => const SizedBox(width: 8),
        itemBuilder: (context, i) {
          final label = _labels[i];
          final selected = _isSelected(state, label);
          return Center(
            child: PillChip(
              label: label,
              selected: selected,
              onTap: () => _select(context, state, label, selected),
            ),
          );
        },
      ),
    );
  }

  static bool _isSelected(AppState state, String label) {
    switch (label) {
      case 'All':
        return state.filters.village == null;
      case 'Home Village':
        return state.filters.village == Village.home;
      case 'Builder Base':
        return state.filters.village == Village.builder;
      default:
        return state.filters.categories.contains(label);
    }
  }

  static void _select(
      BuildContext context, AppState state, String label, bool wasSelected) {
    switch (label) {
      case 'All':
        state.filters.village = null;
      case 'Home Village':
        state.filters.village = Village.home;
      case 'Builder Base':
        state.filters.village = Village.builder;
      default:
        wasSelected
            ? state.filters.categories.remove(label)
            : state.filters.categories.add(label);
    }
    state.notifyFilterChanged();
  }
}

class _ActiveFiltersStrip extends StatelessWidget {
  const _ActiveFiltersStrip();

  @override
  Widget build(BuildContext context) {
    final state = StateScope.of(context);
    final tokens = state.filters.activeTokens;

    return AnimatedSize(
      duration: FortiqMotion.of(context, FortiqMotion.fast),
      curve: FortiqMotion.easeOut,
      alignment: Alignment.topCenter,
      child: tokens.isEmpty
          ? const SizedBox.shrink()
          : Padding(
              padding: const EdgeInsets.only(top: 6),
              child: SizedBox(
                height: 32,
                child: ListView.separated(
                  scrollDirection: Axis.horizontal,
                  padding: const EdgeInsets.symmetric(horizontal: 20),
                  itemCount: tokens.length + (tokens.length > 1 ? 1 : 0),
                  separatorBuilder: (_, __) => const SizedBox(width: 6),
                  itemBuilder: (context, i) {
                    if (tokens.length > 1 && i == tokens.length) {
                      return GestureDetector(
                        onTap: () {
                          state.filters.reset();
                          state.notifyFilterChanged();
                        },
                        child: Container(
                          padding: const EdgeInsets.symmetric(horizontal: 10),
                          alignment: Alignment.center,
                          decoration: BoxDecoration(
                            borderRadius: BorderRadius.circular(999),
                            border: Border.all(
                              color: context.palette.borderStrong,
                            ),
                          ),
                          child: Text(
                            'Clear all',
                            style: context.typography.countBadge.copyWith(
                              fontSize: 11,
                              color: context.palette.textSecondary,
                            ),
                          ),
                        ),
                      );
                    }
                    final token = tokens[i];
                    return GestureDetector(
                      onTap: () => state.removeFilterToken(token),
                      child: Container(
                        padding: const EdgeInsets.symmetric(horizontal: 10),
                        decoration: BoxDecoration(
                          color: context.palette.goldWash10,
                          borderRadius: BorderRadius.circular(999),
                          border: Border.all(
                            color: context.palette.gold.withValues(alpha: 0.35),
                          ),
                        ),
                        child: Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Text(
                              token.label,
                              style: context.typography.countBadge.copyWith(
                                fontSize: 11,
                                color: context.palette.gold,
                              ),
                            ),
                            const SizedBox(width: 5),
                            FortiqIcon(
                              FortiqIcons.close,
                              size: 11,
                              color: context.palette.gold,
                              strokeWidth: 2.2,
                            ),
                          ],
                        ),
                      ),
                    );
                  },
                ),
              ),
            ),
    );
  }
}

class _ResultToolbar extends StatelessWidget {
  const _ResultToolbar({required this.onFilters});

  final VoidCallback onFilters;

  @override
  Widget build(BuildContext context) {
    final state = StateScope.of(context);
    final count = state.exploreResults.length;
    final activeFilters = state.filters.activeGroupCount;

    final countLabel = FortiqAnimatedCounter(
      value: count,
      suffix: count == 1 ? ' base' : ' bases',
      style: context.typography.resultCount,
    );
    final sortControl = Semantics(
      key: const Key('explore-sort'),
      container: true,
      excludeSemantics: true,
      button: true,
      label: 'Sort bases, ${state.sort.label}',
      child: PopupMenuButton<BaseSort>(
        color: context.palette.card,
        position: PopupMenuPosition.under,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(14),
          side: BorderSide(color: context.palette.borderStrong),
        ),
        onSelected: state.setSort,
        itemBuilder: (_) => [
          for (final s in BaseSort.values)
            PopupMenuItem(
              value: s,
              child: Row(
                children: [
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Text(
                          s.label,
                          style: s == state.sort
                              ? context.typography.chipUnselected.copyWith(
                                  color: context.palette.gold,
                                  fontWeight: FontWeight.w700,
                                )
                              : context.typography.chipUnselected.copyWith(
                                  color: context.palette.textPrimary,
                                ),
                        ),
                        const SizedBox(height: 2),
                        Text(
                          s.description,
                          style: context.typography.cardSubtitle
                              .copyWith(fontSize: 11),
                        ),
                      ],
                    ),
                  ),
                  if (s == state.sort) ...[
                    const SizedBox(width: 8),
                    FortiqIcon(
                      FortiqIcons.check,
                      size: 14,
                      color: context.palette.gold,
                      strokeWidth: 2.2,
                    ),
                  ],
                ],
              ),
            ),
        ],
        child: SizedBox(
          height: 44,
          child: Center(
            child: Container(
              height: 34,
              padding: const EdgeInsets.symmetric(horizontal: 12),
              decoration: BoxDecoration(
                color: context.palette.card,
                borderRadius: BorderRadius.circular(10),
                border: Border.all(color: context.palette.borderStrong),
              ),
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Text(state.sort.label,
                      style: context.typography.chipUnselected),
                  const SizedBox(width: 6),
                  FortiqIcon(
                    FortiqIcons.chevronDown,
                    size: 13,
                    strokeWidth: 2,
                    color: context.palette.textPrimary,
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
    final filterControl = Semantics(
      key: const Key('explore-filters'),
      container: true,
      excludeSemantics: true,
      button: true,
      onTap: onFilters,
      label: activeFilters == 0
          ? 'Filters'
          : 'Filters, $activeFilters active filter'
              '${activeFilters == 1 ? '' : 's'}',
      child: FortiqPressable(
        pressedScale: 0.94,
        onTap: onFilters,
        child: SizedBox(
          height: 44,
          child: Center(
            child: AnimatedContainer(
              duration: FortiqMotion.of(context, FortiqMotion.fast),
              height: 34,
              padding: const EdgeInsets.symmetric(horizontal: 12),
              decoration: BoxDecoration(
                color: activeFilters > 0
                    ? context.palette.goldWash10
                    : context.palette.card,
                borderRadius: BorderRadius.circular(10),
                border: Border.all(
                  color: activeFilters > 0
                      ? context.palette.gold.withValues(alpha: 0.5)
                      : context.palette.borderStrong,
                ),
              ),
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  FortiqIcon(
                    FortiqIcons.sliders,
                    size: 15,
                    color: activeFilters > 0
                        ? context.palette.gold
                        : context.palette.textPrimary,
                  ),
                  const SizedBox(width: 7),
                  Text(
                    'Filters',
                    style: context.typography.chipUnselected.copyWith(
                      color: activeFilters > 0
                          ? context.palette.gold
                          : context.palette.textSecondary,
                    ),
                  ),
                  if (activeFilters > 0) ...[
                    const SizedBox(width: 7),
                    Container(
                      constraints: const BoxConstraints(minWidth: 16),
                      height: 16,
                      padding: const EdgeInsets.symmetric(horizontal: 5),
                      alignment: Alignment.center,
                      decoration: BoxDecoration(
                        color: context.palette.gold,
                        borderRadius: BorderRadius.circular(8),
                      ),
                      child: Text(
                        '$activeFilters',
                        style: context.typography.countBadge.copyWith(
                          color: context.palette.onGold,
                        ),
                      ),
                    ),
                  ],
                ],
              ),
            ),
          ),
        ),
      ),
    );

    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 20),
      child: LayoutBuilder(
        builder: (context, constraints) {
          final scaler = MediaQuery.textScalerOf(context);
          final dir = Directionality.of(context);
          double measure(String text, TextStyle style) {
            final p = TextPainter(
              text: TextSpan(text: text, style: style),
              textDirection: dir,
              textScaler: scaler,
              maxLines: 1,
            )..layout();
            final w = p.width;
            p.dispose();
            return w;
          }

          final countText = '$count${count == 1 ? ' base' : ' bases'}';
          final needed =
              measure(countText, context.typography.resultCount) +
                  16 +
                  (measure(state.sort.label, context.typography.chipUnselected) +
                      46) +
                  8 +
                  (measure('Filters', context.typography.chipUnselected) +
                      48 +
                      (activeFilters > 0 ? 28 : 0));
          final compact = needed > constraints.maxWidth;
          if (!compact) {
            return Row(
              children: [
                Flexible(child: countLabel),
                const Spacer(),
                sortControl,
                const SizedBox(width: 8),
                filterControl,
              ],
            );
          }
          return Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Align(alignment: Alignment.centerLeft, child: countLabel),
              const SizedBox(height: 4),
              Wrap(
                alignment: WrapAlignment.end,
                spacing: 8,
                runSpacing: 8,
                children: [sortControl, filterControl],
              ),
            ],
          );
        },
      ),
    );
  }
}

class _ResultsView extends StatelessWidget {
  const _ResultsView({
    required this.controller,
    required this.onImport,
  });

  final ScrollController controller;
  final VoidCallback onImport;

  @override
  Widget build(BuildContext context) {
    final state = StateScope.of(context);
    final results = state.exploreResults;

    if (state.isLoading) {
      return const CatalogueLoading(key: Key('catalogue-loading'));
    }
    if (state.catalogueUnavailable) {
      return _CatalogueUnavailable(
        key: const Key('catalogue-unavailable'),
        onImport: onImport,
      );
    }
    if (results.isEmpty) {
      return _EmptyResults(query: state.query, onImport: onImport);
    }

    final isGrid = state.exploreViewMode == ExploreViewMode.grid;
    final padding = EdgeInsets.fromLTRB(
      20,
      0,
      20,
      TabPage.contentBottomPadding(context),
    );

    return AnimatedSwitcher(
      duration: FortiqMotion.of(context, FortiqMotion.fast),
      child: isGrid
          ? GridView.builder(
              key: const ValueKey<String>('explore-grid'),
              controller: controller,
              padding: padding,
              gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
                crossAxisCount: 2,
                mainAxisSpacing: 14,
                crossAxisSpacing: 12,
                childAspectRatio: 166 / 216,
              ),
              itemCount: results.length,
              itemBuilder: (context, i) {
                final base = results[i];
                final heroTag = 'explore-grid-${base.id}';
                return ExploreBaseCard(
                  base: base,
                  heroTag: heroTag,
                  onTap: () => Navigator.of(context).push(
                    BaseDetailScreen.route(base: base, heroTag: heroTag),
                  ),
                );
              },
            )
          : ListView.builder(
              key: const ValueKey<String>('explore-list'),
              controller: controller,
              padding: padding,
              itemCount: results.length,
              itemBuilder: (context, i) {
                final base = results[i];
                final heroTag = 'explore-list-${base.id}';
                return ExploreListCard(
                  base: base,
                  heroTag: heroTag,
                  onTap: () => Navigator.of(context).push(
                    BaseDetailScreen.route(base: base, heroTag: heroTag),
                  ),
                );
              },
            ),
    );
  }
}

class _CatalogueUnavailable extends StatelessWidget {
  const _CatalogueUnavailable({super.key, required this.onImport});

  final VoidCallback onImport;

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 40),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const FortiqEmblem(width: 46, height: 59),
            const SizedBox(height: 18),
            Text('Catalogue unavailable', style: context.typography.screenTitle),
            const SizedBox(height: 8),
            Text(
              'No rights-cleared bases are available.',
              style: context.typography.cardSubtitle.copyWith(height: 1.5),
              textAlign: TextAlign.center,
            ),
            const SizedBox(height: 18),
            PrimaryButton(
              label: 'Import a base',
              expanded: false,
              height: 44,
              onTap: onImport,
            ),
          ],
        ),
      ),
    );
  }
}

class _EmptyResults extends StatelessWidget {
  const _EmptyResults({required this.query, required this.onImport});

  final String query;
  final VoidCallback onImport;

  @override
  Widget build(BuildContext context) {
    final state = StateScope.of(context);
    return Center(
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 36),
        child: FortiqEntrance(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Container(
                width: 64,
                height: 64,
                decoration: BoxDecoration(
                  color: context.palette.card,
                  borderRadius: BorderRadius.circular(18),
                  border: Border.all(color: context.palette.border),
                ),
                child: Center(
                  child: FortiqIcon(
                    FortiqIcons.search,
                    size: 26,
                    color: context.palette.textSecondary,
                  ),
                ),
              ),
              const SizedBox(height: 16),
              Text(
                query.isEmpty ? 'No bases match these filters' : 'No bases found',
                style: context.typography.sectionTitle,
                textAlign: TextAlign.center,
              ),
              const SizedBox(height: 6),
              Text(
                query.isEmpty
                    ? 'Try loosening a filter or switching Town Halls.'
                    : 'Nothing matched "$query". Try another search or fewer keywords.',
                style: context.typography.cardSubtitle.copyWith(height: 1.45),
                textAlign: TextAlign.center,
              ),
              const SizedBox(height: 18),
              Wrap(
                spacing: 10,
                runSpacing: 10,
                alignment: WrapAlignment.center,
                children: [
                  PrimaryButton(
                    label: query.isEmpty ? 'Reset filters' : 'Clear search',
                    expanded: false,
                    height: 42,
                    onTap: () {
                      if (query.isNotEmpty) {
                        state.clearSearch();
                      } else {
                        state.filters.reset();
                        state.notifyFilterChanged();
                      }
                    },
                  ),
                  GhostButton(
                    label: 'Import a base',
                    height: 42,
                    onTap: onImport,
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }
}
