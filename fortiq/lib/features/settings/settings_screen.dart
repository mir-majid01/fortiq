import 'package:flutter/material.dart';

import '../../app/settings/app_settings.dart';
import '../../app/state/app_state.dart';
import '../../app/theme/app_palette.dart';
import '../../app/theme/app_typography.dart';
import '../../core/icons/fortiq_icons.dart';
import '../../core/services/app_info.dart';
import '../../core/services/cache_maintenance.dart';
import '../../core/services/connectivity_probe.dart';
import '../../core/services/haptics.dart';
import '../../core/widgets/buttons.dart';
import '../../core/widgets/chips.dart';
import '../../core/widgets/state_scope.dart';
import '../../data/models/base_layout.dart';
import '../../data/models/filters.dart';
import '../../core/widgets/fortiq_motion.dart';
import '../clan_castle/clan_castle_guide_screen.dart';
import 'about_screen.dart';
import 'widgets/settings_rows.dart';

/// Settings — appearance, catalogue and sync, app behaviour and About.
///
/// Everything on this screen is backed by a real, persisted preference or a
/// real operation. Controls for services Fortiq does not have are not shown.
class SettingsScreen extends StatefulWidget {
  const SettingsScreen({super.key});

  static Route<void> route() => MaterialPageRoute<void>(
        builder: (_) => const SettingsScreen(),
      );

  @override
  State<SettingsScreen> createState() => _SettingsScreenState();
}

class _SettingsScreenState extends State<SettingsScreen> {
  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: context.palette.background,
      appBar: AppBar(
        backgroundColor: context.palette.background,
        foregroundColor: context.palette.textPrimary,
        elevation: 0,
        title: Text('Settings', style: context.typography.screenTitle),
        leading: IconButton(
          tooltip: 'Back',
          onPressed: () => Navigator.of(context).pop(),
          icon: FortiqIcon(
            FortiqIcons.chevronLeft,
            size: 20,
            color: context.palette.textPrimary,
          ),
        ),
      ),
      body: SafeArea(
        child: ListView(
          padding: const EdgeInsets.fromLTRB(0, 4, 0, 32),
          children: [
            const _AppearanceSection(),
            const SizedBox(height: 18),
            const _CatalogueSection(),
            const SizedBox(height: 18),
            const _BehaviourSection(),
            const SizedBox(height: 18),
            const _AboutSection(),
          ],
        ),
      ),
    );
  }
}

// ---------------------------------------------------------------------------
// Appearance
// ---------------------------------------------------------------------------

class _AppearanceSection extends StatelessWidget {
  const _AppearanceSection();

  @override
  Widget build(BuildContext context) {
    final state = StateScope.of(context);
    final settings = state.settings;
    final brightness = Theme.of(context).brightness;

    return SettingsSection(
      title: 'Appearance',
      description: 'These choices are remembered on this device and applied to '
          'every screen, including dialogs and the bottom navigation.',
      children: [
        SettingsCard(
          padding: const EdgeInsets.fromLTRB(16, 14, 16, 16),
          children: [
            Text('Theme', style: context.typography.cardTitle),
            const SizedBox(height: 4),
            Text(
              'Dark is the default. Light is a separate design with its own '
              'surfaces and text colours, not an inverted dark screen.',
              style: context.typography.cardSubtitle.copyWith(height: 1.45),
            ),
            const SizedBox(height: 12),
            SegmentedToggle(
              options: const ['Dark', 'Light', 'System'],
              selected: settings.themeMode.index,
              onSelect: (index) {
                Haptics.selection(state);
                state.setThemeMode(FortiqThemeMode.values[index]);
              },
            ),
            const SizedBox(height: 20),
            Text('Accent colour', style: context.typography.cardTitle),
            const SizedBox(height: 4),
            Text(
              'The accent tints buttons, badges and highlights throughout the '
              'app.',
              style: context.typography.cardSubtitle.copyWith(height: 1.45),
            ),
            const SizedBox(height: 12),
            _AccentSwatches(
              selected: settings.accent,
              brightness: brightness,
              onSelect: (accent) {
                Haptics.selection(state);
                state.setAccent(accent);
              },
            ),
            const SizedBox(height: 20),
            Text('Density', style: context.typography.cardTitle),
            const SizedBox(height: 4),
            Text(
              'Compact tightens the vertical rhythm of catalogue cards so more '
              'of them fit on screen.',
              style: context.typography.cardSubtitle.copyWith(height: 1.45),
            ),
            const SizedBox(height: 12),
            SegmentedToggle(
              options: const ['Comfortable', 'Compact'],
              selected: settings.density.index,
              onSelect: (index) {
                Haptics.selection(state);
                state.setDensity(FortiqDensity.values[index]);
              },
            ),
          ],
        ),
        const SizedBox(height: 10),
        SettingsCard(
          children: [
            SettingsRow(
              label: 'Reduce motion',
              description: 'Removes page transitions and interface animation.',
              trailing: ToggleSwitch(
                value: settings.reducedMotion,
                onChanged: (value) {
                  Haptics.selection(state);
                  state.setReducedMotion(value);
                },
              ),
            ),
          ],
        ),
      ],
    );
  }
}

