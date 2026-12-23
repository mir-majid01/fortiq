/// Core domain models for Fortiq.
library;

import 'catalogue_rights.dart';

/// Which game village a layout belongs to. [unknown] is used when an upstream
/// link does not contain a documented OpenLayout village marker.
enum Village { home, builder, unknown }

extension VillageX on Village {
  String get label => switch (this) {
        Village.home => 'Home Village',
        Village.builder => 'Builder Base',
        Village.unknown => 'Unknown village',
      };

  /// Hall prefix used across the UI ("TH 16" / "BH 8").
  String get hallPrefix => switch (this) {
        Village.home => 'TH',
        Village.builder => 'BH',
        Village.unknown => '',
      };

  /// Full hall name ("Town Hall 16" / "Builder Hall 8").
  String get hallName => switch (this) {
        Village.home => 'Town Hall',
        Village.builder => 'Builder Hall',
        Village.unknown => 'Hall',
      };

  /// Highest hall level in the current game.
  int get maxHall => switch (this) {
        Village.home => 19,
        Village.builder => 10,
        Village.unknown => 0,
      };

  /// Lowest hall level typically represented in the catalogue.
  int get minHall => switch (this) {
        Village.home => 4,
        Village.builder => 3,
        Village.unknown => 0,
      };
}

/// A base-layout creator.
class Creator {
  const Creator({required this.name, this.verified = false});

  final String name;
  final bool verified;

  String get initial =>
      name.isEmpty ? '?' : String.fromCharCode(name.runes.first).toUpperCase();
}

/// A Clash of Clans base layout.
///
/// `rating`, `copies` and `verified` come from curation. The community
/// catalogue provides real layout data but no live statistics, so those fields
/// stay absent unless a future source supplies evidence.
class BaseLayout {
  const BaseLayout({
    required this.id,
    required this.name,
    required this.village,
    required this.hallLevel,
    required this.categories,
    required this.layoutStyle,
    required this.previewSeed,
    required this.creator,
    required this.isSample,
    this.imageUrl,
    this.localImagePath,
    this.thumbnailUrl,
    this.rating,
    this.copies,
    this.updatedLabel,
    this.updatedAt,
    this.verified = false,
    this.gameLink,
    this.description,
    this.sourceId,
    this.sourceCategories = const [],
    this.sourceTags = const [],
    this.sourceAttribution,
    this.sourceUrl,
    this.sourcePageUrl,
    this.sourceTownHall,
    this.sourceAdded,
    this.addedAt,
    this.rightsStatus = CatalogueRightsStatus.unresolved,
  });

  final String id;
  final String name;
  final Village village;

  /// Null when the source does not document a hall level for [village]. In
  /// particular, an OpenLayout `WB` payload never supplies a Builder Hall level.
  final int? hallLevel;

  /// Explicitly mapped Fortiq categories; empty means unclassified.
  final List<String> categories;

  /// Empty for upstream records unless a source explicitly classifies style.
  final String layoutStyle;
  final int previewSeed;
  final String? imageUrl;
  final String? localImagePath;

  /// Lightweight variant of [imageUrl] used by grid cards.
  final String? thumbnailUrl;
  final Creator creator;

  final double? rating;
  final int? copies;

  /// Curated recency string ("New · 2h ago", "Updated 2d ago").
  final String? updatedLabel;
  final DateTime? updatedAt;
  final bool verified;

  /// Official `link.clashofclans.com` deep link, when one exists.
  final String? gameLink;
  final String? description;

  /// Lossless upstream metadata.
  final String? sourceId;
  final List<String> sourceCategories;
  final List<String> sourceTags;
  final String? sourceAttribution;
  final String? sourceUrl;
  final String? sourcePageUrl;
  final int? sourceTownHall;
  final String? sourceAdded;
  final DateTime? addedAt;
  final CatalogueRightsStatus rightsStatus;

  /// True for the bundled design-placeholder dataset, false for real data.
  final bool isSample;

  String get hallBadge =>
      hallLevel == null ? village.label : '${village.hallPrefix} $hallLevel';
  String get hallFullName =>
      hallLevel == null ? village.hallName : '${village.hallName} $hallLevel';
  String get categoriesLabel =>
      categories.isEmpty ? 'Unclassified' : categories.join(' · ');

  String get creatorHandle {
    final attribution = sourceAttribution?.trim();
    if (attribution != null && attribution.isNotEmpty) {
      return 'Source: $attribution';
    }
    final name = creator.name.trim();
    return name.isEmpty ? 'Source unavailable' : 'by $name';
  }

  /// Friendly source display name for badges and chips.
  String get sourceDisplayName => switch (sourceId) {
        'clash-bases' => 'Clash Bases',
        'basemelon' => 'BaseMelon',
        'cocbases' => 'CocBases',
        'clashofclanslayouts' => 'CoC Layouts (.org)',
        'clashofclans-layouts' => 'CoC Layouts (.com)',
        'user-import' => 'Imported',
        _ => isSample ? 'Sample' : (sourceId ?? 'Unknown'),
      };

  /// Official OpenLayout marker decoded from [gameLink] (`HV`, `WB`, `BB`, `BB2`).
  String? get layoutSlotMarker {
    final link = gameLink;
    if (link == null) return null;
    final id = Uri.tryParse(link)?.queryParameters['id'];
    if (id == null) return null;
    final match =
        RegExp(r'^TH\d+:(HV|WB|BB2|BB):[A-Za-z0-9_-]{32}$').firstMatch(id);
    return match?.group(1);
  }

