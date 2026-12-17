import 'dart:math' as math;

import 'package:flutter/material.dart';

import 'garden_layout.dart';

class GardenArt extends StatelessWidget {
  const GardenArt({
    super.key,
    required this.decor,
    this.turned = false,
    this.growth = 1,
  });

  final GardenDecor decor;
  final bool turned;

  /// 0 to 1 while a freshly placed item grows: fern fronds unfurl and
  /// flower stems rise and open their petals.
  final double growth;

  @override
  Widget build(BuildContext context) => ExcludeSemantics(
    child: CustomPaint(painter: _GardenPainter(decor, turned, growth)),
  );
}

class _GardenPainter extends CustomPainter {
  const _GardenPainter(this.decor, this.turned, this.growth);

  final GardenDecor decor;
  final bool turned;
  final double growth;

  @override
  void paint(Canvas canvas, Size size) {
    final scale = size.shortestSide / 100;
    if (scale <= 0) return;
    canvas.save();
    canvas.translate(size.width / 2, size.height / 2);
    canvas.scale(scale);
    if (turned) canvas.rotate(math.pi / 2);
    final paint = Paint()..isAntiAlias = true;

    void oval(double x, double y, double width, double height, Color color) {
      paint.color = color;
      canvas.drawOval(
        Rect.fromCenter(center: Offset(x, y), width: width, height: height),
        paint,
      );
    }

    switch (decor) {
      case GardenDecor.fern:
        oval(-1, 22, 75, 34, const Color(0xff24372e).withValues(alpha: .24));
        for (final branch in [-1.0, -.5, 0.0, .5, 1.0]) {
          final full = Offset(branch * 36, -31 + branch.abs() * 15);
          final end = Offset.lerp(const Offset(0, 23), full, growth)!;
          final branchPath = Path()
            ..moveTo(0, 23)
            ..quadraticBezierTo(end.dx * .15, 3, end.dx, end.dy);
          paint
            ..style = PaintingStyle.stroke
            ..strokeWidth = 2.3
            ..color = const Color(0xff224b36);
          canvas.drawPath(branchPath, paint);
          paint.style = PaintingStyle.fill;
          for (var step = 0; step < 4; step++) {
            final t = (step + 1) / 5;
            final x = (end.dx * t * t);
            final y = 23 + (end.dy - 23) * t;
            oval(x - 5, y, 12 - t * 3, 5, const Color(0xff42794e));
            oval(x + 5, y - 4, 12 - t * 3, 6, const Color(0xff72ac63));
          }
          oval(end.dx, end.dy, 7, 5, const Color(0xff8fbe74));
        }
      case GardenDecor.stone:
        oval(0, 20, 83, 35, const Color(0xff23332c).withValues(alpha: .24));
        oval(-16, 10, 46, 33, const Color(0xff64767b));
        oval(17, 12, 43, 29, const Color(0xff8d9792));
        oval(2, -11, 47, 36, const Color(0xffa1a9a2));
        oval(1, -16, 32, 15, const Color(0xffc2c6b6));
        oval(-23, 3, 18, 7, const Color(0xff9caaa5));
        oval(22, 7, 20, 9, const Color(0xffbbc1b5));
      case GardenDecor.flowers:
        oval(0, 22, 82, 28, const Color(0xff26492f).withValues(alpha: .24));
        final stems = [
          const Offset(-24, -2),
          const Offset(2, -20),
          const Offset(24, 4),
        ];
        paint
          ..color = const Color(0xff305d3a)
          ..strokeCap = StrokeCap.round
          ..strokeWidth = 3;
        // Stems rise over the first half of the growth, petals open after.
        final rise = (growth * 2).clamp(0.0, 1.0);
        final open = ((growth - .4) / .6).clamp(0.0, 1.0);
        for (final (index, stem) in stems.indexed) {
          final base = Offset(stem.dx * .54, 25);
          stems[index] = Offset.lerp(base, stem, rise)!;
          canvas.drawLine(base, stems[index], paint);
        }
        final colors = [
          const Color(0xffdc9a91),
          const Color(0xffedd2a0),
          const Color(0xffc09abc),
        ];
        for (final (index, center) in stems.indexed) {
          if (open == 0) continue;
          for (var petal = 0; petal < 5; petal++) {
            final angle = petal * math.pi * 2 / 5;
            oval(
              center.dx + 7 * open * math.cos(angle),
              center.dy + 7 * open * math.sin(angle),
              11 * open,
              11 * open,
              colors[index],
            );
          }
          oval(center.dx, center.dy, 7, 7, const Color(0xff714a4e));
        }
      case GardenDecor.pond:
        oval(1, 6, 92, 72, const Color(0xff65796b));
        oval(0, 2, 86, 64, const Color(0xff558d96));
        oval(-2, 0, 69, 48, const Color(0xff73b0aa));
        oval(-19, -9, 24, 10, const Color(0xffa8ceba));
        oval(11, 10, 37, 3, const Color(0xffb3d5ca));
        oval(13, 19, 24, 2, const Color(0xffb3d5ca));
        oval(-16, 13, 17, 10, const Color(0xff49795a));
        oval(-19, 10, 6, 5, const Color(0xffdda7af));
    }
    canvas.restore();
  }

  @override
  bool shouldRepaint(_GardenPainter oldDelegate) =>
      decor != oldDelegate.decor ||
      turned != oldDelegate.turned ||
      growth != oldDelegate.growth;
}