class _AccentSwatches extends StatelessWidget {
  const _AccentSwatches({
    required this.selected,
    required this.brightness,
    required this.onSelect,
  });

  final AppAccent selected;
  final Brightness brightness;
  final ValueChanged<AppAccent> onSelect;

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        for (final accent in AppAccent.values) ...[
          Expanded(
            child: _AccentSwatch(
              accent: accent,
              brightness: brightness,
              selected: accent == selected,
              onTap: () => onSelect(accent),
            ),
          ),
          if (accent != AppAccent.values.last) const SizedBox(width: 10),
        ],
      ],
    );
  }
}

class _AccentSwatch extends StatelessWidget {
  const _AccentSwatch({
    required this.accent,
    required this.brightness,
    required this.selected,
    required this.onTap,
  });

  final AppAccent accent;
  final Brightness brightness;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final palette = FortiqPalette.resolve(
      brightness: brightness,
      accent: accent,
    );
    return Semantics(
      key: ValueKey('settings-accent-${accent.name}'),
      container: true,
      excludeSemantics: true,
      button: true,
      selected: selected,
      label: '${accent.label} accent',
      onTap: onTap,
      child: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTap: onTap,
        child: Column(
          children: [
            Container(
              height: 40,
              alignment: Alignment.center,
              decoration: BoxDecoration(
                color: palette.accentBase,
                borderRadius: BorderRadius.circular(10),
                border: Border.all(
                  color: selected
                      ? context.palette.textPrimary
                      : context.palette.border,
                  width: selected ? 2 : 1,
                ),
              ),
              child: selected
                  ? FortiqIcon(
                      FortiqIcons.check,
                      size: 16,
                      strokeWidth: 2.4,
                      color: palette.onAccent,
                    )
                  : const SizedBox.shrink(),
            ),
            const SizedBox(height: 6),
            Text(
              accent.label,
              style: context.typography.statLabel.copyWith(
                color: selected
                    ? context.palette.textPrimary
                    : context.palette.textSecondary,
              ),
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
            ),
          ],
        ),
      ),
    );
  }
}

// ---------------------------------------------------------------------------
// Catalogue & sync
// ---------------------------------------------------------------------------

class _CatalogueSection extends StatefulWidget {
  const _CatalogueSection();

  @override
  State<_CatalogueSection> createState() => _CatalogueSectionState();
}

class _CatalogueSectionState extends State<_CatalogueSection> {
  static const CacheMaintenanceService _cacheService =
      CacheMaintenanceService();
  static final ConnectivityProbe _connectivityProbe = ConnectivityProbe();

  CacheUsage? _usage;
  bool _measuring = true;
  bool _clearingImages = false;
  bool _clearingTemp = false;
  ConnectionStatus _connection = ConnectionStatus.unknown;

