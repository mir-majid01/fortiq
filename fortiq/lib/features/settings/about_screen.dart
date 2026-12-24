import 'dart:convert';

import 'package:flutter/material.dart';

import '../../app/theme/app_palette.dart';
import '../../app/theme/app_typography.dart';
import '../../core/icons/fortiq_emblem.dart';
import '../../core/icons/fortiq_icons.dart';
import '../../core/services/app_info.dart';
import '../../core/services/external_links.dart';
import '../../core/widgets/buttons.dart';
import '../../data/models/catalogue_rights.dart';
import 'widgets/settings_rows.dart';

/// The developer who ships Fortiq.
const String fortiqDeveloperHandle = 'mir-majid01';

/// The developer's GitHub profile.
const String fortiqDeveloperProfileUrl =
    'https://github.com/mir-majid01';

/// The public source repository for Fortiq.
const String fortiqRepositoryUrl = 'https://github.com/mir-majid01/fortiq';

/// The issue tracker for Fortiq, where incorrect listings can be reported.
const String fortiqIssueTrackerUrl =
    'https://github.com/mir-majid01/fortiq/issues';

/// Open-source packages Fortiq is built on, with their licences.
const List<(String, String)> fortiqOpenSourcePackages = [
  ('Flutter', 'BSD-3-Clause'),
  ('cached_network_image', 'MIT'),
  ('flutter_cache_manager', 'MIT'),
  ('dio', 'MIT'),
  ('package_info_plus', 'BSD-3-Clause'),
  ('path_provider', 'BSD-3-Clause'),
  ('share_plus', 'BSD-3-Clause'),
  ('shared_preferences', 'BSD-3-Clause'),
  ('url_launcher', 'BSD-3-Clause'),
  ('flutter_markdown', 'BSD-3-Clause'),
  ('image_picker', 'BSD-3-Clause'),
  ('crypto', 'BSD-3-Clause'),
  ('image (dev)', 'MIT'),
  ('flutter_lints (dev)', 'BSD-3-Clause'),
];

/// About Fortiq — identity, developer credit, credits and legal notices.
class AboutScreen extends StatefulWidget {
  const AboutScreen({super.key});

  static Route<void> route() => MaterialPageRoute<void>(
        builder: (_) => const AboutScreen(),
      );

  @override
  State<AboutScreen> createState() => _AboutScreenState();
}

class _AboutScreenState extends State<AboutScreen> {
  AppInfo? _appInfo;
  CatalogueRightsManifest? _rights;
  String? _rightsError;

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
      // The About card falls back to "Version unavailable".
    }
    try {
      final raw = await DefaultAssetBundle.of(context)
          .loadString('assets/data/catalogue_rights.json');
      final decoded = jsonDecode(raw);
      if (decoded is! Map) {
        throw const FormatException('The attribution record is malformed.');
      }
      final manifest = CatalogueRightsManifest.fromJson(
        Map<String, Object?>.from(decoded),
      );
      if (!mounted) return;
      setState(() => _rights = manifest);
    } catch (_) {
      if (mounted) {
        setState(() => _rightsError = 'The attribution record could not be read.');
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: context.palette.background,
      appBar: AppBar(
        backgroundColor: context.palette.background,
        foregroundColor: context.palette.textPrimary,
        elevation: 0,
        title: Text('About Fortiq', style: context.typography.screenTitle),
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
          padding: const EdgeInsets.fromLTRB(0, 8, 0, 32),
          children: [
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 20),
              child: _IdentityCard(appInfo: _appInfo),
            ),
            const SizedBox(height: 16),
            _DeveloperCard(),
            const SizedBox(height: 16),
            _CreditsCard(rights: _rights, error: _rightsError),
            const SizedBox(height: 16),
            _LegalCard(rights: _rights),
          ],
        ),
      ),
    );
  }
}

class _IdentityCard extends StatelessWidget {
  const _IdentityCard({required this.appInfo});

  final AppInfo? appInfo;

  @override
  Widget build(BuildContext context) {
    final version = appInfo?.displayVersion ?? 'Version unavailable';
    return SettingsCard(
      padding: const EdgeInsets.all(16),
      children: [
        Row(
          crossAxisAlignment: CrossAxisAlignment.center,
          children: [
            const FortiqEmblem(width: 34, height: 42),
            const SizedBox(width: 14),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text('Fortiq', style: context.typography.featuredTitle),
                  const SizedBox(height: 4),
                  Text(
                    'Version $version',
                    style: context.typography.cardSubtitle,
                  ),
                ],
              ),
            ),
          ],
        ),
        const SizedBox(height: 14),
        Text(
          'A fast, rights-cleared catalogue of Clash of Clans base layouts, '
          'with defensive intelligence and Clan Castle information that says '
          'where its evidence comes from.',
          style: context.typography.cardSubtitle.copyWith(height: 1.5),
        ),
      ],
    );
  }
}

