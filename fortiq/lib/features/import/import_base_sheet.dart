import 'dart:io';

import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';

import '../../app/theme/app_palette.dart';
import '../../app/theme/app_typography.dart';
import '../../core/icons/fortiq_icons.dart';
import '../../core/widgets/buttons.dart';
import '../../core/widgets/state_scope.dart';
import '../../data/models/base_layout.dart';
import '../../data/sources/open_layout_link.dart';

/// User-owned base import sheet with live OpenLayout link decoding and image
/// thumbnail preview.
class ImportBaseSheet extends StatefulWidget {
  const ImportBaseSheet({super.key, this.previewFile});

  final File? previewFile;

  @override
  State<ImportBaseSheet> createState() => _ImportBaseSheetState();
}

class _ImportBaseSheetState extends State<ImportBaseSheet> {
  final _link = TextEditingController();
  final _name = TextEditingController();
  final _credit = TextEditingController();
  File? _preview;
  String? _error;
  bool _saving = false;
  OpenLayoutLink? _decodedLink;

  @override
  void initState() {
    super.initState();
    _preview = widget.previewFile;
    _link.addListener(_inspectLink);
  }

  void _inspectLink() {
    final text = _link.text.trim();
    if (text.isEmpty) {
      if (_decodedLink != null) setState(() => _decodedLink = null);
      return;
    }
    try {
      final parsed = OpenLayoutLink.parse(text);
      if (_decodedLink?.originalUrl != parsed.originalUrl) {
        setState(() {
          _decodedLink = parsed;
          _error = null;
        });
      }
    } on FormatException {
      if (_decodedLink != null) setState(() => _decodedLink = null);
    }
  }

  @override
  void dispose() {
    _link
      ..removeListener(_inspectLink)
      ..dispose();
    _name.dispose();
    _credit.dispose();
    super.dispose();
  }

  Future<void> _choosePreview() async {
    try {
      final picked = await ImagePicker().pickImage(source: ImageSource.gallery);
      if (!mounted || picked == null) return;
      setState(() {
        _preview = File(picked.path);
        _error = null;
      });
    } catch (_) {
      if (mounted) {
        setState(() => _error = 'Could not open the image picker. Try again.');
      }
    }
  }

