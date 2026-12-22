import 'package:flutter/material.dart';

import '../../app/theme/app_palette.dart';

import 'svg_path.dart';

/// The exact stroke-icon paths used by the approved design (24×24 viewBox,
/// 1.75 stroke, round caps/joins). Rendered through [FortiqIcon].
abstract final class FortiqIcons {
  static const List<String> bell = [
    'M6 8a6 6 0 1 1 12 0c0 7 3 8 3 8H3s3-1 3-8',
    'M10.3 20a1.9 1.9 0 0 0 3.4 0',
  ];
  static const List<String> heart = [
    'M12 20s-7-4.4-7-10a4 4 0 0 1 7-2.5A4 4 0 0 1 19 10c0 5.6-7 10-7 10z',
  ];
  static const List<String> search = [
    'M11 4a7 7 0 1 0 0 14a7 7 0 1 0 0-14z',
    'M20 20l-3.5-3.5',
  ];
  static const List<String> chevronDown = ['M6 9l6 6 6-6'];
  static const List<String> chevronLeft = ['M15 5l-7 7 7 7'];
  static const List<String> chevronRight = ['M9 6l6 6-6 6'];
  static const List<String> sliders = ['M4 6h16M7 12h10M10 18h4'];
  static const List<String> external = [
    'M14 4h6v6M20 4l-9 9M18 14v5a1 1 0 0 1-1 1H5a1 1 0 0 1-1-1V7a1 1 0 0 1 1-1h5',
  ];
  static const List<String> share = [
    'M12 15V4M8 8l4-4 4 4M5 13v6a1 1 0 0 0 1 1h12a1 1 0 0 0 1-1v-6',
  ];
  static const List<String> copy = [
    'M11 9h7a2 2 0 0 1 2 2v7a2 2 0 0 1-2 2h-7a2 2 0 0 1-2-2v-7a2 2 0 0 1 2-2z',
    'M5 15V6a2 2 0 0 1 2-2h9',
  ];
  static const List<String> expand = ['M4 9V4h5M20 9V4h-5M4 15v5h5M20 15v5h-5'];
  static const List<String> shieldCheck = [
    'M12 3l8 3v6c0 5-3.5 8-8 9-4.5-1-8-4-8-9V6z',
    'M8.5 12l2.5 2.5 4.5-5',
  ];
  static const List<String> check = ['M5 12l5 5L20 7'];
  static const List<String> close = ['M6 6l12 12M18 6L6 18'];
  static const List<String> plus = ['M12 5v14M5 12h14'];
  static const List<String> update = [
    'M20 11a8 8 0 1 0-2.3 5.7',
    'M20 4v7h-7',
  ];

  /// Settings — a six-tooth gear with a round hub, 24×24 viewBox.
  static const List<String> settings = [
    'M12 15.2a3.2 3.2 0 1 0 0-6.4 3.2 3.2 0 0 0 0 6.4z',
    'M19.4 13.6a1.6 1.6 0 0 0 .3 1.8l.1.1a2 2 0 1 1-2.8 2.8l-.1-.1a1.6 1.6 0 0 0-1.8-.3 1.6 1.6 0 0 0-1 1.5v.2a2 2 0 1 1-4 0v-.1a1.6 1.6 0 0 0-1-1.5 1.6 1.6 0 0 0-1.8.3l-.1.1a2 2 0 1 1-2.8-2.8l.1-.1a1.6 1.6 0 0 0 .3-1.8 1.6 1.6 0 0 0-1.5-1h-.2a2 2 0 1 1 0-4h.1a1.6 1.6 0 0 0 1.5-1 1.6 1.6 0 0 0-.3-1.8l-.1-.1a2 2 0 1 1 2.8-2.8l.1.1a1.6 1.6 0 0 0 1.8.3h.1a1.6 1.6 0 0 0 1-1.5v-.2a2 2 0 1 1 4 0v.1a1.6 1.6 0 0 0 1 1.5 1.6 1.6 0 0 0 1.8-.3l.1-.1a2 2 0 1 1 2.8 2.8l-.1.1a1.6 1.6 0 0 0-.3 1.8v.1a1.6 1.6 0 0 0 1.5 1h.2a2 2 0 1 1 0 4h-.1a1.6 1.6 0 0 0-1.5 1z',
  ];

