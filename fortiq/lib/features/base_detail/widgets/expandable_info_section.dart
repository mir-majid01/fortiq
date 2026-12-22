import 'package:flutter/material.dart';

import '../../../app/theme/app_palette.dart';
import '../../../app/theme/app_typography.dart';
import '../../../core/icons/fortiq_icons.dart';
import '../../../core/widgets/fortiq_motion.dart';

/// Collapsible information panel used on Base Detail with colour-coded badge,
/// smooth rotating chevron, and reduced-motion-safe expand animation.
class ExpandableInfoSection extends StatefulWidget {
  const ExpandableInfoSection({
    super.key,
    required this.title,
    required this.subtitle,
    required this.badge,
    required this.children,
    this.initiallyExpanded = false,
    this.sectionKey,
    this.badgeColor,
    this.icon,
  });

  final String title;
  final String subtitle;
  final String badge;
  final List<Widget> children;
  final bool initiallyExpanded;
  final Key? sectionKey;
  final Color? badgeColor;
  final List<String>? icon;

  @override
  State<ExpandableInfoSection> createState() => _ExpandableInfoSectionState();
}

class _ExpandableInfoSectionState extends State<ExpandableInfoSection> {
  late bool _expanded = widget.initiallyExpanded;

  @override
  Widget build(BuildContext context) {
    final duration = FortiqMotion.of(context, FortiqMotion.fast);
    final palette = context.palette;

    return AnimatedContainer(
      duration: duration,
      key: widget.sectionKey,
      decoration: BoxDecoration(
        color: palette.card,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(
          color: _expanded
              ? palette.borderEmphasis
              : palette.border,
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          InkWell(
            onTap: () => setState(() => _expanded = !_expanded),
            borderRadius: BorderRadius.circular(14),
            child: Padding(
              padding: const EdgeInsets.fromLTRB(16, 14, 14, 14),
              child: Row(
                children: [
                  if (widget.icon != null) ...[
                    Container(
                      width: 34,
                      height: 34,
                      decoration: BoxDecoration(
                        color: palette.goldWash10,
                        borderRadius: BorderRadius.circular(10),
                      ),
                      child: Center(
                        child: FortiqIcon(
                          widget.icon!,
                          size: 16,
                          color: widget.badgeColor ?? palette.gold,
                        ),
                      ),
                    ),
                    const SizedBox(width: 12),
                  ],
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(widget.title, style: context.typography.cardTitle),
                        const SizedBox(height: 3),
                        Text(
                          widget.subtitle,
                          style: context.typography.cardSubtitle
                              .copyWith(height: 1.4),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(width: 10),
                  _Badge(text: widget.badge, color: widget.badgeColor),
                  const SizedBox(width: 8),
                  AnimatedRotation(
                    turns: _expanded ? 0.5 : 0,
                    duration: duration,
                    curve: FortiqMotion.easeOut,
                    child: FortiqIcon(
                      FortiqIcons.chevronDown,
                      size: 18,
                      color: palette.textSecondary,
                    ),
                  ),
                ],
              ),
            ),
          ),
          AnimatedCrossFade(
            firstChild: const SizedBox(width: double.infinity),
            secondChild: Padding(
              padding: const EdgeInsets.fromLTRB(16, 0, 16, 16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Divider(color: palette.border, height: 1),
                  ...widget.children,
                ],
              ),
            ),
            crossFadeState: _expanded
                ? CrossFadeState.showSecond
                : CrossFadeState.showFirst,
            duration: FortiqMotion.of(context, FortiqMotion.standard),
            sizeCurve: FortiqMotion.easeOut,
          ),
        ],
      ),
    );
  }
}

class _Badge extends StatelessWidget {
  const _Badge({required this.text, this.color});

  final String text;
  final Color? color;

