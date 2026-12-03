import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../../app/theme/app_palette.dart';

/// A small, original geometric badge for a Clan Castle troop.
///
/// Fortiq does not bundle or hotlink any third-party troop artwork, so every
/// badge is painted from the palette alone. The shape is derived from the
/// troop identifier, which makes the badge stable for a given troop without
/// storing an image.
class TroopGlyph extends StatelessWidget {
  const TroopGlyph({
    super.key,
    required this.troopId,
    this.size = 28,
    this.kind,
  });

  /// Identifier of the troop the badge stands for.
  final String troopId;

  /// Width and height of the badge.
  final double size;

  /// The troop kind, when Fortiq knows it.
  ///
  /// A null kind draws the neutral fallback used for unknown identifiers.
  final String? kind;

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      width: size,
      height: size,
      child: CustomPaint(
        painter: TroopGlyphPainter(
          troopId: troopId,
          kind: kind,
          palette: context.palette,
        ),
      ),
    );
  }
}

/// Paints a [TroopGlyph].
class TroopGlyphPainter extends CustomPainter {
  /// Creates a painter.
  const TroopGlyphPainter({
    required this.troopId,
    required this.palette,
    this.kind,
  });

  /// Identifier of the troop the badge stands for.
  final String troopId;

  /// The palette the badge is painted with.
  final FortiqPalette palette;

  /// The troop kind, when Fortiq knows it.
  final String? kind;

  /// True when the identifier resolves to a known troop.
  bool get isKnown => kind != null;

  @override
  void paint(Canvas canvas, Size canvasSize) {
    final extent = math.min(canvasSize.width, canvasSize.height);
    if (extent <= 0) return;
    final rect = Offset.zero & Size.square(extent);
    final centre = rect.center;
    final radiusValue = extent * 0.27;

    final background = Paint()..color = palette.card;
    canvas.drawRRect(
      RRect.fromRectAndRadius(
        rect.deflate(0.5),
        Radius.circular(extent * 0.28),
      ),
      background,
    );

    final border = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1
      ..color = palette.border;
    canvas.drawRRect(
      RRect.fromRectAndRadius(
        rect.deflate(0.5),
        Radius.circular(extent * 0.28),
      ),
      border,
    );

    final colour = switch (kind) {
      'hero' => palette.accentBright,
      'super-troop' => palette.accentBright,
      'troop' => palette.accentBase,
      _ => palette.textSecondary,
    };
    final fill = Paint()
      ..color = colour.withValues(alpha: isKnown ? 0.9 : 0.45);

    switch (_seed(troopId) % 6) {
      case 0:
        canvas.drawCircle(centre, radiusValue, fill);
      case 1:
        final path = Path()
          ..moveTo(centre.dx, centre.dy - radiusValue)
          ..lineTo(centre.dx + radiusValue, centre.dy + radiusValue * 0.8)
          ..lineTo(centre.dx - radiusValue, centre.dy + radiusValue * 0.8)
          ..close();
        canvas.drawPath(path, fill);
      case 2:
        canvas.drawPath(_polygon(centre, radiusValue, 6), fill);
      case 3:
        final path = Path()
          ..moveTo(centre.dx, centre.dy - radiusValue)
          ..lineTo(centre.dx + radiusValue, centre.dy)
          ..lineTo(centre.dx, centre.dy + radiusValue)
          ..lineTo(centre.dx - radiusValue, centre.dy)
          ..close();
        canvas.drawPath(path, fill);
      case 4:
        final path = Path()
          ..moveTo(centre.dx, centre.dy - radiusValue)
          ..lineTo(centre.dx + radiusValue, centre.dy - radiusValue * 0.4)
          ..lineTo(centre.dx + radiusValue * 0.7, centre.dy + radiusValue)
          ..lineTo(centre.dx - radiusValue * 0.7, centre.dy + radiusValue)
          ..lineTo(centre.dx - radiusValue, centre.dy - radiusValue * 0.4)
          ..close();
        canvas.drawPath(path, fill);
      default:
        final path = Path()
          ..moveTo(centre.dx - radiusValue, centre.dy - radiusValue * 0.5)
          ..lineTo(centre.dx, centre.dy + radiusValue * 0.2)
          ..lineTo(centre.dx + radiusValue, centre.dy - radiusValue * 0.5)
          ..lineTo(centre.dx + radiusValue, centre.dy + radiusValue * 0.1)
          ..lineTo(centre.dx, centre.dy + radiusValue)
          ..lineTo(centre.dx - radiusValue, centre.dy + radiusValue * 0.1)
          ..close();
        canvas.drawPath(path, fill);
    }
  }

  Path _polygon(Offset centre, double radius, int sides) {
    final path = Path();
    for (var index = 0; index < sides; index++) {
      final angle = -math.pi / 2 + index * (2 * math.pi / sides);
      final point = Offset(
        centre.dx + radius * math.cos(angle),
        centre.dy + radius * math.sin(angle),
      );
      if (index == 0) {
        path.moveTo(point.dx, point.dy);
      } else {
        path.lineTo(point.dx, point.dy);
      }
    }
    path.close();
    return path;
  }

  /// A stable, non-negative hash of [value].
  ///
  /// The same identifier always produces the same badge, on every platform
  /// and in every build.
  static int _seed(String value) {
    var hash = 0x811C9DC5;
    for (final unit in value.codeUnits) {
      hash ^= unit;
      hash = (hash * 0x01000193) & 0x7FFFFFFF;
    }
    return hash;
  }

  @override
  bool shouldRepaint(covariant TroopGlyphPainter oldDelegate) =>
      oldDelegate.troopId != troopId ||
      oldDelegate.kind != kind ||
      oldDelegate.palette != palette;
}