  /// Info — used by the About section for links and notices.
  static const List<String> info = [
    'M12 16v-5M12 8h.01',
    'M12 21a9 9 0 1 0 0-18 9 9 0 0 0 0 18z',
  ];

  /// Trash — used by the cache-clearing actions in Settings.
  static const List<String> trash = [
    'M4 7h16M10 11v6M14 11v6',
    'M6 7l1 13a1 1 0 0 0 1 1h8a1 1 0 0 0 1-1l1-13',
    'M9 7V4h6v3',
  ];

  /// Image — marks the cached-preview entry in Settings.
  static const List<String> image = [
    'M4 5h16v14H4z',
    'M4 16l4-4 3 3 3-4 6 6',
    'M9 9.5a1 1 0 1 0 0-.01',
  ];

  /// Star — reference renders it filled (no stroke).
  static const List<String> starFilled = [
    'M12 3l2.8 5.7 6.2.9-4.5 4.4 1 6.2L12 17.2 6.5 20.2l1-6.2L3 9.6l6.2-.9z',
  ];
  // Bottom navigation (single compound paths, as in the reference).
  static const List<String> navHome = [
    'M3 10.5L12 3l9 7.5V20a1 1 0 0 1-1 1h-5v-6H9v6H4a1 1 0 0 1-1-1z',
  ];
  static const List<String> navExplore = [
    'M12 3a9 9 0 1 0 0 18 9 9 0 0 0 0-18zM15.5 8.5l-2 5-5 2 2-5z',
  ];
  static const List<String> navCollections = [
    'M4 6a2 2 0 0 1 2-2h4l2 2h6a2 2 0 0 1 2 2v9a2 2 0 0 1-2 2H6a2 2 0 0 1-2-2z',
  ];
  // Home category icons.
  static const List<String> war = ['M5 19L19 5M14 5h5v5M5 5l14 14'];
  static const List<String> trophy = [
    'M8 21h8M12 17v4M7 4h10v5a5 5 0 0 1-10 0zM17 5h3v2a3 3 0 0 1-3 3M7 5H4v2a3 3 0 0 0 3 3',
  ];
  static const List<String> farming = [
    'M12 22V12M12 12c0-4 3-6 7-6 0 4-3 6-7 6zM12 14c0-3-2-5-6-5 0 3 2 5 6 5z',
  ];
  static const List<String> hybrid = ['M12 3l9 5-9 5-9-5zM3 13l9 5 9-5'];
  static const List<String> legend = ['M3 8l4 4 5-7 5 7 4-4-2 11H5z'];
  static const List<String> cwl = [
    'M12 3l8 3v6c0 5-3.5 8-8 9-4.5-1-8-4-8-9V6z',
  ];
  static const List<String> progress = [
    'M4 18h16M7 14v4M12 9v9M17 5v13',
  ];
  static const List<String> fun = [
    'M12 3a9 9 0 1 0 0 18 9 9 0 0 0 0-18z',
    'M8.5 14s1.5 2 3.5 2 3.5-2 3.5-2',
    'M9 9.5h.01M15 9.5h.01',
  ];
  static const List<String> wind = [
    'M4 8h11a3 3 0 1 0-3-3M4 12h14a2.5 2.5 0 1 1-2.5 2.5M4 16h8',
  ];
  static const List<String> gridView = [
    'M4 4h6.5v6.5H4zM13.5 4H20v6.5h-6.5zM4 13.5h6.5V20H4zM13.5 13.5H20V20h-6.5z',
  ];
  static const List<String> listView = [
    'M9 6h11M9 12h11M9 18h11M4 6h1M4 12h1M4 18h1',
  ];
  static const List<String> arrowUp = [
    'M12 19V5M6 11l6-6 6 6',
  ];
  static const List<String> compare = [
    'M4 5h6v14H4zM14 5h6v14h-6z',
    'M10 12h4',
  ];
  static const List<String> note = [
    'M5 4h14v16H5zM9 9h6M9 13h6M9 17h3',
  ];
  static const List<String> folderPlus = [
    'M4 6a2 2 0 0 1 2-2h4l2 2h6a2 2 0 0 1 2 2v9a2 2 0 0 1-2 2H6a2 2 0 0 1-2-2z',
    'M12 10v5M9.5 12.5h5',
  ];
  static const List<String> clock = [
    'M12 3a9 9 0 1 0 0 18 9 9 0 0 0 0-18z',
    'M12 7v5l3 2',
  ];
  static const List<String> minus = ['M5 12h14'];
  static const List<String> sparkle = [
    'M12 3l1.8 5.2L19 10l-5.2 1.8L12 17l-1.8-5.2L5 10l5.2-1.8z',
  ];
  static const List<String> castle = [
    'M4 20V8h3V5h3v3h4V5h3v3h3v12z',
    'M10 20v-4a2 2 0 0 1 4 0v4',
  ];
  static const List<String> edit = [
    'M4 20h4l10.5-10.5a2 2 0 0 0-2.8-2.8L5.2 17.2 4 20z',
    'M13.5 6.5l4 4',
  ];
}