  @override
  void initState() {
    super.initState();
    _measure();
    _checkConnection();
  }

  Future<void> _checkConnection() async {
    final status = await _connectivityProbe.check();
    if (!mounted) return;
    setState(() => _connection = status);
  }

  Future<void> _measure() async {
    final usage = await _cacheService.inspect();
    if (!mounted) return;
    setState(() {
      _usage = usage;
      _measuring = false;
    });
  }

  Future<void> _refreshCatalogue() async {
    final state = StateScope.of(context);
    final messenger = ScaffoldMessenger.of(context);
    final succeeded = await state.refreshCatalogue();
    if (!mounted) return;
    messenger.showSnackBar(
      SnackBar(
        content: Text(
          succeeded
              ? 'Catalogue refreshed — ${state.bases.length} bases available.'
              : 'The catalogue could not be refreshed. The previous data is '
                  'still available.',
        ),
      ),
    );
  }

  Future<void> _clearImages() async {
    final confirmed = await _confirm(
      title: 'Clear cached images?',
      message: 'Downloaded previews will be removed and downloaded again the '
          'next time you browse. Saved bases and collections are not affected.',
      action: 'Clear images',
    );
    if (!confirmed || !mounted) return;
    setState(() => _clearingImages = true);
    final freed = await _cacheService.clearCachedImages();
    await _measure();
    if (!mounted) return;
    setState(() => _clearingImages = false);
    _toast('Freed ${_bytes(freed)} of cached previews.');
  }

  Future<void> _clearTemp() async {
    final confirmed = await _confirm(
      title: 'Clear temporary files?',
      message: 'Fortiq removes its own working files and superseded update '
          'downloads. A verified update that is ready to install is kept, and '
          'saved bases and collections are not affected.',
      action: 'Clear temporary files',
    );
    if (!confirmed || !mounted) return;
    setState(() => _clearingTemp = true);
    final keep = StateScope.of(context).updateController.downloadedApkPath;
    final freed = await _cacheService.clearTemporaryFiles(keepApkPath: keep);
    await _measure();
    if (!mounted) return;
    setState(() => _clearingTemp = false);
    _toast('Freed ${_bytes(freed)} of temporary files.');
  }

