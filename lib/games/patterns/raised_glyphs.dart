import 'dart:math' as math;

import 'package:flutter/material.dart';

import 'pattern_matrix_rules.dart';

/// The one to three shapes of a [PatternTile] as large thick shapes for a
/// play piece: stacked down a tall piece, side by side on a wide one.
class RaisedGlyphs extends StatelessWidget {
  const RaisedGlyphs(this.tile, this.ink, {super.key, required this.usesFill});

  final PatternTile tile;
  final Color ink;

  /// Whether outline, solid and dotted mean something in this round;
  /// otherwise every shape is solid.
  final bool usesFill;

  @override
  Widget build(BuildContext context) => CustomPaint(
    size: Size.infinite,
    painter: _RaisedGlyphsPainter(tile, ink, usesFill),
  );
}

class _RaisedGlyphsPainter extends CustomPainter {
  const _RaisedGlyphsPainter(this.tile, this.ink, this.usesFill);

  final PatternTile tile;
  final Color ink;
  final bool usesFill;

  static Path _shape(int symbol, Offset c, double r) => switch (symbol) {
    0 => Path()..addOval(Rect.fromCircle(center: c, radius: r)),
    1 =>
      Path()..addPolygon([
        c + Offset(0, -r),
        c + Offset(r * 1.08, r * .86),
        c + Offset(-r * 1.08, r * .86),
      ], true),
    _ =>
      Path()..addRRect(
        RRect.fromRectAndRadius(
          Rect.fromCircle(center: c, radius: r * .9),
          Radius.circular(r * .16),
        ),
      ),
  };

  @override
  void paint(Canvas canvas, Size size) {
    final count = tile.count + 1;
    final fill = usesFill ? tile.mark : 1;
    final w = size.width, h = size.height;
    final tall = h > w * 1.2;
    final (along, across) = tall ? (h, w) : (w, h);
    final raise = (size.shortestSide * .05).clamp(2.0, 6.0);
    final r = math.min(
      across * [.34, .29, .25][count - 1],
      along * [.36, .185, .122][count - 1],
    );
    final pitch = r * 2.36 + (tall ? raise * 1.3 : 0);
    final solid = fill == 1;
    final weight = r * .34;
    Paint pen(Color color) => Paint()
      ..color = color
      ..strokeJoin = StrokeJoin.round
      ..style = solid ? PaintingStyle.fill : PaintingStyle.stroke
      ..strokeWidth = weight;
    // A dark shape gets a lighter side, or a circle would read as an oval.
    final side = ink.computeLuminance() < .1
        ? Color.lerp(ink, const Color(0xffffffff), .3)!
        : const Color(0xffb9c2cc);
    for (var i = 0; i < count; i++) {
      final step = (i - (count - 1) / 2) * pitch;
      final c =
          size.center(Offset.zero) + (tall ? Offset(0, step) : Offset(step, 0));
      final path = _shape(tile.symbol, c, solid ? r : r - weight / 2);
      for (var y = raise / 2; y > -raise / 2; y -= 1) {
        canvas.drawPath(path.shift(Offset(0, y)), pen(side));
      }
      canvas.drawPath(path.shift(Offset(0, -raise / 2)), pen(ink));
      if (fill == 2) {
        // Dotted: one bold dot inside the outline.
        canvas.drawCircle(
          c + Offset(0, tile.symbol == 1 ? r * .22 : -raise / 2),
          r * .24,
          Paint()..color = ink,
        );
      }
    }
  }

  @override
  bool shouldRepaint(_RaisedGlyphsPainter old) =>
      old.tile != tile || old.ink != ink || old.usesFill != usesFill;
}