  Future<void> _save() async {
    final preview = _preview;
    if (preview == null) {
      setState(() =>
          _error = 'Choose a preview image you own or have permission to use.');
      return;
    }
    setState(() {
      _saving = true;
      _error = null;
    });
    try {
      await StateScope.of(context).importBase(
        link: _link.text,
        name: _name.text,
        attribution: _credit.text,
        preview: preview,
      );
      if (mounted) Navigator.of(context).pop();
    } catch (error) {
      if (!mounted) return;
      setState(() {
        _saving = false;
        _error = error is FormatException
            ? error.message
            : 'Could not import this base. Check the link and try again.';
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final palette = context.palette;
    final decoded = _decodedLink;
    return SizedBox(
      height: MediaQuery.sizeOf(context).height * 0.9,
      child: Container(
        decoration: BoxDecoration(
          color: palette.surface,
          borderRadius: const BorderRadius.vertical(top: Radius.circular(20)),
          border: Border(top: BorderSide(color: palette.borderStrong)),
        ),
        child: SafeArea(
          top: false,
          child: ListView(
            padding: const EdgeInsets.fromLTRB(20, 12, 20, 24),
            children: [
              Center(
                child: Container(
                  width: 36,
                  height: 4,
                  decoration: BoxDecoration(
                    color: palette.chipInactive,
                    borderRadius: BorderRadius.circular(2),
                  ),
                ),
              ),
              const SizedBox(height: 16),
              Row(
                children: [
                  Text('Import a base', style: context.typography.filtersTitle),
                  const Spacer(),
                  OverlayIconButton(
                    label: 'Close import',
                    size: 36,
                    color: palette.card,
                    onTap: () => Navigator.of(context).pop(),
                    child: FortiqIcon(
                      FortiqIcons.close,
                      size: 16,
                      color: palette.textSecondary,
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 6),
              Text(
                'Paste an official Clash of Clans OpenLayout link and choose your own preview. Fortiq does not scrape third-party catalogues. The game remains the authority on whether the link imports successfully.',
                style: context.typography.verifiedLine.copyWith(height: 1.5),
              ),
              const SizedBox(height: 16),
              _Field(
                key: const Key('import-link'),
                controller: _link,
                label: 'Official layout link',
                hint: 'https://link.clashofclans.com/…',
                keyboardType: TextInputType.url,
              ),
              if (decoded != null) ...[
                const SizedBox(height: 8),
                Container(
                  padding:
                      const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
                  decoration: BoxDecoration(
                    color: palette.success.withValues(alpha: 0.14),
                    borderRadius: BorderRadius.circular(10),
                    border: Border.all(
                      color: palette.success.withValues(alpha: 0.4),
                    ),
                  ),
                  child: Row(
                    children: [
                      FortiqIcon(FortiqIcons.shieldCheck,
                          size: 15, color: palette.success),
                      const SizedBox(width: 8),
                      Expanded(
                        child: Text(
                          'Valid link · ${decoded.village.label}'
                          '${decoded.hallLevel == null ? '' : ' · ${decoded.village.hallPrefix} ${decoded.hallLevel}'}',
                          style: context.typography.cardSubtitle.copyWith(
                            color: palette.success,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ],
              const SizedBox(height: 12),
              _Field(
                key: const Key('import-name'),
                controller: _name,
                label: 'Base name',
                hint: 'My imported base',
              ),
              const SizedBox(height: 12),
              _Field(
                key: const Key('import-attribution'),
                controller: _credit,
                label: 'Credit (optional)',
                hint: 'Your name or source credit',
              ),
              const SizedBox(height: 14),
              GhostButton(
                label: _preview == null ? 'Choose preview' : 'Change preview',
                height: 46,
                icon: FortiqIcon(
                  FortiqIcons.image,
                  size: 16,
                  color: palette.textPrimary,
                ),
                onTap: _saving ? null : _choosePreview,
              ),
              if (_preview != null) ...[
                const SizedBox(height: 10),
                Semantics(
                  label: 'Selected preview: ${_preview!.path}',
                  child: ClipRRect(
                    borderRadius: BorderRadius.circular(12),
                    child: SizedBox(
                      height: 120,
                      width: double.infinity,
                      child: Image.file(
                        _preview!,
                        fit: BoxFit.cover,
                        errorBuilder: (_, __, ___) => ColoredBox(
                          color: palette.card,
                          child: const Center(child: Text('Preview selected')),
                        ),
                      ),
                    ),
                  ),
                ),
              ],
              if (_error != null) ...[
                const SizedBox(height: 10),
                Semantics(
                  liveRegion: true,
                  child: Container(
                    padding: const EdgeInsets.all(10),
                    decoration: BoxDecoration(
                      color: palette.error.withValues(alpha: 0.12),
                      borderRadius: BorderRadius.circular(10),
                    ),
                    child: Text(
                      _error!,
                      style: context.typography.cardSubtitle
                          .copyWith(color: palette.error),
                    ),
                  ),
                ),
              ],
              const SizedBox(height: 18),
              PrimaryButton(
                label: _saving ? 'Importing…' : 'Import base',
                onTap: _saving ? null : _save,
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _Field extends StatelessWidget {
  const _Field({
    super.key,
    required this.controller,
    required this.label,
    required this.hint,
    this.keyboardType,
  });

  final TextEditingController controller;
  final String label;
  final String hint;
  final TextInputType? keyboardType;

  @override
  Widget build(BuildContext context) {
    final palette = context.palette;
    return TextField(
      key: key,
      controller: controller,
      keyboardType: keyboardType,
      style: context.typography.cardTitle,
      cursorColor: palette.gold,
      decoration: InputDecoration(
        labelText: label,
        hintText: hint,
        labelStyle: context.typography.cardSubtitle,
        hintStyle: context.typography.searchHint,
        filled: true,
        fillColor: palette.card,
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(12),
          borderSide: BorderSide(color: palette.borderStrong),
        ),
        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(12),
          borderSide: BorderSide(color: palette.borderStrong),
        ),
        focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(12),
          borderSide: BorderSide(color: palette.gold, width: 1.5),
        ),
      ),
    );
  }
}