  Future<bool> _confirm({
    required String title,
    required String message,
    required String action,
  }) async {
    final result = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        backgroundColor: dialogContext.palette.card,
        title: Text(title, style: dialogContext.typography.filtersTitle),
        content: Text(
          message,
          style: dialogContext.typography.verifiedLine.copyWith(height: 1.5),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(dialogContext).pop(false),
            child: const Text('Cancel'),
          ),
          TextButton(
            onPressed: () => Navigator.of(dialogContext).pop(true),
            child: Text(action),
          ),
        ],
      ),
    );
    return result ?? false;
  }

  void _toast(String message) {
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text(message)),
    );
  }

  @override
  Widget build(BuildContext context) {
    final state = StateScope.of(context);
    final sources = state.catalogueSources;

    return SettingsSection(
      title: 'Catalogue & sync',
      description: 'Fortiq ships its rights-cleared catalogue inside the app '
          'and never downloads bases at runtime. Refreshing re-reads the '
          'bundled snapshot and rebuilds the local index.',
      children: [
        SettingsCard(
          padding: const EdgeInsets.all(16),
          children: [
            SettingsFact(
              label: 'Source',
              value: sources.isEmpty
                  ? 'Not loaded'
                  : sources.join(' · '),
            ),
            SettingsFact(
              label: 'Bases available',
              value: state.isLoaded ? '${state.bases.length}' : '—',
            ),
            SettingsFact(
              label: 'Last successful sync',
              value: _lastSyncLabel(state.lastCatalogueSync),
            ),
            SettingsFact(
              label: 'Sync status',
              value: _syncStatusLabel(state),
              valueColor: state.loadError == null ? null : context.palette.error,
            ),
            SettingsFact(
              label: 'Network',
              value: _connectionLabel(_connection),
              valueColor: _connection == ConnectionStatus.offline
                  ? context.palette.error
                  : null,
            ),
            SettingsFact(
              label: 'Preview cache',
              value: _measuring
                  ? 'Measuring…'
                  : (_usage?.imageSummary ?? 'Unavailable'),
            ),
            SettingsFact(
              label: 'Temporary files',
              value: _measuring
                  ? 'Measuring…'
                  : (_usage?.tempSummary ?? 'Unavailable'),
            ),
          ],
        ),
        if (state.isLoaded && state.bases.isNotEmpty) ...[
          const SizedBox(height: 10),
          _CatalogueBreakdownCard(state: state),
        ],
        const SizedBox(height: 10),
        PrimaryButton(
          label: state.isRefreshingCatalogue
              ? 'Refreshing…'
              : 'Refresh catalogue',
          height: 48,
          onTap: state.isRefreshingCatalogue ? null : _refreshCatalogue,
        ),
        const SizedBox(height: 10),
        SettingsCard(
          children: [
            SettingsActionRow(
              semanticKey: const Key('settings-clear-images'),
              label: 'Clear cached images',
              description: 'Removes downloaded previews so they are fetched '
                  'again on demand.',
              icon: FortiqIcons.image,
              onTap: _clearingImages ? () {} : _clearImages,
            ),
            const SettingsDivider(),
            SettingsActionRow(
              semanticKey: const Key('settings-clear-temp'),
              label: 'Clear temporary files',
              description: 'Removes Fortiq’s working files and superseded '
                  'update downloads.',
              icon: FortiqIcons.trash,
              onTap: _clearingTemp ? () {} : _clearTemp,
            ),
            const SettingsDivider(),
            SettingsActionRow(
              semanticKey: const Key('settings-clear-history'),
              label: 'Clear recently viewed',
              description: 'Clears your local browsing history and recent '
                  'searches without affecting saved bases.',
              icon: FortiqIcons.clock,
              onTap: () async {
                await state.clearRecentlyViewed();
                await state.clearRecentSearches();
                if (mounted) _toast('Browsing history cleared.');
              },
            ),
          ],
        ),
      ],
    );
  }

  static String _lastSyncLabel(DateTime? value) {
    if (value == null) return 'Not recorded yet';
    final local = value.toLocal();
    final month = local.month.toString().padLeft(2, '0');
    final day = local.day.toString().padLeft(2, '0');
    final hour = local.hour.toString().padLeft(2, '0');
    final minute = local.minute.toString().padLeft(2, '0');
    return '${local.year}-$month-$day $hour:$minute';
  }

  static String _syncStatusLabel(AppState state) {
    if (state.isRefreshingCatalogue) return 'Refreshing…';
    if (state.loadError != null) return 'Failed — ${state.loadError}';
    if (state.isLoaded) return 'Up to date';
    return 'Not loaded yet';
  }

  static String _connectionLabel(ConnectionStatus status) => switch (status) {
        ConnectionStatus.online => 'Online',
        ConnectionStatus.offline => 'Offline — cached data only',
        ConnectionStatus.unknown => 'Unknown',
      };
}

// ---------------------------------------------------------------------------
// App behaviour
// ---------------------------------------------------------------------------

class _BehaviourSection extends StatelessWidget {
  const _BehaviourSection();

  Future<void> _chooseSort(BuildContext context, AppState state) async {
    final choice = await _chooseOption<BaseSort>(
      context: context,
      title: 'Default Explore sorting',
      options: BaseSort.values,
      selected: state.settings.defaultExploreSort,
      label: (sort) => sort.label,
      description: (sort) => sort.description,
    );
    if (choice != null) await state.setDefaultExploreSort(choice);
  }

