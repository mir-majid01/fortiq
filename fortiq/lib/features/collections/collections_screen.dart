import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../../app/tabs.dart';
import '../../app/theme/app_palette.dart';
import '../../app/theme/app_typography.dart';
import '../../core/icons/fortiq_icons.dart';
import '../../core/widgets/badges.dart';
import '../../core/widgets/buttons.dart';
import '../../core/widgets/chips.dart';
import '../../core/widgets/fortiq_motion.dart';
import '../../core/widgets/state_scope.dart';
import '../../core/widgets/tab_page.dart';
import '../../data/models/base_layout.dart';
import '../../data/models/saved_collection.dart';
import '../base_detail/base_detail_screen.dart';
import '../base_preview/layout_preview.dart';
import '../compare/compare_bases_screen.dart';
import '../import/import_base_sheet.dart';
import '../shared/placeholder_tab.dart';

/// Collections — saved (favourited) bases, custom folders, recently viewed
/// history, link-pack export, compare shortcut, and import action.
class CollectionsScreen extends StatefulWidget {
  const CollectionsScreen({super.key});

  @override
  State<CollectionsScreen> createState() => _CollectionsScreenState();
}

class _CollectionsScreenState extends State<CollectionsScreen> {
  // 'all' = All saved, 'recent' = Recently viewed, otherwise folder ID.
  String _selectedScope = 'all';

