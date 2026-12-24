import 'dart:ui' show SemanticsRole;

import 'package:flutter/material.dart';

import '../../app/theme/app_palette.dart';
import '../../app/theme/app_typography.dart';
import '../../core/assets/clash_assets.dart';
import '../../core/icons/fortiq_emblem.dart';
import '../../core/icons/fortiq_icons.dart';
import '../../core/widgets/badges.dart';
import '../../core/widgets/chips.dart';
import '../../core/widgets/fortiq_motion.dart';
import '../../core/widgets/game_actions.dart';
import '../../core/widgets/section_header.dart';
import '../../core/widgets/state_scope.dart';
import '../../core/widgets/tab_page.dart';
import '../../data/models/base_layout.dart';
import '../../features/base_preview/layout_preview.dart';
import '../base_detail/base_detail_screen.dart';
import '../clan_castle/clan_castle_guide_screen.dart';
import '../settings/settings_screen.dart';
import '../shared/placeholder_tab.dart';
import '../updates/update_screen.dart';
import 'widgets/featured_base_card.dart';
import 'widgets/trending_card.dart';

/// Home — header, time-aware greeting, catalogue summary, animated village
/// switch, complete TH/BH strip, featured base, categories with live counts,
/// spotlight carousel, Clan Castle quick guide card, and recently added rows.
class HomeScreen extends StatelessWidget {
  const HomeScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final state = StateScope.of(context);
    if (state.isLoading) {
      return const TabPage(
        child: CatalogueLoading(key: Key('catalogue-loading')),
      );
    }
    if (state.catalogueUnavailable) {
      return const PlaceholderTab(
        key: Key('catalogue-unavailable'),
        title: 'Catalogue unavailable',
        message: 'No rights-cleared bases are available.',
      );
    }
    return TabPage(
      child: RefreshIndicator(
        color: context.palette.gold,
        backgroundColor: context.palette.card,
        onRefresh: () async {
          await state.refreshCatalogue();
        },
        child: ListView(
          physics: const AlwaysScrollableScrollPhysics(),
          padding:
              EdgeInsets.only(bottom: TabPage.contentBottomPadding(context)),
          children: [
            const SizedBox(height: 2),
            const _HomeHeader(),
            const SizedBox(height: 20),
            const FortiqEntrance(
              delay: Duration(milliseconds: 30),
              child: _Greeting(),
            ),
            const SizedBox(height: 18),
            const FortiqEntrance(
              delay: Duration(milliseconds: 70),
              child: _VillageAndHallSelectors(),
            ),
            const SizedBox(height: 18),
            if (state.builderHallIsEmpty)
              const _BuilderHallEmptyState()
            else ...[
              const FortiqEntrance(
                delay: Duration(milliseconds: 110),
                child: _FeaturedSection(),
              ),
              const FortiqEntrance(
                delay: Duration(milliseconds: 150),
                child: _CategoriesSection(),
              ),
              const FortiqEntrance(
                delay: Duration(milliseconds: 190),
                child: _TrendingSection(),
              ),
              if (state.village == Village.home &&
                  state.clanCastleDataset != null)
                const FortiqEntrance(
                  delay: Duration(milliseconds: 220),
                  child: _ClanCastleBanner(),
                ),
              const FortiqEntrance(
                delay: Duration(milliseconds: 250),
                child: _RecentSection(),
              ),
            ],
          ],
        ),
      ),
    );
  }
}

class _HomeHeader extends StatelessWidget {
  const _HomeHeader();

