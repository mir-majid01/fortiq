import 'package:flutter/material.dart';

import '../../../app/theme/app_palette.dart';
import '../../../app/theme/app_typography.dart';
import '../../../core/icons/fortiq_icons.dart';

/// A collapsible information panel used on the Base Detail screen.
///
/// Long intelligence and Clan Castle information is folded away by default so
/// the screen stays readable, and opens in place with a single tap.
class ExpandableInfoSection extends StatefulWidget {
  const ExpandableInfoSection({
    super.key,
    required this.title,
    required this.subtitle,
    required this.badge,
    required this.children,
    this.initiallyExpanded = false,
    this.sectionKey,
  });

  /// Panel heading.
  final String title;

  /// One-line summary shown under the heading.
  final String subtitle;

  /// Short status text shown on the right of the heading.
  final String badge;

  /// The folded content.
  final List<Widget> children;

  /// Whether the panel starts open.
  final bool initiallyExpanded;

  /// Key applied to the panel for tests and semantics.
  final Key? sectionKey;

  @override
  State<ExpandableInfoSection> createState() => _ExpandableInfoSectionState();
}

class _ExpandableInfoSectionState extends State<ExpandableInfoSection> {
  late bool _expanded = widget.initiallyExpanded;

  @override
  Widget build(BuildContext context) {
    return Container(
      key: widget.sectionKey,
      decoration: BoxDecoration(
        color: context.palette.card,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: context.palette.border),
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
                  _Badge(text: widget.badge),
                  const SizedBox(width: 8),
                  AnimatedRotation(
                    turns: _expanded ? 0.5 : 0,
                    duration: const Duration(milliseconds: 180),
                    child: FortiqIcon(
                      FortiqIcons.chevronDown,
                      size: 18,
                      color: context.palette.textSecondary,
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
                children: widget.children,
              ),
            ),
            crossFadeState: _expanded
                ? CrossFadeState.showSecond
                : CrossFadeState.showFirst,
            duration: const Duration(milliseconds: 200),
            sizeCurve: Curves.easeOutCubic,
          ),
        ],
      ),
    );
  }
}

/// A compact status pill used on the section headings.
class _Badge extends StatelessWidget {
  const _Badge({required this.text});

  final String text;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
      decoration: BoxDecoration(
        color: context.palette.goldWash12,
        borderRadius: BorderRadius.circular(6),
      ),
      child: Text(
        text,
        style: context.typography.statLabel.copyWith(
          color: context.palette.gold,
          fontWeight: FontWeight.w700,
        ),
      ),
    );
  }
}

/// A small uppercase group heading inside an expanded panel.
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

/// A label/value line with an evidence tag.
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

  /// Short evidence tag, for example "Reviewed".
  final String? evidence;

  /// Renders the value in the muted "unavailable" style.
  final bool unavailable;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 5),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          SizedBox(
            width: 128,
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
            Text(
              evidence!,
              style: context.typography.statLabel.copyWith(
                color: context.palette.gold,
                fontWeight: FontWeight.w700,
              ),
            ),
          ],
        ],
      ),
    );
  }
}

/// A label with a short bulleted list underneath it.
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
    final unavailable = values.isEmpty || values.length == 1 && values.first == 'Unavailable';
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
                Text(
                  evidence!,
                  style: context.typography.statLabel.copyWith(
                    color: context.palette.gold,
                    fontWeight: FontWeight.w700,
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