/// Renders a reference icon as vector strokes/fills identical to the SVG.
class FortiqIcon extends StatelessWidget {
  const FortiqIcon(
    this.paths, {
    super.key,
    required this.size,
    this.color,
    this.strokeWidth = 1.75,
    this.filled = false,
  });

  final List<String> paths;
  final double size;
  final Color? color;
  final double strokeWidth;
  final bool filled;

  /// The colour an icon paints with.
  ///
  /// An icon without an explicit colour follows the theme's primary text
  /// colour, so a white icon can never disappear on a light surface.
  static Color resolveColor(BuildContext context, Color? color) =>
      color ?? context.palette.textPrimary;

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      width: size,
      height: size,
      child: CustomPaint(
        painter: _IconPainter(
          paths: paths,
          color: FortiqIcon.resolveColor(context, color),
          strokeWidth: strokeWidth,
          filled: filled,
        ),
      ),
    );
  }
}

class _IconPainter extends CustomPainter {
  _IconPainter({
    required this.paths,
    required this.color,
    required this.strokeWidth,
    required this.filled,
  });

  final List<String> paths;
  final Color color;
  final double strokeWidth;
  final bool filled;

  static final Map<String, List<Path>> _cache = {};

  List<Path> _build() {
    final key = paths.join('|');
    return _cache.putIfAbsent(key, () {
      return paths.map((d) => parseSvgPath(d)).toList(growable: false);
    });
  }

  @override
  void paint(Canvas canvas, Size size) {
    final scale = size.width / 24;
    canvas.save();
    canvas.scale(scale);
    if (filled) {
      final fill = Paint()..color = color;
      for (final p in _build()) {
        canvas.drawPath(p, fill);
      }
    } else {
      final stroke = Paint()
        ..color = color
        ..style = PaintingStyle.stroke
        ..strokeWidth = strokeWidth
        ..strokeCap = StrokeCap.round
        ..strokeJoin = StrokeJoin.round;
      for (final p in _build()) {
        canvas.drawPath(p, stroke);
      }
    }
    canvas.restore();
  }

  @override
  bool shouldRepaint(covariant _IconPainter old) =>
      old.color != color ||
      old.strokeWidth != strokeWidth ||
      old.filled != filled ||
      old.paths != paths;
}
