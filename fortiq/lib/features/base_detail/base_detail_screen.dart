import 'dart:async';
import 'dart:ui' show ImageFilter;

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../../app/state/app_state.dart';
import '../../app/theme/app_palette.dart';
import '../../app/theme/app_typography.dart';
import '../../core/icons/fortiq_icons.dart';
import '../../core/services/external_links.dart';
import '../../core/services/haptics.dart';
import '../../core/widgets/badges.dart';
import '../../core/widgets/buttons.dart';
import '../../core/widgets/creator_avatar.dart';
import '../../core/widgets/fortiq_motion.dart';
import '../../core/widgets/game_actions.dart';
import '../../core/widgets/state_scope.dart';
import '../../data/models/base_intelligence.dart';
import '../../data/models/base_layout.dart';
import '../base_preview/layout_preview.dart';
import '../compare/compare_bases_screen.dart';
import 'expanded_base_preview.dart';
import 'widgets/base_intelligence_section.dart';
import 'widgets/clan_castle_section.dart';

/// Base detail — full-bleed Hero preview with scroll-aware frosted header,
/// quick actions (Save to folder, Note, Compare, Zoom), interactive tags,
/// Base Intelligence, Defending Clan Castle, similar bases, and animated
/// Open-in-Game / Copy bar.
class BaseDetailScreen extends StatefulWidget {
  const BaseDetailScreen({super.key, required this.base, this.heroTag});

  final BaseLayout base;
  final String? heroTag;

  static Route<void> route({required BaseLayout base, String? heroTag}) =>
      fortiqPageRoute<void>(
        opaque: false,
        builder: (_) => BaseDetailScreen(base: base, heroTag: heroTag),
      );

  @override
  State<BaseDetailScreen> createState() => _BaseDetailScreenState();
}

class _BaseDetailScreenState extends State<BaseDetailScreen> {
  final _scrollController = ScrollController();
  double _scrollOffset = 0;
  bool _copied = false;
  Timer? _copyTimer;
  bool _recordedView = false;

  BaseLayout get base => widget.base;

  @override
  void initState() {
    super.initState();
    _scrollController.addListener(_onScroll);
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (!_recordedView) {
      _recordedView = true;
      StateScope.of(context).recordViewed(base.id);
    }
  }

  void _onScroll() {
    if (!mounted) return;
    setState(() => _scrollOffset = _scrollController.offset);
  }

  @override
  void dispose() {
    _copyTimer?.cancel();
    _scrollController
      ..removeListener(_onScroll)
      ..dispose();
    super.dispose();
  }

  Future<void> _copyLink() async {
    await GameActions.copyLink(context, base);
    if (!mounted || base.gameLink == null) return;
    final state = StateScope.maybeOf(context);
    if (state != null) Haptics.selection(state);
    setState(() => _copied = true);
    _copyTimer?.cancel();
    _copyTimer = Timer(const Duration(seconds: 2), () {
      if (mounted) setState(() => _copied = false);
    });
  }

  void _openExpanded(BuildContext context) {
    Navigator.of(context).push(
      ExpandedBasePreview.route(
        seed: base.previewSeed,
        title: base.name,
        base: base,
        heroTag: widget.heroTag,
      ),
    );
  }