  /// Human-readable OpenLayout slot derived strictly from the official link.
  String? get layoutSlotLabel => switch (layoutSlotMarker) {
        'WB' => 'War Base',
        'HV' => 'Home Base',
        'BB' || 'BB2' => 'Builder Base',
        _ => null,
      };

  /// Short overlay badge for the official slot (`War`, `Home`, `Builder`).
  String? get layoutSlotShort => switch (layoutSlotMarker) {
        'WB' => 'War slot',
        'HV' => 'Home slot',
        'BB' || 'BB2' => null,
        _ => null,
      };

  /// True when the official share link targets a War Base slot (`WB`).
  bool get isWarSlot => layoutSlotMarker == 'WB';

  /// True when the official share link targets a Home Village slot (`HV`).
  bool get isHomeSlot => layoutSlotMarker == 'HV';

  /// True when this layout was imported locally by the user.
  bool get isImported => sourceId == 'user-import';

  /// Concise, readable tag pills derived losslessly from [sourceTags].
  /// Strips redundant noise tokens (like `cocbases`, `hv`, `wb`, `th17`).
  List<String> get displayTags {
    const ignored = {
      'cocbases',
      'basemelon',
      'blueprintcoc',
      'hv',
      'wb',
      'bb',
      'bb2',
      'base',
      'bases',
      'after',
      'levels',
      'anti',
      'stars',
      'mode',
      'tower',
      'double',
      'update',
    };
    const exactLabels = {
      'anti-2-star': 'Anti 2 Star',
      'anti-3-star': 'Anti 3 Star',
      'anti-everything': 'Anti Everything',
      'anti-air': 'Anti Air',
      'anti-trophy': 'Anti Trophy',
      'progress-base': 'Progress Base',
      'fwa': 'FWA',
      'fwa-rising-dawn': 'Rising Dawn',
      'cwl': 'CWL',
      'legend league': 'Legend League',
      'legend': 'Legend',
      'gowipe': 'GoWiPe',
      'pekka': 'P.E.K.K.A',
      'max': 'Max Levels',
      'showcase': 'Showcase',
      'unbeatable': 'Unbeatable',
      'toxic': 'Toxic',
      'rage': 'Rage Tower',
      'craft': 'Craft',
      'broom': 'Broom',
      'hook': 'Hook',
      'duke': 'Duke',
      'hard': 'Hard Mode',
    };
    final result = <String>[];
    final seen = <String>{};
    final rawSet = sourceTags.map((t) => t.trim().toLowerCase()).toSet();

    for (final raw in sourceTags) {
      final token = raw.trim().toLowerCase();
      if (token.isEmpty) continue;
      if (ignored.contains(token)) continue;
      if (RegExp(r'^th0?\d+$').hasMatch(token)) continue;
      if (RegExp(r'^bh0?\d+$').hasMatch(token)) continue;
      if (RegExp(r'^(jan|feb|mar|apr|may|jun|jul|aug|sep|oct|nov|dec)-\d{4}$')
          .hasMatch(token)) {
        continue;
      }
      String label;
      if (token == 'air' && rawSet.contains('anti')) {
        label = 'Anti Air';
      } else if (token == 'everything' && rawSet.contains('anti')) {
        label = 'Anti Everything';
      } else if (exactLabels.containsKey(token)) {
        label = exactLabels[token]!;
      } else {
        label = token
            .split(RegExp(r'[-_\s]+'))
            .where((p) => p.isNotEmpty)
            .map((p) => '${p[0].toUpperCase()}${p.substring(1)}')
            .join(' ');
      }
      if (label.isNotEmpty && seen.add(label.toLowerCase())) {
        result.add(label);
      }
    }
    return List.unmodifiable(result);
  }

  /// Concise date string (e.g. `Apr 2026`) for cards without fake copy counts.
  String? get compactDateLabel {
    final dt = addedAt ?? updatedAt;
    if (dt == null) return null;
    const months = [
      'Jan', 'Feb', 'Mar', 'Apr', 'May', 'Jun',
      'Jul', 'Aug', 'Sep', 'Oct', 'Nov', 'Dec',
    ];
    return '${months[dt.month - 1]} ${dt.year}';
  }

  String get updatedText => addedAt != null
      ? 'Added ${_relative(addedAt!)}'
      : updatedLabel ??
          (updatedAt != null ? 'Updated ${_relative(updatedAt!)}' : '—');

  static String _relative(DateTime then) {
    final days = DateTime.now().difference(then).inDays;
    if (days <= 0) return 'today';
    if (days == 1) return '1d ago';
    if (days < 30) return '${days}d ago';
    if (days < 365) {
      final months = (days / 30).floor();
      return months == 1 ? '1mo ago' : '${months}mo ago';
    }
    const monthNames = [
      'Jan', 'Feb', 'Mar', 'Apr', 'May', 'Jun',
      'Jul', 'Aug', 'Sep', 'Oct', 'Nov', 'Dec',
    ];
    return '${monthNames[then.month - 1]} ${then.year}';
  }

  String copiesLabel() {
    final c = copies;
    if (c == null) return '—';
    if (c >= 1000) {
      final k = c / 1000;
      return '${k.toStringAsFixed(1)}k copies';
    }
    return '$c copies';
  }

  /// Honest caption for cards where copy counts are absent (real catalogue).
  String get cardBadgeMeta {
    if (copies != null) return copiesLabel();
    final parts = <String>[
      if (layoutSlotLabel != null && village == Village.home) layoutSlotLabel!,
      if (compactDateLabel != null) compactDateLabel! else sourceDisplayName,
    ];
    return parts.join(' · ');
  }
}
