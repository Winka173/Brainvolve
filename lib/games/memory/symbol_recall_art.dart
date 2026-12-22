import 'package:flutter/material.dart';

import 'symbol_recall_rules.dart';

class RecallGlyphArt extends StatelessWidget {
  const RecallGlyphArt(this.glyph, {super.key, required this.size})
    : ink = null;

  const RecallGlyphArt.ink(
    this.glyph, {
    super.key,
    required this.size,
    required Color this.ink,
  });

  final Color? ink;

  final RecallGlyph glyph;
  final double size;

  @override
  Widget build(BuildContext context) => CustomPaint(
    size: Size.square(size),
    painter: _GlyphPainter(
      glyph,
      ink ?? Theme.of(context).colorScheme.onPrimaryContainer,
    ),
  );
}

class _GlyphPainter extends CustomPainter {
  const _GlyphPainter(this.glyph, this.ink);

  final RecallGlyph glyph;
  final Color ink;

  @override
  void paint(Canvas canvas, Size size) {
    canvas.save();
    canvas.scale(size.width / 64, size.height / 64);
    final outline = Paint()
      ..color = ink
      ..style = PaintingStyle.stroke
      ..strokeWidth = 3.6
      ..strokeCap = StrokeCap.round
      ..strokeJoin = StrokeJoin.round;
    Path polygon(List<Offset> points) => Path()..addPolygon(points, true);
    final shape = switch (glyph.shape) {
      GlyphShape.ring => Path()..addOval(const Rect.fromLTRB(11, 11, 53, 53)),
      GlyphShape.spike => polygon(const [
        Offset(32, 10),
        Offset(56, 53),
        Offset(8, 53),
      ]),
      GlyphShape.square => polygon(const [
        Offset(11, 11),
        Offset(53, 11),
        Offset(53, 53),
        Offset(11, 53),
      ]),
      GlyphShape.rhombus => polygon(const [
        Offset(32, 8),
        Offset(56, 32),
        Offset(32, 56),
        Offset(8, 32),
      ]),
      GlyphShape.cross => polygon(const [
        Offset(22, 10),
        Offset(42, 10),
        Offset(42, 22),
        Offset(54, 22),
        Offset(54, 42),
        Offset(42, 42),
        Offset(42, 54),
        Offset(22, 54),
        Offset(22, 42),
        Offset(10, 42),
        Offset(10, 22),
        Offset(22, 22),
      ]),
      GlyphShape.arch =>
        Path()
          ..moveTo(10, 54)
          ..lineTo(10, 35)
          ..cubicTo(10, 5, 54, 5, 54, 35)
          ..lineTo(54, 54)
          ..close(),
    };
    canvas.drawPath(shape, outline);
    final y = glyph.shape == GlyphShape.spike ? 40.0 : 32.0;
    switch (glyph.detail) {
      case GlyphDetail.dot:
        canvas.drawCircle(Offset(32, y), 3.4, Paint()..color = ink);
      case GlyphDetail.split:
        canvas.drawLine(Offset(23, y - 2.5), Offset(29, y - 2.5), outline);
        canvas.drawLine(Offset(34, y + 2.5), Offset(40, y + 2.5), outline);
      case GlyphDetail.slash:
        canvas.drawLine(Offset(26, y + 6), Offset(38, y - 6), outline);
    }
    canvas.restore();
  }

  @override
  bool shouldRepaint(_GlyphPainter oldDelegate) =>
      glyph != oldDelegate.glyph || ink != oldDelegate.ink;
}