  void _openImport(BuildContext context) {
    showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      barrierColor: context.palette.scrim.withValues(alpha: 0.86),
      builder: (_) => const ImportBaseSheet(),
    );
  }

  Future<void> _showCreateFolderSheet(BuildContext context) async {
    final state = StateScope.of(context);
    final controller = TextEditingController();
    await showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      backgroundColor: context.palette.surface,
      barrierColor: context.palette.scrim.withValues(alpha: 0.86),
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
      ),
      builder: (sheetContext) => Padding(
        padding: EdgeInsets.fromLTRB(
          20,
          16,
          20,
          MediaQuery.viewInsetsOf(sheetContext).bottom + 24,
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Center(
              child: Container(
                width: 36,
                height: 4,
                decoration: BoxDecoration(
                  color: sheetContext.palette.chipInactive,
                  borderRadius: BorderRadius.circular(2),
                ),
              ),
            ),
            const SizedBox(height: 16),
            Text('New collection', style: sheetContext.typography.filtersTitle),
            const SizedBox(height: 6),
            Text(
              'Group saved bases into sets like CWL War, Legend Push, or '
              'Farming.',
              style: sheetContext.typography.cardSubtitle,
            ),
            const SizedBox(height: 14),
            TextField(
              controller: controller,
              autofocus: true,
              style: sheetContext.typography.cardTitle,
              decoration: InputDecoration(
                hintText: 'Folder name',
                hintStyle: sheetContext.typography.searchHint,
                filled: true,
                fillColor: sheetContext.palette.card,
                border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(12),
                  borderSide:
                      BorderSide(color: sheetContext.palette.borderStrong),
                ),
              ),
            ),
            const SizedBox(height: 14),
            PrimaryButton(
              label: 'Create folder',
              height: 48,
              onTap: () async {
                final name = controller.text.trim();
                if (name.isEmpty) return;
                final created = await state.createCollection(name: name);
                if (!sheetContext.mounted) return;
                setState(() => _selectedScope = created.id);
                Navigator.of(sheetContext).pop();
              },
            ),
          ],
        ),
      ),
    );
    controller.dispose();
  }

  Future<void> _copyFolderLinks(
    BuildContext context,
    String title,
    List<BaseLayout> bases,
  ) async {
    final links = bases
        .where((b) => b.gameLink != null)
        .map((b) => '${b.name} (${b.hallBadge}):\n${b.gameLink}')
        .toList();
    if (links.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('No shareable links in this list yet.')),
      );
      return;
    }
    await Clipboard.setData(
      ClipboardData(text: '$title\n\n${links.join('\n\n')}'),
    );
    if (context.mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            'Copied ${links.length} layout link${links.length == 1 ? '' : 's'} '
            'to clipboard',
          ),
        ),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final state = StateScope.of(context);
    final savedIds = state.favoriteIds.toList(growable: false);
    final recentIds = state.recentViewedIds;
    final folders = state.collections;

    // Keep Collections honest when nothing is saved or organized yet.
    if (savedIds.isEmpty && folders.isEmpty && _selectedScope != 'recent') {
      return PlaceholderTab(
        title: 'Collections',
        message: 'Tap the heart on any base to save it here for later.',
        action: Wrap(
          spacing: 10,
          runSpacing: 10,
          alignment: WrapAlignment.center,
          children: [
            PrimaryButton(
              label: 'Explore bases',
              height: 44,
              expanded: false,
              onTap: () => state.tabIndex = AppTab.explore,
            ),
            GhostButton(
              label: 'Import a base',
              height: 44,
              onTap: () => _openImport(context),
            ),
            if (recentIds.isNotEmpty)
              TextButton(
                onPressed: () => setState(() => _selectedScope = 'recent'),
                child: Text(
                  'Recently viewed (${recentIds.length})',
                  style: context.typography.sectionAction,
                ),
              ),
          ],
        ),
      );
    }

    // Resolve active folder if selected; fallback to 'all' if deleted.
    SavedCollection? activeFolder;
    if (_selectedScope != 'all' && _selectedScope != 'recent') {
      for (final f in folders) {
        if (f.id == _selectedScope) {
          activeFolder = f;
          break;
        }
      }
      if (activeFolder == null) _selectedScope = 'all';
    }

    final displayIds = switch (_selectedScope) {
      'recent' => recentIds,
      'all' => savedIds,
      _ => activeFolder?.baseIds ?? savedIds,
    };

    final resolvedBases = [
      for (final id in displayIds)
        if (state.baseById(id) case final b?) b,
    ];

    return TabPage(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const SizedBox(height: 2),
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 20),
            child: Row(
              children: [
                Text('Collections', style: context.typography.screenTitle),
                if (savedIds.isNotEmpty) ...[
                  const SizedBox(width: 8),
                  Container(
                    padding:
                        const EdgeInsets.symmetric(horizontal: 7, vertical: 3),
                    decoration: BoxDecoration(
                      color: context.palette.goldWash12,
                      borderRadius: BorderRadius.circular(7),
                    ),
                    child: Text(
                      '${savedIds.length}',
                      style: context.typography.countBadge,
                    ),
                  ),
                ],
                const Spacer(),
                if (state.compareIds.isNotEmpty) ...[
                  FortiqPressable(
                    pressedScale: 0.91,
                    onTap: () =>
                        Navigator.of(context).push(CompareBasesScreen.route()),
                    child: Container(
                      height: 36,
                      padding: const EdgeInsets.symmetric(horizontal: 10),
                      decoration: BoxDecoration(
                        color: context.palette.goldWash12,
                        borderRadius: BorderRadius.circular(10),
                        border: Border.all(
                          color: context.palette.gold.withValues(alpha: 0.4),
                        ),
                      ),
                      child: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          FortiqIcon(FortiqIcons.compare,
                              size: 14, color: context.palette.gold),
                          const SizedBox(width: 5),
                          Text(
                            '${state.compareIds.length}/2',
                            style: context.typography.countBadge,
                          ),
                        ],
                      ),
                    ),
                  ),
                  const SizedBox(width: 8),
                ],
                if (resolvedBases.isNotEmpty) ...[
                  FortiqPressable(
                    pressedScale: 0.91,
                    onTap: () => _copyFolderLinks(
                      context,
                      activeFolder?.name ??
                          (_selectedScope == 'recent'
                              ? 'Recently viewed'
                              : 'Saved Fortiq bases'),
                      resolvedBases,
                    ),
                    child: Container(
                      width: 36,
                      height: 36,
                      decoration: BoxDecoration(
                        color: context.palette.card,
                        borderRadius: BorderRadius.circular(10),
                        border: Border.all(color: context.palette.border),
                      ),
                      child: Center(
                        child: FortiqIcon(
                          FortiqIcons.copy,
                          size: 15,
                          color: context.palette.textPrimary,
                        ),
                      ),
                    ),
                  ),
                  const SizedBox(width: 8),
                ],
                FortiqPressable(
                  pressedScale: 0.91,
                  onTap: () => _openImport(context),
                  child: Container(
                    width: 36,
                    height: 36,
                    decoration: BoxDecoration(
                      color: context.palette.card,
                      borderRadius: BorderRadius.circular(10),
                      border: Border.all(color: context.palette.border),
                    ),
                    child: Center(
                      child: FortiqIcon(
                        FortiqIcons.plus,
                        size: 16,
                        color: context.palette.gold,
                      ),
                    ),
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 12),
          // Horizontal scope chips using SingleChildScrollView so ListView
          // remains the single vertical scrollable list in Collections.
          SingleChildScrollView(
            scrollDirection: Axis.horizontal,
            padding: const EdgeInsets.symmetric(horizontal: 20),
            child: Row(
              children: [
                PillChip(
                  label: 'All saved',
                  count: savedIds.length,
                  selected: _selectedScope == 'all',
                  onTap: () => setState(() => _selectedScope = 'all'),
                ),
                const SizedBox(width: 8),
                if (recentIds.isNotEmpty) ...[
                  PillChip(
                    label: 'Recent',
                    count: recentIds.length,
                    selected: _selectedScope == 'recent',
                    onTap: () => setState(() => _selectedScope = 'recent'),
                  ),
                  const SizedBox(width: 8),
                ],
                for (final folder in folders) ...[
                  PillChip(
                    label: folder.name,
                    count: folder.baseIds.length,
                    selected: _selectedScope == folder.id,
                    onTap: () => setState(() => _selectedScope = folder.id),
                  ),
                  const SizedBox(width: 8),
                ],
                PillChip(
                  label: 'New folder',
                  leading: FortiqIcon(
                    FortiqIcons.plus,
                    size: 12,
                    color: context.palette.gold,
                  ),
                  selected: false,
                  onTap: () => _showCreateFolderSheet(context),
                ),
              ],
            ),
          ),
          if (activeFolder != null) ...[
            Padding(
              padding: const EdgeInsets.fromLTRB(20, 10, 20, 0),
              child: Row(
                children: [
                  Text(
                    activeFolder.name,
                    style: context.typography.cardTitle,
                  ),
                  const Spacer(),
                  GestureDetector(
                    onTap: () async {
                      await state.deleteCollection(activeFolder!.id);
                      if (mounted) setState(() => _selectedScope = 'all');
                    },
                    child: Text(
                      'Delete folder',
                      style: context.typography.countBadge.copyWith(
                        fontSize: 11,
                        color: context.palette.error,
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ],
          const SizedBox(height: 12),
          Expanded(
            child: displayIds.isEmpty
                ? Center(
                    child: Padding(
                      padding: const EdgeInsets.all(36),
                      child: Text(
                        _selectedScope == 'recent'
                            ? 'Bases you open will appear here.'
                            : 'No bases in this list yet. Tap Folder on any '
                                'base detail screen to add it.',
                        style: context.typography.cardSubtitle
                            .copyWith(height: 1.5),
                        textAlign: TextAlign.center,
                      ),
                    ),
                  )
                : ListView.builder(
                    padding: EdgeInsets.fromLTRB(
                      20,
                      0,
                      20,
                      TabPage.contentBottomPadding(context),
                    ),
                    itemCount: displayIds.length,
                    itemBuilder: (context, i) {
                      final id = displayIds[i];
                      final base = state.baseById(id);
                      return base == null
                          ? _UnavailableBaseCard(id: id)
                          : _SavedBaseCard(
                              base: base,
                              hasNote: state.noteFor(base.id) != null,
                              isSaved: state.isFavorite(base.id),
                            );
                    },
                  ),
          ),
        ],
      ),
    );
  }
}

class _SavedBaseCard extends StatelessWidget {
  const _SavedBaseCard({
    required this.base,
    required this.hasNote,
    required this.isSaved,
  });

  final BaseLayout base;
  final bool hasNote;
  final bool isSaved;

  @override
  Widget build(BuildContext context) {
    final heroTag = 'collections-${base.id}';
    return Padding(
      key: ValueKey('collections-base-${base.id}'),
      padding: const EdgeInsets.only(bottom: 10),
      child: FortiqPressable(
        pressedScale: 0.985,
        onTap: () => Navigator.of(context).push(
          BaseDetailScreen.route(base: base, heroTag: heroTag),
        ),
        child: Material(
          color: context.palette.surface,
          borderRadius: BorderRadius.circular(14),
          child: Container(
            height: 88,
            padding: const EdgeInsets.all(8),
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(14),
              border: Border.all(color: context.palette.border),
            ),
            child: Row(
              children: [
                ClipRRect(
                  borderRadius: BorderRadius.circular(10),
                  child: SizedBox(
                    width: 72,
                    height: 72,
                    child: Hero(
                      tag: heroTag,
                      child: LayoutPreview(base: base),
                    ),
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      Text(
                        base.name,
                        style: context.typography.cardTitle,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                      ),
                      const SizedBox(height: 3),
                      Text(
                        '${base.hallBadge} · ${base.categoriesLabel}',
                        style: context.typography.cardSubtitle,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                      ),
                      if (hasNote || (base.isWarSlot && !base.isSample)) ...[
                        const SizedBox(height: 5),
                        Row(
                          children: [
                            if (base.isWarSlot && !base.isSample)
                              OverlayMetaBadge(
                                label: 'War slot',
                                color: context.palette.textSecondary,
                              ),
                            if (hasNote) ...[
                              if (base.isWarSlot && !base.isSample)
                                const SizedBox(width: 6),
                              OverlayMetaBadge(
                                label: 'Note',
                                icon: FortiqIcons.note,
                                color: context.palette.gold,
                              ),
                            ],
                          ],
                        ),
                      ],
                    ],
                  ),
                ),
                HeartButton(
                  favorited: isSaved,
                  onTap: () => StateScope.toggleFavorite(context, base.id),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _UnavailableBaseCard extends StatelessWidget {
  const _UnavailableBaseCard({required this.id});

  final String id;

  @override
  Widget build(BuildContext context) {
    return Padding(
      key: ValueKey<String>('collections-unavailable-$id'),
      padding: const EdgeInsets.only(bottom: 10),
      child: Material(
        color: context.palette.surface,
        borderRadius: BorderRadius.circular(14),
        child: Container(
          height: 88,
          padding: const EdgeInsets.all(8),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(14),
            border: Border.all(color: context.palette.border),
          ),
          child: Row(
            children: [
              Container(
                width: 72,
                height: 72,
                decoration: BoxDecoration(
                  color: context.palette.card,
                  borderRadius: BorderRadius.circular(10),
                ),
                child: Center(
                  child: FortiqIcon(
                    FortiqIcons.navCollections,
                    size: 24,
                    color: context.palette.textSecondary,
                  ),
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    Text('Unavailable base',
                        style: context.typography.cardTitle),
                    const SizedBox(height: 3),
                    Text(
                      'Saved ID: $id',
                      style: context.typography.cardSubtitle,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                    ),
                  ],
                ),
              ),
              HeartButton(
                favorited: true,
                onTap: () => StateScope.toggleFavorite(context, id),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