  Future<void> _chooseVillage(BuildContext context, AppState state) async {
    const options = [Village.home, Village.builder];
    final choice = await _chooseOption<Village>(
      context: context,
      title: 'Default village',
      options: options,
      selected: state.settings.defaultVillage,
      label: (village) => village.label,
      description: (village) => switch (village) {
        Village.home => 'Home Village layouts are selected when Fortiq opens.',
        Village.builder => 'Builder Base layouts are selected when Fortiq opens.',
        Village.unknown => '',
      },
    );
    if (choice != null) await state.setDefaultVillage(choice);
  }

  @override
  Widget build(BuildContext context) {
    final state = StateScope.of(context);
    final settings = state.settings;

    return SettingsSection(
      title: 'App behaviour',
      description: 'These preferences change how Fortiq behaves on this '
          'device. All of them are saved immediately.',
      children: [
        SettingsCard(
          children: [
            SettingsRow(
              label: 'Haptics',
              description: 'Vibration feedback on taps and selections.',
              trailing: ToggleSwitch(
                value: settings.hapticsEnabled,
                onChanged: (value) {
                  Haptics.selection(state);
                  state.setHapticsEnabled(value);
                },
              ),
            ),
            const SettingsDivider(),
            SettingsRow(
              label: 'Confirm before opening external links',
              description: 'Shows the destination before Fortiq leaves the app.',
              trailing: ToggleSwitch(
                value: settings.confirmExternalLinks,
                onChanged: (value) {
                  Haptics.selection(state);
                  state.setConfirmExternalLinks(value);
                },
              ),
            ),
          ],
        ),
        const SizedBox(height: 10),
        SettingsCard(
          padding: const EdgeInsets.fromLTRB(16, 14, 16, 16),
          children: [
            Text('Preview image quality', style: context.typography.cardTitle),
            const SizedBox(height: 4),
            Text(
              'Reduced always loads the smaller rendition to save mobile data. '
              'Full quality always loads the original preview.',
              style: context.typography.cardSubtitle.copyWith(height: 1.45),
            ),
            const SizedBox(height: 12),
            SegmentedToggle(
              options: const ['Automatic', 'Reduced', 'Full'],
              selected: settings.imageLoading.index,
              onSelect: (index) {
                Haptics.selection(state);
                state.setImageLoading(ImageLoadingMode.values[index]);
              },
            ),
          ],
        ),
        const SizedBox(height: 10),
        SettingsCard(
          children: [
            SettingsValueRow(
              semanticKey: const Key('settings-default-sort'),
              label: 'Default Explore sorting',
              value: settings.defaultExploreSort.label,
              onTap: () => _chooseSort(context, state),
            ),
            const SettingsDivider(),
            SettingsValueRow(
              semanticKey: const Key('settings-default-village'),
              label: 'Default village',
              value: settings.defaultVillage.label,
              onTap: () => _chooseVillage(context, state),
            ),
          ],
        ),
        const SizedBox(height: 10),
        GhostButton(
          label: 'Restore defaults',
          height: 48,
          onTap: () async {
            await state.restoreDefaultSettings();
            if (!context.mounted) return;
            ScaffoldMessenger.of(context).showSnackBar(
              const SnackBar(content: Text('Settings restored to defaults.')),
            );
          },
        ),
      ],
    );
  }
}

/// Shows a themed bottom sheet and returns the chosen option.
Future<T?> _chooseOption<T>({
  required BuildContext context,
  required String title,
  required List<T> options,
  required T selected,
  required String Function(T) label,
  required String Function(T) description,
}) {
  return showModalBottomSheet<T>(
    context: context,
    backgroundColor: context.palette.surface,
    barrierColor: context.palette.scrim,
    shape: const RoundedRectangleBorder(
      borderRadius: BorderRadius.vertical(top: Radius.circular(18)),
    ),
    builder: (sheetContext) => SafeArea(
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(20, 18, 20, 6),
            child: Text(title, style: sheetContext.typography.filtersTitle),
          ),
          for (final option in options)
            ListTile(
              key: ValueKey('settings-option-$option'),
              title: Text(
                label(option),
                style: sheetContext.typography.cardTitle.copyWith(
                  color: option == selected
                      ? sheetContext.palette.gold
                      : sheetContext.palette.textPrimary,
                ),
              ),
              subtitle: Text(
                description(option),
                style: sheetContext.typography.cardSubtitle,
              ),
              trailing: option == selected
                  ? FortiqIcon(
                      FortiqIcons.check,
                      size: 16,
                      strokeWidth: 2.2,
                      color: sheetContext.palette.gold,
                    )
                  : null,
              onTap: () => Navigator.of(sheetContext).pop(option),
            ),
          const SizedBox(height: 8),
        ],
      ),
    ),
  );
}

