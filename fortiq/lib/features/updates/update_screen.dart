import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_markdown/flutter_markdown.dart';
import 'package:url_launcher/url_launcher.dart';

import '../../app/theme/app_palette.dart';
import '../../app/theme/app_typography.dart';
import '../../core/icons/fortiq_icons.dart';
import '../../core/widgets/buttons.dart';
import 'controllers/update_controller.dart';
import 'models/update_info.dart';

class UpdateScreen extends StatelessWidget {
  const UpdateScreen({super.key, required this.controller});

  final UpdateController controller;

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: controller,
      builder: (context, _) => Scaffold(
        backgroundColor: context.palette.background,
        appBar: AppBar(
          backgroundColor: context.palette.background,
          foregroundColor: context.palette.textPrimary,
          elevation: 0,
          title: Text('App updates', style: context.typography.screenTitle),
          leading: IconButton(
            tooltip: 'Back',
            onPressed: () => Navigator.of(context).pop(),
            icon:  FortiqIcon(FortiqIcons.chevronLeft,
                size: 20, color: context.palette.textPrimary),
          ),
        ),
        body: SafeArea(
          child: ListView(
            padding: const EdgeInsets.fromLTRB(20, 8, 20, 32),
            children: [
              _CurrentVersionCard(controller: controller),
              const SizedBox(height: 16),
              _StatusCard(controller: controller),
              if (controller.latestUpdate case final update?) ...[
                const SizedBox(height: 16),
                _ReleaseCard(update: update, controller: controller),
                const SizedBox(height: 16),
                Card(
                  color: context.palette.card,
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(14),
                    side: BorderSide(color: context.palette.border),
                  ),
                  child: Padding(
                    padding: const EdgeInsets.all(16),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text('Patch notes', style: context.typography.sectionTitle),
                        const SizedBox(height: 12),
                        MarkdownBody(
                          data: update.notes.trim().isEmpty
                              ? 'No patch notes were provided.'
                              : update.notes,
                          styleSheet: MarkdownStyleSheet(
                            p: context.typography.cardSubtitle.copyWith(height: 1.5),
                            h1: context.typography.sectionTitle,
                            h2: context.typography.sectionTitle,
                            h3: context.typography.cardTitle,
                            listBullet: context.typography.cardSubtitle,
                            code: context.typography.statLabel,
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ],
              const SizedBox(height: 20),
              _Actions(controller: controller),
            ],
          ),
        ),
      ),
    );
  }
}

class _CurrentVersionCard extends StatelessWidget {
  const _CurrentVersionCard({required this.controller});

  final UpdateController controller;

  @override
  Widget build(BuildContext context) {
    final version = controller.installedVersion ?? 'Unknown';
    final build = controller.installedBuild;
    return Card(
      color: context.palette.surface,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(14),
        side: BorderSide(color: context.palette.border),
      ),
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Row(
          children: [
            FortiqIcon(FortiqIcons.update, size: 24, color: context.palette.gold),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text('Installed version', style: context.typography.statLabel),
                  const SizedBox(height: 4),
                  Text('Fortiq $version${build == null ? '' : ' ($build)'}',
                      style: context.typography.cardTitle),
                  if (controller.lastChecked case final checked?) ...[
                    const SizedBox(height: 4),
                    Text('Last checked ${_date(checked)}',
                        style: context.typography.cardTime),
                  ],
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _StatusCard extends StatelessWidget {
  const _StatusCard({required this.controller});

  final UpdateController controller;

  @override
  Widget build(BuildContext context) {
    final controller = this.controller;
    final progress = controller.progress;
    return Card(
      color: context.palette.card,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(14),
        side: BorderSide(color: context.palette.border),
      ),
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(_title(controller.status), style: context.typography.sectionTitle),
            const SizedBox(height: 6),
            Text(_message(controller.status, controller.supportsApk),
                style: context.typography.cardSubtitle.copyWith(height: 1.5)),
            if (controller.status == UpdateStatus.downloading ||
                controller.status == UpdateStatus.verifying) ...[
              const SizedBox(height: 14),
              ClipRRect(
                borderRadius: BorderRadius.circular(4),
                child: LinearProgressIndicator(
                  value: controller.status == UpdateStatus.verifying
                      ? null
                      : progress?.fraction,
                  minHeight: 6,
                  color: context.palette.gold,
                  backgroundColor: context.palette.border,
                ),
              ),
              const SizedBox(height: 8),
              Text(
                progress == null
                    ? 'Preparing download…'
                    : '${_bytes(progress.receivedBytes)} / '
                        '${_bytes(progress.totalBytes)} · '
                        '${_speed(progress.bytesPerSecond)}'
                        '${progress.eta == null ? '' : ' · ETA ${_duration(progress.eta!)}'}',
                style: context.typography.statLabel,
              ),
            ],
            if (controller.error case final error?) ...[
              const SizedBox(height: 10),
              Text(error.message,
                  style: context.typography.cardSubtitle
                      .copyWith(color: context.palette.error)),
            ],
          ],
        ),
      ),
    );
  }

