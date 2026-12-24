import 'package:flutter/material.dart';

import '../../app/theme/app_palette.dart';
import '../../app/theme/app_typography.dart';
import '../../core/assets/clash_assets.dart';
import '../../core/icons/fortiq_icons.dart';
import '../../core/widgets/buttons.dart';
import '../../core/widgets/chips.dart';
import '../../core/widgets/expanded_tap_area.dart';
import '../../core/widgets/state_scope.dart';
import '../../data/models/base_layout.dart';
import '../../data/models/filters.dart';

/// Filters bottom sheet with live result count preview, OpenLayout slot filter,
/// source filter, reviewed-intelligence toggle, complete hall chips, and clean
/// wrapping freshness chips.
class FiltersSheet extends StatefulWidget {
  const FiltersSheet({super.key});

  @override
  State<FiltersSheet> createState() => _FiltersSheetState();
}

class _FiltersSheetState extends State<FiltersSheet> {
  ExploreFilters? _draft;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _draft ??= StateScope.of(context).filters.copy();
  }

  ExploreFilters get _d => _draft!;

  void _toggleSet(Set<String> set, String v) =>
      setState(() => set.contains(v) ? set.remove(v) : set.add(v));

  @override
  Widget build(BuildContext context) {
    final state = StateScope.of(context);
    final village = _d.village ?? Village.home;
    final isHome = village == Village.home;
    final maxHall = village.maxHall;
    final hallCount = isHome ? 6 : 5;
    final sourceHalls = state.bases
        .where((base) => base.village == village && base.hallLevel != null)
        .map((base) => base.hallLevel!)
        .toSet();
    final halls = sourceHalls.isEmpty
        ? [for (var l = maxHall; l > maxHall - hallCount && l > 0; l--) l]
        : sourceHalls.toList()
      ..sort((a, b) => b.compareTo(a));
    final sourceCategories =
        state.bases.expand((base) => base.categories).toSet();
    final categories = [
      ...baseCategories.where(sourceCategories.contains),
      ...sourceCategories.where((value) => !baseCategories.contains(value)),
    ];
    final sourceStyles = state.bases
        .map((base) => base.layoutStyle)
        .where((value) => value.isNotEmpty)
        .toSet();
    final styles = sourceStyles.isEmpty
        ? const [
            'Asymmetrical',
            'Box',
            'Diamond',
            'Island',
            'Ring',
            'Symmetrical',
          ]
        : (sourceStyles.toList()..sort());
    final availableSources = state.catalogueSources;
    final matchCount = state.countMatchingFilters(_d, query: state.query);
    final activeDraftCount = _d.activeGroupCount;

    return Container(
      margin: EdgeInsets.only(
        top: MediaQuery.of(context).padding.top + 8 + kToolbarHeight,
      ),
      decoration: BoxDecoration(
        color: context.palette.surface,
        borderRadius: const BorderRadius.vertical(top: Radius.circular(20)),
        border: Border(top: BorderSide(color: context.palette.borderStrong)),
      ),
      child: Column(
        children: [
          Expanded(
            child: SingleChildScrollView(
              padding: const EdgeInsets.fromLTRB(20, 10, 20, 20),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Center(
                    child: Container(
                      width: 36,
                      height: 4,
                      decoration: BoxDecoration(
                        color: context.palette.chipInactive,
                        borderRadius: BorderRadius.circular(2),
                      ),
                    ),
                  ),
                  const SizedBox(height: 14),
                  Row(
                    children: [
                      Text('Filters', style: context.typography.filtersTitle),
                      if (activeDraftCount > 0) ...[
                        const SizedBox(width: 8),
                        Container(
                          padding: const EdgeInsets.symmetric(
                              horizontal: 7, vertical: 3),
                          decoration: BoxDecoration(
                            color: context.palette.goldWash18,
                            borderRadius: BorderRadius.circular(8),
                          ),
                          child: Text(
                            '$activeDraftCount active',
                            style: context.typography.countBadge,
                          ),
                        ),
                      ],
                      const Spacer(),
                      _CloseButton(onTap: () => Navigator.of(context).pop()),
                    ],
                  ),
                  const SizedBox(height: 12),
                  _Group(
                    label: 'VILLAGE',
                    child: SegmentedToggle(
                      options: const ['Home Village', 'Builder Base'],
                      selected: isHome ? 0 : 1,
                      onSelect: (i) => setState(() =>
                          _d.village = i == 0 ? Village.home : Village.builder),
                      containerColor: context.palette.card,
                      selectedColor: context.palette.segmentSelectedSheet,
                      showContainerBorder: false,
                      showSelectedBorder: true,
                    ),
                  ),
                  if (isHome)
                    _Group(
                      label: 'LAYOUT SLOT',
                      child: SegmentedToggle(
                        options: LayoutSlot.values.map((s) => s.label).toList(),
                        selected: _d.slot.index,
                        onSelect: (i) =>
                            setState(() => _d.slot = LayoutSlot.values[i]),
                        height: 36,
                        containerColor: context.palette.card,
                        selectedColor: context.palette.segmentSelectedSheet,
                        showContainerBorder: false,
                        showSelectedBorder: true,
                      ),
                    ),
                  _Group(
                    label: isHome ? 'TOWN HALL' : 'BUILDER HALL',
                    child: Wrap(
                      spacing: 8,
                      runSpacing: 8,
                      children: [
                        for (final h in halls)
                          HallChip(
                            label: '${village.hallPrefix} $h',
                            selected: _d.hallLevels.contains(h),
                            height: 36,
                            leading: HallIconImage(
                              village: village,
                              level: h,
                              size: 19,
                            ),
                            onTap: () => setState(() =>
                                _d.hallLevels.contains(h)
                                    ? _d.hallLevels.remove(h)
                                    : _d.hallLevels.add(h)),
                          ),
                      ],
                    ),
                  ),
                  _Group(
                    label: 'CATEGORY',
                    child: Wrap(
                      spacing: 8,
                      runSpacing: 8,
                      children: [
                        for (final c in categories)
                          PillChip(
                            label: c,
                            selected: _d.categories.contains(c),
                            onTap: () => _toggleSet(_d.categories, c),
                          ),
                      ],
                    ),
                  ),
                  _Group(
                    label: 'LAYOUT STYLE',
                    child: Wrap(
                      spacing: 8,
                      runSpacing: 8,
                      children: [
                        for (final s in styles)
                          PillChip(
                            label: s,
                            selected: _d.styles.contains(s),
                            onTap: () => _toggleSet(_d.styles, s),
                          ),
                      ],
                    ),
                  ),
                  if (availableSources.length > 1)
                    _Group(
                      label: 'SOURCE',
                      child: Wrap(
                        spacing: 8,
                        runSpacing: 8,
                        children: [
                          for (final src in availableSources)
                            PillChip(
                              label: switch (src) {
                                'clash-bases' => 'Clash Bases',
                                'basemelon' => 'BaseMelon',
                                'cocbases' => 'CocBases',
                                'clashofclanslayouts' => 'CoC Layouts (.org)',
                                'clashofclans-layouts' => 'CoC Layouts (.com)',
                                'user-import' => 'Imported',
                                _ => src,
                              },
                              selected: _d.sourceIds.contains(src),
                              onTap: () => _toggleSet(_d.sourceIds, src),
                            ),
                        ],
                      ),
                    ),
                  _Group(
                    label: 'FRESHNESS',
                    child: Wrap(
                      spacing: 8,
                      runSpacing: 8,
                      children: [
                        for (final f in Freshness.values)
                          PillChip(
                            label: f.label,
                            selected: _d.freshness == f,
                            onTap: () => setState(() => _d.freshness = f),
                          ),
                      ],
                    ),
                  ),
                  if (state.curatedIntelligenceCount > 0) ...[
                    _ToggleRow(
                      icon: FortiqIcons.sparkle,
                      iconColor: context.palette.gold,
                      label: 'Reviewed intelligence only',
                      value: _d.reviewedOnly,
                      onChanged: (v) => setState(() => _d.reviewedOnly = v),
                    ),
                    const SizedBox(height: 10),
                  ],
                  if (state.bases.any((base) => base.creator.verified))
                    _ToggleRow(
                      icon: FortiqIcons.shieldCheck,
                      iconColor: context.palette.success,
                      label: 'Verified builders only',
                      value: _d.verifiedOnly,
                      onChanged: (v) => setState(() => _d.verifiedOnly = v),
                    ),
                ],
              ),
            ),
          ),
          SafeArea(
            top: false,
            minimum: const EdgeInsets.only(bottom: 30),
            child: Container(
              padding: const EdgeInsets.fromLTRB(20, 12, 20, 0),
              decoration: BoxDecoration(
                color: context.palette.surface,
                border: Border(top: BorderSide(color: context.palette.border)),
              ),
              child: Row(
                children: [
                  GhostButton(
                    label: 'Reset',
                    onTap: () => setState(() => _d.reset()),
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: PrimaryButton(
                      label:
                          'Show $matchCount Result${matchCount == 1 ? '' : 's'}',
                      height: 52,
                      onTap: () {
                        state.applyFilters(_d);
                        Navigator.of(context).pop();
                      },
                    ),
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _Group extends StatelessWidget {
  const _Group({required this.label, required this.child});

  final String label;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(label, style: context.typography.filterGroup),
          const SizedBox(height: 10),
          child,
        ],
      ),
    );
  }
}

class _ToggleRow extends StatelessWidget {
  const _ToggleRow({
    required this.icon,
    required this.iconColor,
    required this.label,
    required this.value,
    required this.onChanged,
  });

  final List<String> icon;
  final Color iconColor;
  final String label;
  final bool value;
  final ValueChanged<bool> onChanged;

  @override
  Widget build(BuildContext context) {
    return Semantics(
      container: true,
      excludeSemantics: true,
      label: label,
      toggled: value,
      enabled: true,
      onTap: () => onChanged(!value),
      child: Material(
        color: context.palette.card,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(12),
          side: BorderSide(color: context.palette.border),
        ),
        child: InkWell(
          onTap: () => onChanged(!value),
          borderRadius: BorderRadius.circular(12),
          child: Container(
            constraints: const BoxConstraints(minHeight: 48),
            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
            child: Row(
              children: [
                FortiqIcon(icon, size: 18, color: iconColor),
                const SizedBox(width: 10),
                Expanded(
                  child: Text(
                    label,
                    style: context.typography.switchLabel,
                    maxLines: 2,
                  ),
                ),
                const SizedBox(width: 8),
                ToggleSwitch(value: value, onChanged: onChanged),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _CloseButton extends StatelessWidget {
  const _CloseButton({required this.onTap});

  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Semantics(
      key: const Key('filters-close'),
      container: true,
      excludeSemantics: true,
      button: true,
      label: 'Close filters',
      onTap: onTap,
      child: SizedBox(
        width: 44,
        height: 44,
        child: Center(
          child: ExpandedTapArea.toTarget(
            size: 36,
            child: Material(
              color: context.palette.card,
              borderRadius: BorderRadius.circular(10),
              child: InkWell(
                onTap: onTap,
                borderRadius: BorderRadius.circular(10),
                child: SizedBox(
                  width: 36,
                  height: 36,
                  child: Center(
                    child: FortiqIcon(
                      FortiqIcons.close,
                      size: 17,
                      color: context.palette.textSecondary,
                    ),
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