  @override
  Widget build(BuildContext context) {
    final state = StateScope.of(context);
    final total = state.bases.length;
    final showBadge = total > 0 &&
        MediaQuery.sizeOf(context).width >= 350 &&
        MediaQuery.textScalerOf(context).scale(14) <= 16;
    return Padding(
      padding: const EdgeInsets.fromLTRB(20, 0, 10, 0),
      child: Row(
        children: [
          const FortiqEmblem(width: 23, height: 29),
          const SizedBox(width: 8),
          Flexible(
            child: Text(
              'FORTIQ',
              style: context.typography.brand(15),
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
            ),
          ),
          if (showBadge) ...[
            const SizedBox(width: 10),
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 3),
              decoration: BoxDecoration(
                color: context.palette.card,
                borderRadius: BorderRadius.circular(6),
                border: Border.all(color: context.palette.border),
              ),
              child: Text(
                total >= 1000
                    ? '${(total / 1000).toStringAsFixed(1)}k bases'
                    : '$total bases',
                style: context.typography.countBadge.copyWith(
                  color: context.palette.textSecondary,
                ),
              ),
            ),
          ],
          const Spacer(),
          Semantics(
            key: const Key('home-settings'),
            container: true,
            excludeSemantics: true,
            button: true,
            label: 'Open settings',
            child: SizedBox(
              width: 44,
              height: 44,
              child: Center(
                child: FortiqPressable(
                  pressedScale: 0.91,
                  onTap: () => Navigator.of(context).push(
                    SettingsScreen.route(),
                  ),
                  child: Material(
                    color: context.palette.card,
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(12),
                      side: BorderSide(color: context.palette.borderHairline),
                    ),
                    child: SizedBox(
                      width: 40,
                      height: 40,
                      child: Center(
                        child: FortiqIcon(
                          FortiqIcons.settings,
                          size: 19,
                          color: context.palette.textPrimary,
                        ),
                      ),
                    ),
                  ),
                ),
              ),
            ),
          ),
          Semantics(
            key: const Key('home-updates'),
            container: true,
            excludeSemantics: true,
            button: true,
            label: 'App updates',
            child: SizedBox(
              width: 44,
              height: 44,
              child: Center(
                child: FortiqPressable(
                  pressedScale: 0.91,
                  onTap: () {
                    state.updateController.initialize();
                    Navigator.of(context).push(
                      fortiqPageRoute<void>(
                        builder: (_) => UpdateScreen(
                          controller: state.updateController,
                        ),
                      ),
                    );
                  },
                  child: Material(
                    color: context.palette.card,
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(12),
                      side: BorderSide(color: context.palette.borderHairline),
                    ),
                    child: SizedBox(
                      width: 40,
                      height: 40,
                      child: Stack(
                        alignment: Alignment.center,
                        children: [
                          FortiqIcon(
                            FortiqIcons.update,
                            size: 19,
                            color: context.palette.textPrimary,
                          ),
                          Positioned(
                            top: 7,
                            right: 7,
                            child: AnimatedBuilder(
                              animation: state.updateController,
                              builder: (context, _) =>
                                  state.updateController.hasUpdate
                                      ? Container(
                                          width: 7,
                                          height: 7,
                                          decoration: BoxDecoration(
                                            color: context.palette.gold,
                                            shape: BoxShape.circle,
                                          ),
                                        )
                                      : const SizedBox.shrink(),
                            ),
                          ),
                        ],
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

class _Greeting extends StatelessWidget {
  const _Greeting();

  @override
  Widget build(BuildContext context) {
    final state = StateScope.of(context);
    final hallCount = state.countForHall(state.village, state.hallLevel);
    final reviewed = state.curatedIntelligenceCount;
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 20),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(state.timeGreeting, style: context.typography.greetingLabel),
          const SizedBox(height: 3),
          AnimatedSwitcher(
            duration: FortiqMotion.of(context, FortiqMotion.fast),
            layoutBuilder: (currentChild, previousChildren) => Stack(
              alignment: Alignment.centerLeft,
              children: [
                ...previousChildren,
                if (currentChild != null) currentChild,
              ],
            ),
            child: Text(
              state.greetingTitle,
              key: ValueKey<String>(state.greetingTitle),
              style: context.typography.greetingTitle,
            ),
          ),
          if (hallCount > 0) ...[
            const SizedBox(height: 8),
            Wrap(
              spacing: 8,
              runSpacing: 6,
              children: [
                _StatPill(
                  label: '$hallCount ${state.village.hallPrefix} '
                      '${state.hallLevel} layouts',
                ),
                if (reviewed > 0 && state.village == Village.home)
                  _StatPill(
                    label: '$reviewed reviewed',
                    accent: true,
                    icon: FortiqIcons.sparkle,
                    onTap: () => state.openExploreFromHome(
                      allHalls: true,
                      reviewedOnly: true,
                    ),
                  ),
              ],
            ),
          ],
        ],
      ),
    );
  }
}

class _StatPill extends StatelessWidget {
  const _StatPill({
    required this.label,
    this.accent = false,
    this.icon,
    this.onTap,
  });

  final String label;
  final bool accent;
  final List<String>? icon;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final palette = context.palette;
    final pill = Container(
      padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 5),
      decoration: BoxDecoration(
        color: accent ? palette.goldWash10 : palette.surface,
        borderRadius: BorderRadius.circular(8),
        border: Border.all(
          color: accent
              ? palette.gold.withValues(alpha: 0.28)
              : palette.borderHairline,
        ),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          if (icon != null) ...[
            FortiqIcon(
              icon!,
              size: 11,
              color: accent ? palette.gold : palette.textSecondary,
            ),
            const SizedBox(width: 5),
          ],
          Text(
            label,
            style: context.typography.countBadge.copyWith(
              fontSize: 11,
              color: accent ? palette.gold : palette.textSecondary,
            ),
          ),
        ],
      ),
    );
    if (onTap == null) return pill;
    return FortiqPressable(onTap: onTap, pressedScale: 0.95, child: pill);
  }
}

class _VillageAndHallSelectors extends StatelessWidget {
  const _VillageAndHallSelectors();