  static String _title(UpdateStatus status) => switch (status) {
        UpdateStatus.idle => 'Ready to check',
        UpdateStatus.checking => 'Checking for updates',
        UpdateStatus.upToDate => 'You’re up to date',
        UpdateStatus.available => 'Update available',
        UpdateStatus.downloading => 'Downloading update',
        UpdateStatus.verifying => 'Verifying checksum',
        UpdateStatus.ready => 'Ready to install',
        UpdateStatus.handingOff => 'Opening installer',
        UpdateStatus.handedOff => 'Installer opened',
        UpdateStatus.error => 'Update needs attention',
      };

  static String _message(UpdateStatus status, bool supportsApk) =>
      switch (status) {
        UpdateStatus.idle =>
          'Check GitHub for the latest stable Fortiq release.',
        UpdateStatus.checking => 'Contacting GitHub Releases…',
        UpdateStatus.upToDate => 'No newer stable release is available.',
        UpdateStatus.available =>
          'A newer verified release is ready to download.',
        UpdateStatus.downloading =>
          'Download speed and remaining time are shown below.',
        UpdateStatus.verifying =>
          'Checking byte count and SHA-256 before install.',
        UpdateStatus.ready =>
          'The APK passed byte-count and checksum verification.',
        UpdateStatus.handingOff =>
          'Handing the verified APK to Android’s installer.',
        UpdateStatus.handedOff =>
          'Fortiq does not detect installation completion. Finish in the system installer.',
        UpdateStatus.error => supportsApk
            ? 'Use Retry or open the release page for recovery.'
            : 'Updates are managed by the App Store on iOS.',
      };
}

class _ReleaseCard extends StatefulWidget {
  const _ReleaseCard({required this.update, required this.controller});

  final UpdateInfo update;
  final UpdateController controller;

  @override
  State<_ReleaseCard> createState() => _ReleaseCardState();
}

class _ReleaseCardState extends State<_ReleaseCard> {
  bool _showOtherBuilds = false;

  @override
  Widget build(BuildContext context) {
    final update = widget.update;
    final palette = context.palette;
    final selected = widget.controller.selectedAsset;
    final otherOptions = update.apkOptions
        .where((option) => option.name != update.apkName)
        .toList(growable: false);
    final isMatchedForDevice = selected != null && selected.isRecommended;
    final deviceLabel = selected?.label ?? update.apkName;

    return Card(
      color: palette.surface,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(14),
        side: BorderSide(color: palette.border),
      ),
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            SizedBox(
              width: double.infinity,
              child: Wrap(
                alignment: WrapAlignment.spaceBetween,
                crossAxisAlignment: WrapCrossAlignment.center,
                spacing: 12,
                runSpacing: 2,
                children: [
                  Text('Latest release', style: context.typography.statLabel),
                  Text(
                    _date(update.publishedAt),
                    style: context.typography.cardTime,
                  ),
                ],
              ),
            ),
            const SizedBox(height: 4),
            Text('Fortiq ${update.versionName}',
                style: context.typography.cardTitle),
            const SizedBox(height: 12),
            // Highlighted single build card tailored to this device.
            Container(
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(
                color: palette.goldWash10,
                borderRadius: BorderRadius.circular(12),
                border: Border.all(
                  color: palette.gold.withValues(alpha: 0.35),
                ),
              ),
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Container(
                    width: 34,
                    height: 34,
                    decoration: BoxDecoration(
                      color: palette.goldWash12,
                      borderRadius: BorderRadius.circular(9),
                    ),
                    child: Center(
                      child: FortiqIcon(
                        FortiqIcons.check,
                        size: 16,
                        color: palette.gold,
                        strokeWidth: 2.2,
                      ),
                    ),
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        SizedBox(
                          width: double.infinity,
                          child: Wrap(
                            alignment: WrapAlignment.spaceBetween,
                            crossAxisAlignment: WrapCrossAlignment.center,
                            spacing: 8,
                            runSpacing: 2,
                            children: [
                              Text(
                                isMatchedForDevice
                                    ? 'Recommended for your device'
                                    : 'Selected build',
                                style: context.typography.countBadge.copyWith(
                                  fontSize: 10.5,
                                  color: palette.gold,
                                ),
                              ),
                              Text(
                                _bytes(update.apkSize),
                                style: context.typography.cardTitle.copyWith(
                                  fontSize: 13,
                                  color: palette.gold,
                                ),
                              ),
                            ],
                          ),
                        ),
                        const SizedBox(height: 2),
                        Text(
                          deviceLabel,
                          style: context.typography.cardTitle.copyWith(
                            fontSize: 13.5,
                          ),
                        ),
                        if (selected != null) ...[
                          const SizedBox(height: 2),
                          Text(
                            selected.subtitle,
                            style: context.typography.cardTime,
                          ),
                        ],
                      ],
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 10),
            _Detail(label: 'File', value: update.apkName),
            _Detail(
              label: 'SHA-256',
              value: update.apkSha256.isEmpty
                  ? 'Required checksum asset will be fetched before install'
                  : update.apkSha256.length > 12
                      ? '${update.apkSha256.substring(0, 12)}…'
                      : update.apkSha256,
            ),
            if (otherOptions.isNotEmpty) ...[
              const SizedBox(height: 10),
              InkWell(
                borderRadius: BorderRadius.circular(8),
                onTap: () =>
                    setState(() => _showOtherBuilds = !_showOtherBuilds),
                child: Padding(
                  padding: const EdgeInsets.symmetric(vertical: 6),
                  child: Row(
                    children: [
                      Flexible(
                        child: Text(
                          'Other builds (${otherOptions.length})',
                          style: context.typography.statLabel.copyWith(
                            color: palette.textSecondary,
                          ),
                        ),
                      ),
                      const SizedBox(width: 4),
                      Icon(
                        _showOtherBuilds
                            ? Icons.expand_less_rounded
                            : Icons.expand_more_rounded,
                        size: 16,
                        color: palette.textSecondary,
                      ),
                    ],
                  ),
                ),
              ),
              if (_showOtherBuilds)
                for (final option in otherOptions)
                  Padding(
                    padding: const EdgeInsets.only(top: 6),
                    child: InkWell(
                      borderRadius: BorderRadius.circular(10),
                      onTap: widget.controller.isBusy
                          ? null
                          : () => widget.controller.selectAsset(option),
                      child: Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 12,
                          vertical: 10,
                        ),
                        decoration: BoxDecoration(
                          color: palette.card,
                          borderRadius: BorderRadius.circular(10),
                          border: Border.all(color: palette.border),
                        ),
                        child: Row(
                          children: [
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(
                                    option.label,
                                    style:
                                        context.typography.cardSubtitle.copyWith(
                                      color: palette.textPrimary,
                                      fontWeight: FontWeight.w600,
                                    ),
                                  ),
                                  const SizedBox(height: 2),
                                  Text(
                                    option.subtitle,
                                    style: context.typography.cardTime,
                                  ),
                                ],
                              ),
                            ),
                            const SizedBox(width: 8),
                            Text(
                              _bytes(option.size),
                              style: context.typography.statLabel,
                            ),
                          ],
                        ),
                      ),
                    ),
                  ),
            ],
          ],
        ),
      ),
    );
  }
}