// ---------------------------------------------------------------------------
// About
// ---------------------------------------------------------------------------

class _AboutSection extends StatefulWidget {
  const _AboutSection();

  @override
  State<_AboutSection> createState() => _AboutSectionState();
}

class _AboutSectionState extends State<_AboutSection> {
  AppInfo? _appInfo;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    try {
      final info = await AppInfo.load();
      if (mounted) setState(() => _appInfo = info);
    } catch (_) {
      // The row falls back to "Version unavailable".
    }
  }

  @override
  Widget build(BuildContext context) {
    return SettingsSection(
      title: 'About Fortiq',
      description: 'Version, developer credit and the full attribution record.',
      children: [
        SettingsCard(
          children: [
            SettingsRow(
              label: 'Version',
              trailing: Text(
                _appInfo?.displayVersion ?? 'Unavailable',
                style: context.typography.cardSubtitle.copyWith(
                  color: context.palette.gold,
                  fontWeight: FontWeight.w600,
                ),
              ),
            ),
            const SettingsDivider(),
            SettingsRow(
              label: 'Developer',
              trailing: Text(
                fortiqDeveloperHandle,
                style: context.typography.cardSubtitle.copyWith(
                  color: context.palette.gold,
                  fontWeight: FontWeight.w600,
                ),
              ),
            ),
            const SettingsDivider(),
            SettingsActionRow(
              semanticKey: const Key('settings-about'),
              label: 'Credits & legal notices',
              description: 'Catalogue sources, open-source packages, licences '
                  'and the unofficial-content disclosure.',
              icon: FortiqIcons.info,
              onTap: () => Navigator.of(context).push(AboutScreen.route()),
            ),
          ],
        ),
      ],
    );
  }
}

/// Formats a byte count for the cache messages.
String _bytes(int value) {
  if (value >= 1024 * 1024) {
    return '${(value / (1024 * 1024)).toStringAsFixed(1)} MB';
  }
  if (value >= 1024) return '${(value / 1024).toStringAsFixed(1)} KB';
  return '$value B';
}

class _CatalogueBreakdownCard extends StatelessWidget {
  const _CatalogueBreakdownCard({required this.state});

  final AppState state;