  @override
  Widget build(BuildContext context) {
    final tint = color ?? context.palette.gold;
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
      decoration: BoxDecoration(
        color: tint.withValues(alpha: 0.14),
        borderRadius: BorderRadius.circular(6),
      ),
      child: Text(
        text,
        style: context.typography.statLabel.copyWith(
          color: tint,
          fontWeight: FontWeight.w700,
        ),
      ),
    );
  }
}

class InfoGroupHeading extends StatelessWidget {
  const InfoGroupHeading({super.key, required this.title});

  final String title;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(top: 14, bottom: 6),
      child: Text(
        title.toUpperCase(),
        style: context.typography.statLabel.copyWith(
          color: context.palette.textSecondary,
          fontWeight: FontWeight.w700,
          letterSpacing: 0.8,
        ),
      ),
    );
  }
}

class InfoLine extends StatelessWidget {
  const InfoLine({
    super.key,
    required this.label,
    required this.value,
    this.evidence,
    this.unavailable = false,
  });

  final String label;
  final String value;
  final String? evidence;
  final bool unavailable;

  @override
  Widget build(BuildContext context) {
    final evidenceColor = switch (evidence) {
      'Reviewed' => context.palette.gold,
      'Creator' => context.palette.success,
      _ => context.palette.textSecondary,
    };
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 5),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          SizedBox(
            width: 122,
            child: Text(label, style: context.typography.statLabel),
          ),
          const SizedBox(width: 10),
          Expanded(
            child: Text(
              value,
              style: context.typography.cardSubtitle.copyWith(
                height: 1.45,
                color: unavailable
                    ? context.palette.textSecondary
                    : context.palette.textPrimary,
                fontStyle: unavailable ? FontStyle.italic : FontStyle.normal,
              ),
            ),
          ),
          if (evidence != null) ...[
            const SizedBox(width: 8),
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
              decoration: BoxDecoration(
                color: evidenceColor.withValues(alpha: 0.12),
                borderRadius: BorderRadius.circular(5),
              ),
              child: Text(
                evidence!,
                style: context.typography.countBadge.copyWith(
                  color: evidenceColor,
                ),
              ),
            ),
          ],
        ],
      ),
    );
  }
}

class InfoList extends StatelessWidget {
  const InfoList({
    super.key,
    required this.label,
    required this.values,
    this.evidence,
  });

  final String label;
  final List<String> values;
  final String? evidence;

  @override
  Widget build(BuildContext context) {
    final unavailable =
        values.isEmpty || values.length == 1 && values.first == 'Unavailable';
    final evidenceColor = switch (evidence) {
      'Reviewed' => context.palette.gold,
      'Creator' => context.palette.success,
      _ => context.palette.textSecondary,
    };
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 5),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Expanded(
                child: Text(label, style: context.typography.statLabel),
              ),
              if (evidence != null)
                Container(
                  padding:
                      const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                  decoration: BoxDecoration(
                    color: evidenceColor.withValues(alpha: 0.12),
                    borderRadius: BorderRadius.circular(5),
                  ),
                  child: Text(
                    evidence!,
                    style: context.typography.countBadge.copyWith(
                      color: evidenceColor,
                    ),
                  ),
                ),
            ],
          ),
          const SizedBox(height: 4),
          if (unavailable)
            Text(
              'Unavailable',
              style: context.typography.cardSubtitle.copyWith(
                height: 1.45,
                color: context.palette.textSecondary,
                fontStyle: FontStyle.italic,
              ),
            )
          else
            for (final value in values)
              Padding(
                padding: const EdgeInsets.only(bottom: 3),
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Padding(
                      padding: const EdgeInsets.only(top: 7, right: 8),
                      child: Container(
                        width: 4,
                        height: 4,
                        decoration: BoxDecoration(
                          color: context.palette.gold,
                          shape: BoxShape.circle,
                        ),
                      ),
                    ),
                    Expanded(
                      child: Text(
                        value,
                        style: context.typography.cardSubtitle.copyWith(
                          height: 1.45,
                          color: context.palette.textPrimary,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
        ],
      ),
    );
  }
}
