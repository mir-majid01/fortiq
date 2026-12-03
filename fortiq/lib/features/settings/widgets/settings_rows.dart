import 'package:flutter/material.dart';

import '../../../app/theme/app_palette.dart';
import '../../../app/theme/app_typography.dart';
import '../../../core/icons/fortiq_icons.dart';

/// A titled group of settings.
///
/// Every section carries a heading and a one-line explanation so the screen
/// reads as a set of intentional decisions rather than a flat list of
/// switches.
class SettingsSection extends StatelessWidget {
  const SettingsSection({
    super.key,
    required this.title,
    required this.description,
    required this.children,
  });

  final String title;
  final String description;
  final List<Widget> children;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(20, 0, 20, 8),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(title, style: context.typography.sectionTitle),
          const SizedBox(height: 5),
          Text(
            description,
            style: context.typography.cardSubtitle.copyWith(height: 1.5),
          ),
          const SizedBox(height: 12),
          ...children,
        ],
      ),
    );
  }
}

/// The rounded surface every group of settings sits on.
class SettingsCard extends StatelessWidget {
  const SettingsCard({
    super.key,
    required this.children,
    this.padding = const EdgeInsets.symmetric(horizontal: 16),
  });

  final List<Widget> children;
  final EdgeInsets padding;

  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: BoxDecoration(
        color: context.palette.card,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: context.palette.border),
      ),
      padding: padding,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: children,
      ),
    );
  }
}

/// A labelled setting with a trailing control.
class SettingsRow extends StatelessWidget {
  const SettingsRow({
    super.key,
    required this.label,
    this.description,
    required this.trailing,
    this.onTap,
  });

  final String label;
  final String? description;
  final Widget trailing;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final body = Padding(
      padding: const EdgeInsets.symmetric(vertical: 14),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.center,
        children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(label, style: context.typography.cardTitle),
                if (description != null) ...[
                  const SizedBox(height: 3),
                  Text(
                    description!,
                    style: context.typography.cardSubtitle.copyWith(height: 1.45),
                  ),
                ],
              ],
            ),
          ),
          const SizedBox(width: 14),
          trailing,
        ],
      ),
    );
    if (onTap == null) return body;
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(10),
      child: body,
    );
  }
}

/// A labelled setting whose current value is shown and can be changed.
class SettingsValueRow extends StatelessWidget {
  const SettingsValueRow({
    super.key,
    required this.label,
    required this.value,
    this.description,
    required this.onTap,
    this.semanticKey,
  });

  final String label;
  final String value;
  final String? description;
  final VoidCallback onTap;
  final Key? semanticKey;

  @override
  Widget build(BuildContext context) {
    return Semantics(
      key: semanticKey,
      container: true,
      button: true,
      label: '$label, $value',
      child: SettingsRow(
        label: label,
        description: description,
        onTap: onTap,
        trailing: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Text(
              value,
              style: context.typography.cardSubtitle.copyWith(
                color: context.palette.gold,
                fontWeight: FontWeight.w600,
              ),
            ),
            const SizedBox(width: 6),
            FortiqIcon(
              FortiqIcons.chevronRight,
              size: 16,
              color: context.palette.textSecondary,
            ),
          ],
        ),
      ),
    );
  }
}

/// A tappable row that navigates somewhere else.
class SettingsActionRow extends StatelessWidget {
  const SettingsActionRow({
    super.key,
    required this.label,
    this.description,
    required this.onTap,
    this.semanticKey,
    this.icon,
  });

  final String label;
  final String? description;
  final VoidCallback onTap;
  final Key? semanticKey;
  final List<String>? icon;

  @override
  Widget build(BuildContext context) {
    return Semantics(
      key: semanticKey,
      container: true,
      button: true,
      label: label,
      child: SettingsRow(
        label: label,
        description: description,
        onTap: onTap,
        trailing: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            if (icon != null) ...[
              FortiqIcon(icon!, size: 17, color: context.palette.textSecondary),
              const SizedBox(width: 8),
            ],
            FortiqIcon(
              FortiqIcons.chevronRight,
              size: 16,
              color: context.palette.textSecondary,
            ),
          ],
        ),
      ),
    );
  }
}

/// A thin divider between rows inside a [SettingsCard].
class SettingsDivider extends StatelessWidget {
  const SettingsDivider({super.key});

  @override
  Widget build(BuildContext context) => Container(
        height: 1,
        color: context.palette.border,
      );
}

/// A read-only key/value line used by the status cards.
class SettingsFact extends StatelessWidget {
  const SettingsFact({
    super.key,
    required this.label,
    required this.value,
    this.valueColor,
  });

  final String label;
  final String value;
  final Color? valueColor;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 5),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          SizedBox(
            width: 132,
            child: Text(label, style: context.typography.statLabel),
          ),
          Expanded(
            child: Text(
              value,
              style: context.typography.cardSubtitle.copyWith(
                color: valueColor,
                height: 1.4,
              ),
            ),
          ),
        ],
      ),
    );
  }
}