  @override
  Widget build(BuildContext context) {
    final palette = context.palette;
    final home = state.villageCount(Village.home);
    final builder = state.villageCount(Village.builder);
    final total = (home + builder).clamp(1, 1 << 30);
    final reviewed = state.curatedIntelligenceCount;
    final imported = state.importedCount;
    final breakdown = state.hallBreakdown(Village.home);
    final topHalls = breakdown.entries.toList()
      ..sort((a, b) => b.key.compareTo(a.key));
    final maxHallCount = topHalls.isEmpty
        ? 1
        : topHalls.map((e) => e.value).reduce((a, b) => a > b ? a : b).clamp(1, 1 << 30);

    return SettingsCard(
      padding: const EdgeInsets.all(16),
      children: [
        Text('Catalogue breakdown', style: context.typography.cardTitle),
        const SizedBox(height: 10),
        Row(
          children: [
            _MiniStat(label: 'Home', value: '$home', accent: true),
            const SizedBox(width: 8),
            _MiniStat(label: 'Builder', value: '$builder'),
            const SizedBox(width: 8),
            _MiniStat(label: 'Reviewed', value: '$reviewed'),
            if (imported > 0) ...[
              const SizedBox(width: 8),
              _MiniStat(label: 'Imported', value: '$imported'),
            ],
          ],
        ),
        const SizedBox(height: 12),
        ClipRRect(
          borderRadius: BorderRadius.circular(4),
          child: SizedBox(
            height: 6,
            child: Row(
              children: [
                if (home > 0)
                  Expanded(
                    flex: home,
                    child: ColoredBox(color: palette.gold),
                  ),
                if (builder > 0)
                  Expanded(
                    flex: builder,
                    child: ColoredBox(color: palette.success),
                  ),
              ],
            ),
          ),
        ),
        const SizedBox(height: 6),
        Text(
          '${((home / total) * 100).round()}% Home Village · '
          '${((builder / total) * 100).round()}% Builder Base',
          style: context.typography.cardSubtitle.copyWith(fontSize: 11),
        ),
        if (topHalls.isNotEmpty) ...[
          const SizedBox(height: 12),
          for (final entry in topHalls.take(6))
            Padding(
              padding: const EdgeInsets.only(bottom: 5),
              child: Row(
                children: [
                  SizedBox(
                    width: 42,
                    child: Text(
                      'TH ${entry.key}',
                      style: context.typography.countBadge.copyWith(
                        color: palette.textSecondary,
                      ),
                    ),
                  ),
                  Expanded(
                    child: ClipRRect(
                      borderRadius: BorderRadius.circular(3),
                      child: TweenAnimationBuilder<double>(
                        tween: Tween<double>(
                          begin: 0,
                          end: entry.value / maxHallCount,
                        ),
                        duration:
                            FortiqMotion.of(context, FortiqMotion.emphasized),
                        curve: FortiqMotion.easeOut,
                        builder: (context, value, _) => LinearProgressIndicator(
                          value: value,
                          minHeight: 5,
                          color: palette.gold,
                          backgroundColor: palette.surface,
                        ),
                      ),
                    ),
                  ),
                  const SizedBox(width: 8),
                  SizedBox(
                    width: 34,
                    child: Text(
                      '${entry.value}',
                      textAlign: TextAlign.right,
                      style: context.typography.countBadge.copyWith(
                        color: palette.textPrimary,
                      ),
                    ),
                  ),
                ],
              ),
            ),
        ],
        if (state.clanCastleDataset != null) ...[
          const SizedBox(height: 8),
          const SettingsDivider(),
          SettingsActionRow(
            semanticKey: const Key('settings-cc-guide'),
            label: 'Clan Castle reference guide',
            description: 'Verified levels, capacities, and defensive presets '
                'for TH1–TH19.',
            icon: FortiqIcons.castle,
            onTap: () => Navigator.of(context).push(
              ClanCastleGuideScreen.route(initialTownHall: state.hallLevel),
            ),
          ),
        ],
      ],
    );
  }
}

class _MiniStat extends StatelessWidget {
  const _MiniStat({
    required this.label,
    required this.value,
    this.accent = false,
  });

  final String label;
  final String value;
  final bool accent;

  @override
  Widget build(BuildContext context) {
    return Expanded(
      child: Container(
        padding: const EdgeInsets.symmetric(vertical: 8, horizontal: 6),
        decoration: BoxDecoration(
          color: accent
              ? context.palette.goldWash10
              : context.palette.surface,
          borderRadius: BorderRadius.circular(10),
          border: Border.all(
            color: accent
                ? context.palette.gold.withValues(alpha: 0.25)
                : context.palette.border,
          ),
        ),
        child: Column(
          children: [
            Text(
              value,
              style: context.typography.statStrong.copyWith(
                color: accent
                    ? context.palette.gold
                    : context.palette.textPrimary,
              ),
            ),
            const SizedBox(height: 2),
            Text(
              label,
              style: context.typography.cardSubtitle.copyWith(fontSize: 10),
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
            ),
          ],
        ),
      ),
    );
  }
}