  Future<void> _showNoteSheet(BuildContext context, AppState state) async {
    final controller = TextEditingController(text: state.noteFor(base.id) ?? '');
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
            Text('Personal note', style: sheetContext.typography.filtersTitle),
            const SizedBox(height: 4),
            Text(
              'Stored privately on this device for ${base.name}.',
              style: sheetContext.typography.cardSubtitle,
            ),
            const SizedBox(height: 14),
            TextField(
              controller: controller,
              maxLines: 4,
              autofocus: true,
              style: sheetContext.typography.cardTitle,
              decoration: InputDecoration(
                hintText: 'e.g. Held Root Riders well, swap poison to rage…',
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
            Row(
              children: [
                if ((state.noteFor(base.id) ?? '').isNotEmpty) ...[
                  GhostButton(
                    label: 'Clear',
                    height: 48,
                    onTap: () async {
                      await state.saveNote(base.id, '');
                      if (sheetContext.mounted) Navigator.pop(sheetContext);
                    },
                  ),
                  const SizedBox(width: 10),
                ],
                Expanded(
                  child: PrimaryButton(
                    label: 'Save note',
                    height: 48,
                    onTap: () async {
                      await state.saveNote(base.id, controller.text);
                      if (sheetContext.mounted) Navigator.pop(sheetContext);
                    },
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
    controller.dispose();
  }

  Future<void> _showFolderSheet(BuildContext context, AppState state) async {
    final nameController = TextEditingController();
    await showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      backgroundColor: context.palette.surface,
      barrierColor: context.palette.scrim.withValues(alpha: 0.86),
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
      ),
      builder: (sheetContext) => StatefulBuilder(
        builder: (sheetContext, setSheetState) {
          final folders = state.collections;
          return Padding(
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
                Text(
                  'Save to collection',
                  style: sheetContext.typography.filtersTitle,
                ),
                const SizedBox(height: 12),
                if (folders.isEmpty)
                  Padding(
                    padding: const EdgeInsets.only(bottom: 12),
                    child: Text(
                      'Create your first folder below to organize layouts '
                      '(e.g. CWL War, Legend Push).',
                      style: sheetContext.typography.cardSubtitle
                          .copyWith(height: 1.45),
                    ),
                  )
                else
                  for (final folder in folders)
                    ListTile(
                      contentPadding: EdgeInsets.zero,
                      leading: FortiqIcon(
                        FortiqIcons.navCollections,
                        size: 20,
                        color: folder.baseIds.contains(base.id)
                            ? sheetContext.palette.gold
                            : sheetContext.palette.textSecondary,
                      ),
                      title: Text(
                        folder.name,
                        style: sheetContext.typography.cardTitle,
                      ),
                      subtitle: Text(
                        '${folder.baseIds.length} saved',
                        style: sheetContext.typography.cardSubtitle,
                      ),
                      trailing: folder.baseIds.contains(base.id)
                          ? FortiqIcon(
                              FortiqIcons.check,
                              size: 18,
                              color: sheetContext.palette.gold,
                              strokeWidth: 2.3,
                            )
                          : null,
                      onTap: () async {
                        await state.toggleBaseInCollection(folder.id, base.id);
                        if (!state.isFavorite(base.id)) {
                          await state.toggleFavorite(base.id);
                        }
                        setSheetState(() {});
                      },
                    ),
                const Divider(height: 20),
                Row(
                  children: [
                    Expanded(
                      child: TextField(
                        controller: nameController,
                        style: sheetContext.typography.cardTitle,
                        decoration: InputDecoration(
                          hintText: 'New folder name…',
                          hintStyle: sheetContext.typography.searchHint,
                          filled: true,
                          fillColor: sheetContext.palette.card,
                          contentPadding: const EdgeInsets.symmetric(
                            horizontal: 12,
                            vertical: 12,
                          ),
                          border: OutlineInputBorder(
                            borderRadius: BorderRadius.circular(12),
                            borderSide: BorderSide(
                              color: sheetContext.palette.borderStrong,
                            ),
                          ),
                        ),
                      ),
                    ),
                    const SizedBox(width: 8),
                    PrimaryButton(
                      label: 'Create',
                      height: 46,
                      expanded: false,
                      onTap: () async {
                        final text = nameController.text.trim();
                        if (text.isEmpty) return;
                        await state.createCollection(
                          name: text,
                          initialBaseIds: [base.id],
                        );
                        if (!state.isFavorite(base.id)) {
                          await state.toggleFavorite(base.id);
                        }
                        nameController.clear();
                        setSheetState(() {});
                      },
                    ),
                  ],
                ),
              ],
            ),
          );
        },
      ),
    );
    nameController.dispose();
  }

  void _handleCompare(BuildContext context, AppState state) {
    final added = state.toggleCompare(base.id);
    if (!mounted) return;
    if (added && state.compareIds.length == 2) {
      Navigator.of(context).push(CompareBasesScreen.route());
      return;
    }
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(
          added
              ? 'Pinned for comparison (${state.compareIds.length}/2). '
                  'Pin one more base to compare side by side.'
              : 'Removed from comparison.',
        ),
        action: state.compareIds.length == 2
            ? SnackBarAction(
                label: 'Compare',
                onPressed: () =>
                    Navigator.of(context).push(CompareBasesScreen.route()),
              )
            : null,
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final state = StateScope.of(context);
    final palette = context.palette;
    final favorited = state.isFavorite(base.id);
    final inCompare = state.isInCompare(base.id);
    final note = state.noteFor(base.id);
    final folderCount = state.collectionsContaining(base.id).length;
    final related = state.relatedBases(base, limit: 6);
    final headerSolid = ((_scrollOffset - 220) / 140).clamp(0.0, 1.0);
    final parallax = (_scrollOffset * 0.25).clamp(-40.0, 80.0);

    final stats = <Widget>[
      if (base.rating != null)
        Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            FortiqIcon(FortiqIcons.starFilled,
                size: 12, filled: true, color: palette.gold),
            const SizedBox(width: 4),
            Text(base.rating!.toStringAsFixed(1),
                style: context.typography.statStrong),
          ],
        ),
      if (base.copies != null)
        Text(base.copiesLabel(), style: context.typography.statLabel),
      if (base.updatedText != '—')
        Text(
          base.updatedLabel?.replaceFirst('New · ', 'Updated ') ??
              base.updatedText,
          style: context.typography.statLabel,
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
        ),
    ];

    final preview = LayoutPreview(base: base, useFullSize: true);

    return AnnotatedRegion<SystemUiOverlayStyle>(
      value: SystemUiOverlayStyle.light,
      child: Scaffold(
        backgroundColor: palette.background,
        body: Stack(
          children: [
            Positioned.fill(
              child: ListView(
                controller: _scrollController,
                padding: EdgeInsets.zero,
                children: [
                  SizedBox(
                    height: 470,
                    child: ClipRect(
                      child: Stack(
                        children: [
                          Positioned.fill(
                            child: Transform.translate(
                              offset: Offset(0, parallax),
                              child: widget.heroTag == null
                                  ? preview
                                  : Hero(tag: widget.heroTag!, child: preview),
                            ),
                          ),
                          Positioned.fill(
                            child: PreviewScrim(
                              colors: [
                                palette.previewScrim55,
                                Colors.transparent,
                                Colors.transparent,
                                palette.background,
                              ],
                              stops: const [0.0, 0.20, 0.66, 1.0],
                            ),
                          ),
                          Positioned(
                            right: 20,
                            top: 396,
                            child: OverlayIconButton(
                              label: 'Zoom layout',
                              size: 36,
                              color: palette.controlBackdrop,
                              onTap: () => _openExpanded(context),
                              child: FortiqIcon(FortiqIcons.expand,
                                  size: 16, color: palette.textOnImage),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                  Padding(
                    padding: const EdgeInsets.fromLTRB(20, 0, 20, 0),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Wrap(
                          spacing: 6,
                          runSpacing: 6,
                          children: [
                            _MetaChip(label: base.hallBadge, gold: true),
                            if (base.layoutSlotLabel != null && !base.isSample)
                              _MetaChip(label: base.layoutSlotLabel!),
                            for (final c in base.categories)
                              _MetaChip(label: c),
                            if (base.layoutStyle.isNotEmpty)
                              _MetaChip(label: base.layoutStyle),
                          ],
                        ),
                        const SizedBox(height: 12),
                        Text(base.name, style: context.typography.detailTitle),
                        const SizedBox(height: 12),
                        Row(
                          children: [
                            CreatorAvatar(initial: base.creator.initial),
                            const SizedBox(width: 10),
                            Expanded(
                              child: Row(
                                children: [
                                  Flexible(
                                    child: Text(
                                      base.sourceAttribution
                                                  ?.trim()
                                                  .isNotEmpty ==
                                              true
                                          ? 'Source: ${base.sourceAttribution}'
                                          : base.creator.name.trim().isEmpty
                                              ? 'Source unavailable'
                                              : base.creator.name,
                                      style: context.typography.creatorName,
                                      maxLines: 1,
                                      overflow: TextOverflow.ellipsis,
                                    ),
                                  ),
                                  if (base.creator.verified) ...[
                                    const SizedBox(width: 5),
                                    FortiqIcon(FortiqIcons.check,
                                        size: 13,
                                        strokeWidth: 2.2,
                                        color: palette.success),
                                  ],
                                ],
                              ),
                            ),
                          ],
                        ),
                        if (stats.isNotEmpty) ...[
                          const SizedBox(height: 12),
                          Row(
                            children: [
                              for (var i = 0; i < stats.length; i++) ...[
                                if (i > 0) const _StatDivider(),
                                if (i == stats.length - 1)
                                  Flexible(child: stats[i])
                                else
                                  stats[i],
                              ],
                            ],
                          ),
                        ],
                        const SizedBox(height: 12),
                        if (base.sourcePageUrl case final sourcePage?)
                          Padding(
                            padding: const EdgeInsets.only(bottom: 10),
                            child: _SourcePageLink(url: sourcePage),
                          ),
                        if (base.verified)
                          _VerifiedLine(hall: base.hallFullName)
                        else
                          Text(
                            'Community layout · not independently verified',
                            style: context.typography.verifiedLine,
                          ),
                        const SizedBox(height: 16),
                        // Quick power-user actions strip.
                        Row(
                          children: [
                            Expanded(
                              child: _QuickActionChip(
                                icon: FortiqIcons.folderPlus,
                                label: folderCount > 0
                                    ? 'Folders ($folderCount)'
                                    : 'Folder',
                                active: folderCount > 0,
                                onTap: () => _showFolderSheet(context, state),
                              ),
                            ),
                            const SizedBox(width: 8),
                            Expanded(
                              child: _QuickActionChip(
                                icon: FortiqIcons.note,
                                label: note != null ? 'Note saved' : 'Note',
                                active: note != null,
                                onTap: () => _showNoteSheet(context, state),
                              ),
                            ),
                            const SizedBox(width: 8),
                            Expanded(
                              child: _QuickActionChip(
                                icon: FortiqIcons.compare,
                                label: inCompare ? 'Pinned' : 'Compare',
                                active: inCompare,
                                onTap: () => _handleCompare(context, state),
                              ),
                            ),
                          ],
                        ),
                        if (note != null) ...[
                          const SizedBox(height: 12),
                          FortiqPressable(
                            onTap: () => _showNoteSheet(context, state),
                            child: Container(
                              width: double.infinity,
                              padding: const EdgeInsets.all(14),
                              decoration: BoxDecoration(
                                color: palette.goldWash10,
                                borderRadius: BorderRadius.circular(12),
                                border: Border.all(
                                  color: palette.gold.withValues(alpha: 0.25),
                                ),
                              ),
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Row(
                                    children: [
                                      FortiqIcon(FortiqIcons.note,
                                          size: 13, color: palette.gold),
                                      const SizedBox(width: 6),
                                      Text(
                                        'MY NOTE',
                                        style: context.typography.countBadge
                                            .copyWith(letterSpacing: 0.8),
                                      ),
                                    ],
                                  ),
                                  const SizedBox(height: 6),
                                  Text(
                                    note,
                                    style: context.typography.cardSubtitle
                                        .copyWith(
                                      color: palette.textPrimary,
                                      height: 1.45,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          ),
                        ],
                        if (!base.isSample &&
                            base.description != null &&
                            base.description!.trim().isNotEmpty) ...[
                          const SizedBox(height: 14),
                          Container(
                            width: double.infinity,
                            padding: const EdgeInsets.all(14),
                            decoration: BoxDecoration(
                              color: palette.surface,
                              borderRadius: BorderRadius.circular(12),
                              border: Border.all(color: palette.border),
                            ),
                            child: Text(
                              base.description!.trim(),
                              style: context.typography.cardSubtitle
                                  .copyWith(height: 1.5),
                            ),
                          ),
                        ],
                        if (base.displayTags.isNotEmpty) ...[
                          const SizedBox(height: 14),
                          Wrap(
                            spacing: 6,
                            runSpacing: 6,
                            children: [
                              for (final tag in base.displayTags)
                                FortiqPressable(
                                  pressedScale: 0.94,
                                  onTap: () {
                                    state.openExploreWithQuery(
                                      tag,
                                      village: base.village == Village.unknown
                                          ? null
                                          : base.village,
                                    );
                                    Navigator.of(context).popUntil(
                                      (route) => route.isFirst,
                                    );
                                  },
                                  child: Container(
                                    padding: const EdgeInsets.symmetric(
                                      horizontal: 10,
                                      vertical: 6,
                                    ),
                                    decoration: BoxDecoration(
                                      color: palette.card,
                                      borderRadius: BorderRadius.circular(8),
                                      border: Border.all(color: palette.border),
                                    ),
                                    child: Text(
                                      '#$tag',
                                      style: context.typography.detailChip,
                                    ),
                                  ),
                                ),
                            ],
                          ),
                        ],
                        Builder(
                          builder: (context) {
                            final intelligence = state.intelligenceFor(base);
                            final showIntel =
                                intelligence.hasCuratedIntelligence ||
                                    intelligence.defensiveStrategy.provenance ==
                                        IntelligenceProvenance.creatorSupplied;
                            final th = base.hallLevel;
                            final ccData = state.clanCastleDataset;
                            final hasCcInfo = base.village == Village.home &&
                                th != null &&
                                ccData != null &&
                                ccData.compositionsFor(th).isNotEmpty;
                            if (!showIntel && !hasCcInfo) {
                              return const SizedBox.shrink();
                            }
                            return Column(
                              crossAxisAlignment: CrossAxisAlignment.stretch,
                              children: [
                                if (showIntel) ...[
                                  const SizedBox(height: 16),
                                  BaseIntelligenceSection(
                                    intelligence: intelligence,
                                  ),
                                ],
                                if (hasCcInfo) ...[
                                  SizedBox(height: showIntel ? 10 : 16),
                                  ClanCastleSection(
                                    base: base,
                                    dataset: ccData,
                                  ),
                                ],
                              ],
                            );
                          },
                        ),
                        if (related.isNotEmpty) ...[
                          const SizedBox(height: 24),
                          Text(
                            'Similar ${base.hallBadge} layouts',
                            style: context.typography.sectionTitle,
                          ),
                          const SizedBox(height: 12),
                          SizedBox(
                            height: 192,
                            child: ListView.separated(
                              scrollDirection: Axis.horizontal,
                              itemCount: related.length,
                              separatorBuilder: (_, __) =>
                                  const SizedBox(width: 10),
                              itemBuilder: (context, i) {
                                final item = related[i];
                                return _SimilarCard(
                                  base: item,
                                  onTap: () => Navigator.of(context).push(
                                    BaseDetailScreen.route(base: item),
                                  ),
                                );
                              },
                            ),
                          ),
                        ],
                        const SizedBox(height: 130),
                      ],
                    ),
                  ),
                ],
              ),
            ),
            // Floating scroll-aware top bar.
            Positioned(
              top: 0,
              left: 0,
              right: 0,
              child: ClipRect(
                child: BackdropFilter(
                  filter: ImageFilter.blur(
                    sigmaX: headerSolid * 16,
                    sigmaY: headerSolid * 16,
                  ),
                  child: Container(
                    decoration: BoxDecoration(
                      color: palette.background
                          .withValues(alpha: headerSolid * 0.88),
                      border: headerSolid > 0.6
                          ? Border(bottom: BorderSide(color: palette.border))
                          : null,
                    ),
                    child: SafeArea(
                      bottom: false,
                      child: Padding(
                        padding: const EdgeInsets.fromLTRB(20, 4, 20, 8),
                        child: Row(
                          children: [
                            OverlayIconButton(
                              label: 'Back',
                              size: 40,
                              color: palette.controlBackdrop,
                              onTap: () => Navigator.of(context).pop(),
                              child: FortiqIcon(FortiqIcons.chevronLeft,
                                  size: 20, color: palette.textOnImage),
                            ),
                            if (headerSolid > 0.4) ...[
                              const SizedBox(width: 12),
                              Expanded(
                                child: Opacity(
                                  opacity:
                                      ((headerSolid - 0.4) / 0.6).clamp(0.0, 1.0),
                                  child: Text(
                                    base.name,
                                    style: context.typography.cardTitle,
                                    maxLines: 1,
                                    overflow: TextOverflow.ellipsis,
                                  ),
                                ),
                              ),
                            ] else
                              const Spacer(),
                            const SizedBox(width: 8),
                            Builder(
                              builder: (shareContext) => OverlayIconButton(
                                label: 'Share base',
                                size: 40,
                                color: palette.controlBackdrop,
                                onTap: () =>
                                    GameActions.shareBase(shareContext, base),
                                child: FortiqIcon(FortiqIcons.share,
                                    size: 18, color: palette.textOnImage),
                              ),
                            ),
                            const SizedBox(width: 8),
                            HeartButton(
                              favorited: favorited,
                              size: 40,
                              borderRadius: 12,
                              onTap: () =>
                                  StateScope.toggleFavorite(context, base.id),
                            ),
                          ],
                        ),
                      ),
                    ),
                  ),
                ),
              ),
            ),
            // Fixed bottom action bar with animated Copy checkmark.
            Positioned(
              left: 0,
              right: 0,
              bottom: 0,
              child: Container(
                padding: const EdgeInsets.fromLTRB(20, 14, 20, 30),
                decoration: BoxDecoration(
                  gradient: LinearGradient(
                    begin: Alignment.topCenter,
                    end: Alignment.bottomCenter,
                    colors: [Colors.transparent, palette.background],
                    stops: const [0.0, 0.30],
                  ),
                ),
                child: SafeArea(
                  top: false,
                  minimum: const EdgeInsets.only(bottom: 6),
                  child: Row(
                    children: [
                      Expanded(
                        child: PrimaryButton(
                          label: 'Open in Game',
                          height: 54,
                          onTap: () => GameActions.openInGame(context, base),
                        ),
                      ),
                      const SizedBox(width: 10),
                      Semantics(
                        key: const Key('detail-copy'),
                        container: true,
                        button: true,
                        label: 'Copy base link',
                        child: FortiqPressable(
                          pressedScale: 0.92,
                          onTap: _copyLink,
                          child: AnimatedContainer(
                            duration: FortiqMotion.of(context, FortiqMotion.fast),
                            width: 54,
                            height: 54,
                            decoration: BoxDecoration(
                              color: _copied
                                  ? palette.success.withValues(alpha: 0.16)
                                  : Colors.transparent,
                              borderRadius: BorderRadius.circular(12),
                              border: Border.all(
                                color: _copied
                                    ? palette.success
                                    : palette.borderEmphasis,
                              ),
                            ),
                            child: Center(
                              child: AnimatedSwitcher(
                                duration:
                                    FortiqMotion.of(context, FortiqMotion.fast),
                                child: FortiqIcon(
                                  _copied
                                      ? FortiqIcons.check
                                      : FortiqIcons.copy,
                                  key: ValueKey<bool>(_copied),
                                  size: 19,
                                  strokeWidth: _copied ? 2.4 : 1.75,
                                  color: _copied
                                      ? palette.success
                                      : palette.textCardSubtle,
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
            ),
          ],
        ),
      ),
    );
  }
}

class _QuickActionChip extends StatelessWidget {
  const _QuickActionChip({
    required this.icon,
    required this.label,
    required this.onTap,
    this.active = false,
  });

  final List<String> icon;
  final String label;
  final VoidCallback onTap;
  final bool active;

  @override
  Widget build(BuildContext context) {
    final palette = context.palette;
    return FortiqPressable(
      pressedScale: 0.95,
      haptic: true,
      onTap: onTap,
      child: AnimatedContainer(
        duration: FortiqMotion.of(context, FortiqMotion.fast),
        height: 40,
        padding: const EdgeInsets.symmetric(horizontal: 10),
        decoration: BoxDecoration(
          color: active ? palette.goldWash12 : palette.card,
          borderRadius: BorderRadius.circular(10),
          border: Border.all(
            color: active
                ? palette.gold.withValues(alpha: 0.45)
                : palette.border,
          ),
        ),
        child: Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            FortiqIcon(
              icon,
              size: 14,
              color: active ? palette.gold : palette.textSecondary,
            ),
            const SizedBox(width: 6),
            Flexible(
              child: Text(
                label,
                style: context.typography.countBadge.copyWith(
                  fontSize: 11,
                  color: active ? palette.gold : palette.textPrimary,
                ),
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _SimilarCard extends StatelessWidget {
  const _SimilarCard({required this.base, required this.onTap});

  final BaseLayout base;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return FortiqPressable(
      onTap: onTap,
      pressedScale: 0.96,
      child: SizedBox(
        width: 152,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            SizedBox(
              height: 118,
              child: ClipRRect(
                borderRadius: BorderRadius.circular(12),
                child: Stack(
                  fit: StackFit.expand,
                  children: [
                    LayoutPreview(base: base),
                    Positioned(
                      left: 6,
                      top: 6,
                      child: HallBadge(
                        label: base.hallBadge,
                        compact: true,
                        village: base.village,
                        hallLevel: base.hallLevel,
                      ),
                    ),
                  ],
                ),
              ),
            ),
            const SizedBox(height: 6),
            Text(
              base.name,
              style: context.typography.resultName.copyWith(fontSize: 13),
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
            ),
            const SizedBox(height: 2),
            Text(
              base.categoriesLabel,
              style: context.typography.cardSubtitle.copyWith(fontSize: 11),
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
            ),
          ],
        ),
      ),
    );
  }
}

class _MetaChip extends StatelessWidget {
  const _MetaChip({required this.label, this.gold = false});

  final String label;
  final bool gold;

  @override
  Widget build(BuildContext context) {
    return Container(
      height: 22,
      padding: const EdgeInsets.symmetric(horizontal: 8),
      decoration: BoxDecoration(
        color: gold ? context.palette.goldWash12 : context.palette.card,
        borderRadius: BorderRadius.circular(6),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Text(
            label,
            style: gold
                ? context.typography.detailChipActive
                : context.typography.detailChip,
          ),
        ],
      ),
    );
  }
}

class _StatDivider extends StatelessWidget {
  const _StatDivider();

  @override
  Widget build(BuildContext context) => Padding(
        padding: const EdgeInsets.symmetric(horizontal: 10),
        child: Text('|',
            style: context.typography.statLabel
                .copyWith(color: context.palette.chipInactive)),
      );
}

class _VerifiedLine extends StatelessWidget {
  const _VerifiedLine({required this.hall});

  final String hall;

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        FortiqIcon(FortiqIcons.shieldCheck,
            size: 14, color: context.palette.success),
        const SizedBox(width: 7),
        Expanded(
          child: Text(
            'Verified for the current $hall update',
            style: context.typography.verifiedLine,
          ),
        ),
      ],
    );
  }
}

class _SourcePageLink extends StatelessWidget {
  const _SourcePageLink({required this.url});

  final String url;

  @override
  Widget build(BuildContext context) {
    return Semantics(
      key: const Key('detail-source-page'),
      container: true,
      button: true,
      label: 'Open source page',
      excludeSemantics: true,
      child: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTap: () => _open(context),
        child: Row(
          children: [
            FortiqIcon(FortiqIcons.external,
                size: 13, color: context.palette.gold),
            const SizedBox(width: 7),
            Expanded(
              child: Text(
                'View source page',
                style: context.typography.verifiedLine.copyWith(
                  color: context.palette.gold,
                  decoration: TextDecoration.underline,
                  decorationColor: context.palette.gold,
                ),
              ),
            ),
            const SizedBox(width: 8),
            FortiqIcon(FortiqIcons.chevronRight,
                size: 16, color: context.palette.gold),
          ],
        ),
      ),
    );
  }

  Future<void> _open(BuildContext context) async {
    final uri = Uri.tryParse(url);
    if (uri == null || !uri.hasScheme) return;
    await ExternalLinks.open(
      context,
      uri,
      title: 'Open the source page?',
      message: 'This opens the page this layout was published on '
          'in your browser.',
    );
  }
}