  @override
  Widget build(BuildContext context) {
    final state = StateScope.of(context);
    final isHome = state.village == Village.home;
    final levels = state.availableHallLevels;
    final duration = FortiqMotion.of(context, FortiqMotion.standard);

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 20),
          child: Container(
            padding: const EdgeInsets.symmetric(horizontal: 3),
            decoration: BoxDecoration(
              color: context.palette.surface,
              borderRadius: BorderRadius.circular(12),
              border: Border.all(color: context.palette.borderHairline),
            ),
            child: LayoutBuilder(
              builder: (context, constraints) {
                final pillWidth = constraints.maxWidth / 2;
                return Stack(
                  alignment: Alignment.center,
                  children: [
                    AnimatedPositioned(
                      duration: duration,
                      curve: FortiqMotion.easeOut,
                      left: isHome ? 0 : pillWidth,
                      top: 3,
                      bottom: 3,
                      width: pillWidth,
                      child: DecoratedBox(
                        decoration: BoxDecoration(
                          color: context.palette.segmentSelected,
                          borderRadius: BorderRadius.circular(9),
                          border: Border.all(
                            color: context.palette.borderGoldSoft,
                          ),
                        ),
                      ),
                    ),
                    Row(
                      children: [
                        _villageTab(
                          context,
                          label: 'Home Village',
                          village: Village.home,
                          selected: isHome,
                          onTap: () => state.selectVillage(Village.home),
                        ),
                        _villageTab(
                          context,
                          label: 'Builder Base',
                          village: Village.builder,
                          selected: !isHome,
                          onTap: () => state.selectVillage(Village.builder),
                        ),
                      ],
                    ),
                  ],
                );
              },
            ),
          ),
        ),
        const SizedBox(height: 10),
        SizedBox(
          height: 48,
          child: ListView.separated(
            scrollDirection: Axis.horizontal,
            padding: const EdgeInsets.symmetric(horizontal: 20),
            itemCount: levels.length,
            separatorBuilder: (_, __) => const SizedBox(width: 8),
            itemBuilder: (context, i) {
              final level = levels[i];
              final count = state.countForHall(state.village, level);
              return Center(
                child: HallChip(
                  label: '${state.village.hallPrefix} $level',
                  selected: level == state.hallLevel,
                  count: count > 0 ? count : null,
                  height: 38,
                  leading: HallIconImage(
                    village: state.village,
                    level: level,
                    size: 22,
                  ),
                  onTap: () => state.selectHallLevel(level),
                ),
              );
            },
          ),
        ),
      ],
    );
  }

  Widget _villageTab(
    BuildContext context, {
    required String label,
    required Village village,
    required bool selected,
    required VoidCallback onTap,
  }) {
    final key = ValueKey(
      'home-village-${label == 'Home Village' ? 'home' : 'builder'}',
    );
    return Expanded(
      child: Semantics(
        key: key,
        container: true,
        excludeSemantics: true,
        role: SemanticsRole.tab,
        selected: selected,
        label: label,
        onTap: onTap,
        child: GestureDetector(
          onTap: onTap,
          behavior: HitTestBehavior.opaque,
          child: SizedBox(
            height: 44,
            child: Center(
              child: Container(
                height: 38,
                alignment: Alignment.center,
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    HallIconImage(
                      village: village,
                      level: village == Village.home ? 19 : 10,
                      size: 18,
                    ),
                    const SizedBox(width: 6),
                    Flexible(
                      child: AnimatedDefaultTextStyle(
                        duration: FortiqMotion.of(context, FortiqMotion.fast),
                        style: context.typography.chipUnselected.copyWith(
                          fontWeight:
                              selected ? FontWeight.w700 : FontWeight.w600,
                          color: selected
                              ? context.palette.textPrimary
                              : context.palette.textSecondary,
                        ),
                        child: Text(
                          label,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _BuilderHallEmptyState extends StatelessWidget {
  const _BuilderHallEmptyState();

  @override
  Widget build(BuildContext context) {
    final state = StateScope.of(context);
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 20),
      child: Container(
        key: const Key('builder-hall-empty'),
        padding: const EdgeInsets.all(22),
        decoration: BoxDecoration(
          color: context.palette.card,
          borderRadius: BorderRadius.circular(16),
          border: Border.all(color: context.palette.border),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              'No ${state.village.hallName} ${state.hallLevel} layouts yet',
              style: context.typography.sectionTitle,
            ),
            const SizedBox(height: 8),
            Text(
              'The public catalogues have not published official '
              '${state.village.hallName} ${state.hallLevel} share links yet. '
              'Fortiq only ships layouts with an official Supercell link, so '
              'this hall stays empty instead of showing another hall.',
              style: context.typography.cardSubtitle.copyWith(height: 1.5),
            ),
            const SizedBox(height: 14),
            TextButton(
              onPressed: () => state.openExploreFromHome(allHalls: true),
              child: Text(
                'Browse all Builder Base layouts',
                style: context.typography.sectionAction.copyWith(fontSize: 14),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _FeaturedSection extends StatelessWidget {
  const _FeaturedSection();

  @override
  Widget build(BuildContext context) {
    final state = StateScope.of(context);
    final featured = state.featured;
    if (featured == null) return const SizedBox.shrink();
    final heroTag = 'home-featured-${featured.id}';
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 20),
      child: AnimatedSwitcher(
        duration: FortiqMotion.of(context, FortiqMotion.standard),
        switchInCurve: FortiqMotion.easeOut,
        child: FeaturedBaseCard(
          key: ValueKey<String>(featured.id),
          base: featured,
          heroTag: heroTag,
          onTap: () => _openDetail(context, featured, heroTag: heroTag),
        ),
      ),
    );
  }
}

void _openDetail(BuildContext context, BaseLayout base, {String? heroTag}) {
  Navigator.of(context).push(
    BaseDetailScreen.route(base: base, heroTag: heroTag),
  );
}

class _SectionHeaderSlot extends StatelessWidget {
  const _SectionHeaderSlot({required this.child});

  final Widget child;

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      height: 46,
      child: Stack(
        children: [
          Positioned(top: 22, left: 0, right: 0, child: child),
        ],
      ),
    );
  }
}

class _CategoryPill extends StatelessWidget {
  const _CategoryPill({
    required this.name,
    required this.paths,
    this.count,
  });

  final String name;
  final List<String> paths;
  final int? count;

  @override
  Widget build(BuildContext context) {
    return Container(
      height: 48,
      padding: const EdgeInsets.symmetric(horizontal: 14),
      decoration: BoxDecoration(
        color: context.palette.card,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: context.palette.border),
      ),
      child: Row(
        children: [
          FortiqIcon(paths, size: 17, color: context.palette.gold),
          const SizedBox(width: 9),
          Text(name, style: context.typography.categoryChip),
          if (count != null && count! > 0) ...[
            const SizedBox(width: 7),
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 5, vertical: 2),
              decoration: BoxDecoration(
                color: context.palette.surface,
                borderRadius: BorderRadius.circular(5),
              ),
              child: Text(
                '$count',
                style: context.typography.countBadge.copyWith(
                  color: context.palette.textSecondary,
                ),
              ),
            ),
          ],
        ],
      ),
    );
  }
}

class _CategoriesSection extends StatelessWidget {
  const _CategoriesSection();

  static const List<(String, String, List<String>)> _cats = [
    ('War', 'War', FortiqIcons.war),
    ('CWL', 'CWL', FortiqIcons.cwl),
    ('Trophy', 'Trophy', FortiqIcons.trophy),
    ('Farming', 'Farming', FortiqIcons.farming),
    ('Hybrid', 'Hybrid', FortiqIcons.hybrid),
    ('Progress', 'Progress', FortiqIcons.progress),
    ('Anti 3 Star', 'Anti 3 Star', FortiqIcons.shieldCheck),
    ('Anti Air', 'Anti Air', FortiqIcons.wind),
    ('Legend', 'Legend League', FortiqIcons.legend),
    ('Fun', 'Fun', FortiqIcons.fun),
  ];

  @override
  Widget build(BuildContext context) {
    final state = StateScope.of(context);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        _SectionHeaderSlot(
          child: SectionHeader(
            title: 'Categories',
            onViewAll: () => state.openExploreFromHome(),
          ),
        ),
        const SizedBox(height: 6),
        SizedBox(
          height: 48,
          child: ListView.separated(
            scrollDirection: Axis.horizontal,
            padding: const EdgeInsets.symmetric(horizontal: 20),
            itemCount: _cats.length,
            separatorBuilder: (_, __) => const SizedBox(width: 8),
            itemBuilder: (context, i) {
              final (label, filterValue, iconPaths) = _cats[i];
              final count = state.countForCategory(
                state.village,
                filterValue,
                hall: state.hallLevel,
              );
              return Semantics(
                key: ValueKey('home-category-$label'),
                container: true,
                excludeSemantics: true,
                button: true,
                label: 'Explore $filterValue bases',
                child: FortiqPressable(
                  pressedScale: 0.95,
                  haptic: true,
                  onTap: () =>
                      state.openExploreFromHome(category: filterValue),
                  child: _CategoryPill(
                    name: label,
                    paths: iconPaths,
                    count: count,
                  ),
                ),
              );
            },
          ),
        ),
      ],
    );
  }
}

class _TrendingSection extends StatefulWidget {
  const _TrendingSection();

  @override
  State<_TrendingSection> createState() => _TrendingSectionState();
}

class _TrendingSectionState extends State<_TrendingSection> {
  final _scrollController = ScrollController();
  int _activeDot = 0;

  @override
  void initState() {
    super.initState();
    _scrollController.addListener(_updateActiveDot);
  }

  @override
  void dispose() {
    _scrollController
      ..removeListener(_updateActiveDot)
      ..dispose();
    super.dispose();
  }

  void _updateActiveDot() {
    if (!_scrollController.hasClients) return;
    final count = StateScope.of(context).trending.length;
    if (count == 0) return;
    final page = (_scrollController.offset / 268).round().clamp(0, count - 1);
    if (page != _activeDot) setState(() => _activeDot = page);
  }

  @override
  Widget build(BuildContext context) {
    final state = StateScope.of(context);
    final trending = state.trending;
    if (trending.isEmpty) return const SizedBox.shrink();
    return Column(
      children: [
        _SectionHeaderSlot(
          child: SectionHeader(
            title: 'Trending',
            dots: trending.length,
            dotsKey: const Key('trending-position'),
            activeDot: _activeDot,
            onViewAll: () => state.openExploreFromHome(),
          ),
        ),
        const SizedBox(height: 8),
        SizedBox(
          height: 262,
          child: ListView.separated(
            controller: _scrollController,
            scrollDirection: Axis.horizontal,
            padding: const EdgeInsets.symmetric(horizontal: 20),
            itemCount: trending.length,
            separatorBuilder: (_, __) => const SizedBox(width: 12),
            itemBuilder: (context, i) {
              final base = trending[i];
              final heroTag = 'home-trending-${base.id}';
              return TrendingCard(
                base: base,
                heroTag: heroTag,
                onTap: () => _openDetail(context, base, heroTag: heroTag),
              );
            },
          ),
        ),
      ],
    );
  }
}

class _ClanCastleBanner extends StatelessWidget {
  const _ClanCastleBanner();

  @override
  Widget build(BuildContext context) {
    final state = StateScope.of(context);
    final th = state.hallLevel;
    final cap = state.clanCastleDataset?.capacityFor(th);
    if (cap == null) return const SizedBox.shrink();
    final presets = state.clanCastleDataset?.compositionsFor(th).length ?? 0;

    return Padding(
      padding: const EdgeInsets.fromLTRB(20, 22, 20, 0),
      child: FortiqPressable(
        pressedScale: 0.98,
        haptic: true,
        onTap: () => Navigator.of(context).push(
          ClanCastleGuideScreen.route(initialTownHall: th),
        ),
        child: Container(
          padding: const EdgeInsets.all(14),
          decoration: BoxDecoration(
            color: context.palette.card,
            borderRadius: BorderRadius.circular(14),
            border: Border.all(
              color: context.palette.gold.withValues(alpha: 0.25),
            ),
            gradient: LinearGradient(
              begin: Alignment.topLeft,
              end: Alignment.bottomRight,
              colors: [
                context.palette.goldWash10,
                context.palette.card,
              ],
            ),
          ),
          child: Row(
            children: [
              Container(
                width: 42,
                height: 42,
                decoration: BoxDecoration(
                  color: context.palette.goldWash12,
                  borderRadius: BorderRadius.circular(12),
                ),
                child: Center(
                  child: FortiqIcon(
                    FortiqIcons.castle,
                    size: 20,
                    color: context.palette.gold,
                  ),
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'TH $th Clan Castle Guide',
                      style: context.typography.cardTitle,
                    ),
                    const SizedBox(height: 3),
                    Text(
                      'Lv. ${cap.clanCastleLevel} · '
                      '${cap.housingCapacity} spaces'
                      '${presets > 0 ? ' · $presets preset${presets == 1 ? '' : 's'}' : ''}',
                      style: context.typography.cardSubtitle,
                    ),
                  ],
                ),
              ),
              FortiqIcon(
                FortiqIcons.chevronRight,
                size: 18,
                color: context.palette.gold,
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _RecentItem extends StatelessWidget {
  const _RecentItem({required this.base});

  final BaseLayout base;

  @override
  Widget build(BuildContext context) {
    final state = StateScope.of(context);
    final reviewed = state.isReviewed(base.id);
    final heroTag = 'home-recent-${base.id}';

    return Padding(
      padding: const EdgeInsets.only(bottom: 10),
      child: FortiqPressable(
        pressedScale: 0.985,
        onTap: () => _openDetail(context, base, heroTag: heroTag),
        child: Material(
          color: context.palette.surface,
          borderRadius: BorderRadius.circular(14),
          child: Stack(
            children: [
              Container(
                padding: const EdgeInsets.all(8),
                decoration: BoxDecoration(
                  borderRadius: BorderRadius.circular(14),
                  border: Border.all(color: context.palette.borderHairline),
                ),
                child: Row(
                  children: [
                    ClipRRect(
                      borderRadius: BorderRadius.circular(10),
                      child: SizedBox(
                        width: 72,
                        height: 72,
                        child: Stack(
                          fit: StackFit.expand,
                          children: [
                            Hero(
                              tag: heroTag,
                              child: LayoutPreview(base: base),
                            ),
                            if (reviewed)
                              Positioned(
                                left: 4,
                                top: 4,
                                child: Container(
                                  width: 16,
                                  height: 16,
                                  decoration: BoxDecoration(
                                    color: context.palette.badgeBackdrop,
                                    borderRadius: BorderRadius.circular(4),
                                  ),
                                  child: Center(
                                    child: FortiqIcon(
                                      FortiqIcons.sparkle,
                                      size: 10,
                                      color: context.palette.gold,
                                    ),
                                  ),
                                ),
                              ),
                          ],
                        ),
                      ),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            base.name,
                            style: context.typography.cardTitle,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                          ),
                          const SizedBox(height: 4),
                          Text(
                            '${base.hallBadge} · ${base.categoriesLabel} · ${base.creatorHandle}',
                            style: context.typography.cardSubtitle,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                          ),
                          const SizedBox(height: 4),
                          Row(
                            children: [
                              Text(
                                base.updatedText != '—'
                                    ? base.updatedText
                                    : base.sourceDisplayName,
                                style: context.typography.cardTime,
                              ),
                              if (base.isWarSlot && !base.isSample) ...[
                                const SizedBox(width: 8),
                                OverlayMetaBadge(
                                  label: 'War slot',
                                  color: context.palette.gold,
                                ),
                              ],
                            ],
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(width: 12),
                    const SizedBox(width: 40, height: 40),
                  ],
                ),
              ),
              Positioned(
                right: 4,
                top: 22,
                child: Semantics(
                  key: ValueKey('home-recent-open-${base.id}'),
                  container: true,
                  excludeSemantics: true,
                  button: true,
                  label: 'Open ${base.name} in game',
                  onTap: () => GameActions.openInGame(context, base),
                  child: FortiqPressable(
                    pressedScale: 0.9,
                    onTap: () => GameActions.openInGame(context, base),
                    child: SizedBox(
                      width: 44,
                      height: 44,
                      child: Stack(
                        children: [
                          Positioned(
                            right: 4,
                            top: 2,
                            child: SizedBox(
                              width: 40,
                              height: 40,
                              child: Material(
                                color: context.palette.card,
                                shape: RoundedRectangleBorder(
                                  borderRadius: BorderRadius.circular(10),
                                  side: BorderSide(
                                    color: context.palette.borderStrong,
                                  ),
                                ),
                                child: Center(
                                  child: FortiqIcon(
                                    FortiqIcons.external,
                                    size: 17,
                                    color: context.palette.textPrimary,
                                  ),
                                ),
                              ),
                            ),
                          ),
                        ],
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

class _RecentSection extends StatelessWidget {
  const _RecentSection();

  @override
  Widget build(BuildContext context) {
    final state = StateScope.of(context);
    final recent = state.recent;
    if (recent.isEmpty) return const SizedBox.shrink();
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 20),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          _SectionHeaderSlot(
            child: SectionHeader(
              title: 'Recently added',
              onViewAll: () => state.openExploreFromHome(),
            ),
          ),
          const SizedBox(height: 6),
          for (final base in recent) _RecentItem(base: base),
        ],
      ),
    );
  }
}