class _DeveloperCard extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    return SettingsSection(
      title: 'Developer',
      description: 'Fortiq is built and maintained by one person.',
      children: [
        SettingsCard(
          children: [
            SettingsRow(
              label: fortiqDeveloperHandle,
              description: 'Developer and maintainer of Fortiq.',
              trailing: const SizedBox.shrink(),
            ),
            const SettingsDivider(),
            SettingsRow(
              label: 'GitHub profile',
              description: fortiqDeveloperProfileUrl,
              trailing: const SizedBox.shrink(),
            ),
            const SettingsDivider(),
            SettingsRow(
              label: 'Source repository',
              description: fortiqRepositoryUrl,
              trailing: const SizedBox.shrink(),
            ),
            const SettingsDivider(),
            SettingsRow(
              label: 'Report an issue',
              description: fortiqIssueTrackerUrl,
              trailing: const SizedBox.shrink(),
            ),
          ],
        ),
        const SizedBox(height: 10),
        PrimaryButton(
          label: 'View GitHub profile',
          height: 48,
          onTap: () => ExternalLinks.open(
            context,
            Uri.parse(fortiqDeveloperProfileUrl),
            title: 'Open GitHub profile?',
            message: 'This opens the GitHub profile for '
                '$fortiqDeveloperHandle in your browser.',
          ),
        ),
        const SizedBox(height: 10),
        GhostButton(
          label: 'View source repository',
          height: 48,
          onTap: () => ExternalLinks.open(
            context,
            Uri.parse(fortiqRepositoryUrl),
            title: 'Open source repository?',
            message: 'This opens the public Fortiq repository '
                'on github.com in your browser.',
          ),
        ),
        const SizedBox(height: 10),
        GhostButton(
          label: 'Report an issue',
          height: 48,
          onTap: () => ExternalLinks.open(
            context,
            Uri.parse(fortiqIssueTrackerUrl),
            title: 'Open the issue tracker?',
            message: 'This opens the Fortiq issue tracker on github.com, where '
                'you can report an incorrect listing or a problem.',
          ),
        ),
      ],
    );
  }
}

class _CreditsCard extends StatelessWidget {
  const _CreditsCard({required this.rights, required this.error});

  final CatalogueRightsManifest? rights;
  final String? error;