class _Detail extends StatelessWidget {
  const _Detail({required this.label, required this.value});

  final String label;
  final String value;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(top: 6),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          SizedBox(
            width: 82,
            child: Text(label, style: context.typography.statLabel),
          ),
          const SizedBox(width: 8),
          Expanded(child: Text(value, style: context.typography.cardSubtitle)),
        ],
      ),
    );
  }
}

class _Actions extends StatelessWidget {
  const _Actions({required this.controller});

  final UpdateController controller;

  @override
  Widget build(BuildContext context) {
    final latest = controller.latestUpdate;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        if (controller.status == UpdateStatus.downloading)
          GhostButton(
            label: 'Cancel download',
            onTap: controller.cancelDownload,
          )
        else if (controller.status == UpdateStatus.ready)
          PrimaryButton(
            label: 'Install update',
            onTap: controller.installUpdate,
          )
        else if (controller.canDownload)
          PrimaryButton(
            label: 'Download update',
            onTap: controller.downloadUpdate,
          )
        else
          PrimaryButton(
            label: controller.status == UpdateStatus.checking
                ? 'Checking…'
                : 'Check for updates',
            onTap: controller.status == UpdateStatus.checking
                ? null
                : controller.refresh,
          ),
        if (controller.status == UpdateStatus.error) ...[
          const SizedBox(height: 8),
          GhostButton(label: 'Retry', onTap: controller.retry),
        ],
        if (latest != null) ...[
          const SizedBox(height: 8),
          TextButton(
            onPressed: () => _open(context, latest.releaseUrl),
            child: const Text('Open release page'),
          ),
          TextButton(
            onPressed: () => _copy(context, latest.releaseUrl),
            child: const Text('Copy release link'),
          ),
        ],
      ],
    );
  }

  static Future<void> _open(BuildContext context, String url) async {
    try {
      await launchUrl(Uri.parse(url), mode: LaunchMode.externalApplication);
    } catch (_) {
      if (context.mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Could not open the release page.')),
        );
      }
    }
  }

  static Future<void> _copy(BuildContext context, String url) async {
    await Clipboard.setData(ClipboardData(text: url));
    if (context.mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Release link copied to clipboard')),
      );
    }
  }
}

String _date(DateTime? value) => value == null
    ? 'Not provided'
    : '${value.year}-${_two(value.month)}-${_two(value.day)}';
String _two(int value) => value.toString().padLeft(2, '0');
String _bytes(int value) => value >= 1024 * 1024
    ? '${(value / (1024 * 1024)).toStringAsFixed(1)} MB'
    : '${(value / 1024).toStringAsFixed(1)} KB';
String _speed(double value) => value >= 1024 * 1024
    ? '${(value / (1024 * 1024)).toStringAsFixed(1)} MB/s'
    : '${(value / 1024).toStringAsFixed(1)} KB/s';
String _duration(Duration value) {
  if (value.inSeconds < 60) return '${value.inSeconds}s';
  return '${value.inMinutes}m ${value.inSeconds % 60}s';
}