  @override
  Widget build(BuildContext context) {
    return SettingsSection(
      title: 'Credits & acknowledgements',
      description: 'Fortiq republishes other people’s work and says whose '
          'it is. Upstream creators keep the credit for their bases.',
      children: [
        SettingsCard(
          children: [
            if (error != null)
              Padding(
                padding: const EdgeInsets.symmetric(vertical: 14),
                child: Text(
                  error!,
                  style: context.typography.cardSubtitle
                      .copyWith(color: context.palette.error),
                ),
              )
            else if (rights == null)
              const Padding(
                padding: EdgeInsets.symmetric(vertical: 16),
                child: Center(child: CircularProgressIndicator()),
              )
            else
              for (final source in rights!.sources) ...[
                _SourceAttribution(source: source),
                if (source != rights!.sources.last) const SettingsDivider(),
              ],
          ],
        ),
        const SizedBox(height: 12),
        Text(
          'Open-source packages',
          style: context.typography.cardTitle,
        ),
        const SizedBox(height: 8),
        SettingsCard(
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 6),
          children: [
            for (final package in fortiqOpenSourcePackages)
              Padding(
                padding: const EdgeInsets.symmetric(vertical: 5),
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Expanded(
                      child: Text(
                        package.$1,
                        style: context.typography.cardSubtitle,
                      ),
                    ),
                    const SizedBox(width: 12),
                    Text(
                      package.$2,
                      style: context.typography.statLabel,
                    ),
                  ],
                ),
              ),
          ],
        ),
        const SizedBox(height: 10),
        Text(
          'Full licence texts for every upstream catalogue and package are '
          'shipped with the source repository.',
          style: context.typography.cardTime.copyWith(height: 1.45),
        ),
        const SizedBox(height: 16),
        Text(
          'Game icons',
          style: context.typography.cardTitle,
        ),
        const SizedBox(height: 6),
        SettingsCard(
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
          children: [
            Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text('ClashKingAssets', style: context.typography.cardTitle),
                const SizedBox(height: 4),
                Text(
                  'https://assets.clashk.ing/',
                  style: context.typography.cardTime,
                ),
                const SizedBox(height: 6),
                Text(
                  'Town Hall, Builder Hall, troop, and hero icons are '
                  'hotlinked from ClashKingAssets. Game artwork remains the '
                  'property of Supercell under its Fan Content Policy.',
                  style: context.typography.cardSubtitle.copyWith(height: 1.45),
                ),
              ],
            ),
          ],
        ),
        if (rights != null && rights!.datasetSources.isNotEmpty) ...[
          const SizedBox(height: 16),
          Text(
            'Fortiq datasets',
            style: context.typography.cardTitle,
          ),
          const SizedBox(height: 6),
          Text(
            'Base Intelligence and Defending Clan Castle are Fortiq’s own '
            'reviewed datasets. They are separate from the upstream catalogue '
            'and are never overwritten by a catalogue refresh.',
            style: context.typography.cardSubtitle.copyWith(height: 1.45),
          ),
          const SizedBox(height: 10),
          SettingsCard(
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 6),
            children: [
              for (final source in rights!.datasetSources)
                Padding(
                  padding: const EdgeInsets.symmetric(vertical: 10),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(source.name, style: context.typography.cardTitle),
                      const SizedBox(height: 4),
                      Text(
                        source.upstreamUrl,
                        style: context.typography.cardTime,
                      ),
                      const SizedBox(height: 6),
                      Text(
                        source.licenseNotice,
                        style: context.typography.cardSubtitle
                            .copyWith(height: 1.45),
                      ),
                    ],
                  ),
                ),
            ],
          ),
        ],
      ],
    );
  }
}

class _SourceAttribution extends StatelessWidget {
  const _SourceAttribution({required this.source});

  final CatalogueSourceRights source;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 14),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(source.name, style: context.typography.cardTitle),
          const SizedBox(height: 5),
          Text(
            'Licence: ${source.license}',
            style: context.typography.cardSubtitle,
          ),
          const SizedBox(height: 3),
          Text(
            source.upstreamUrl,
            style: context.typography.cardTime,
          ),
          const SizedBox(height: 8),
          Text(
            source.evidence,
            style: context.typography.cardSubtitle.copyWith(height: 1.45),
          ),
        ],
      ),
    );
  }
}

class _LegalCard extends StatelessWidget {
  const _LegalCard({required this.rights});

  final CatalogueRightsManifest? rights;

  @override
  Widget build(BuildContext context) {
    final disclosure = rights?.unofficialDisclosure ??
        'Fortiq is an unofficial fan-made application and is not affiliated '
            'with, sponsored by, or endorsed by Supercell Oy, Clash of Clans, '
            'or any third-party catalogue source.';
    return SettingsSection(
      title: 'Legal & third-party notices',
      description: 'Fortiq is a fan project. It does not claim any of the '
          'game’s content.',
      children: [
        SettingsCard(
          padding: const EdgeInsets.all(16),
          children: [
            Text(
              'Not endorsed by Supercell',
              style: context.typography.cardTitle,
            ),
            const SizedBox(height: 6),
            Text(
              disclosure,
              style: context.typography.cardSubtitle.copyWith(height: 1.5),
            ),
            const SizedBox(height: 14),
            Text(
              'Third-party content',
              style: context.typography.cardTitle,
            ),
            const SizedBox(height: 6),
            Text(
              'Clash of Clans is a trademark of Supercell Oy. Base designs, '
              'preview images, names and descriptions belong to their '
              'creators. Fortiq does not bundle preview images: it displays '
              'them from the original public URLs and always links back to '
              'the official layout link.',
              style: context.typography.cardSubtitle.copyWith(height: 1.5),
            ),
            const SizedBox(height: 14),
            Text(
              'Upstream licence',
              style: context.typography.cardTitle,
            ),
            const SizedBox(height: 6),
            Text(
              'The bundled catalogue is derived from the MIT-licensed '
              'nschmeller/clash-bases export. The MIT licence covers that '
              'repository; third-party site terms may still apply to the '
              'designs and images themselves.',
              style: context.typography.cardSubtitle.copyWith(height: 1.5),
            ),
          ],
        ),
      ],
    );
  }
}
