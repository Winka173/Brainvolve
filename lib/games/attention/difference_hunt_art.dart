import 'package:flutter/material.dart';

import 'difference_hunt_rules.dart';

class GardenSceneIcon extends StatelessWidget {
  const GardenSceneIcon(this.tile, {super.key});

  final SceneTile tile;

  @override
  Widget build(BuildContext context) =>
      CustomPaint(size: Size.infinite, painter: _GardenScenePainter(tile));
}

class _GardenScenePainter extends CustomPainter {
  const _GardenScenePainter(this.tile);

  static const _ink = Color(0xff14213d);
  static const _leaf = Color(0xff2f9c86);
  static const _accent = Color(0xfff07b2a);
  static const _shade = Color(0xffd3dbe6);
  static const _light = Color(0xfffbf6ea);

  final SceneTile tile;

  @override
  void paint(Canvas canvas, Size size) {
    canvas.save();
    final scale = size.shortestSide / 56;
    canvas.translate(
      (size.width - 56 * scale) / 2,
      (size.height - 56 * scale) / 2,
    );
    canvas.scale(scale);
    final outline = Paint()
      ..color = _ink
      ..strokeWidth = 2.2
      ..strokeCap = StrokeCap.round
      ..style = PaintingStyle.stroke;
    final leaf = Paint()..color = _leaf;
    final accent = Paint()..color = _accent;
    final shadow = Paint()..color = _shade;
    canvas.drawOval(const Rect.fromLTWH(8, 42, 40, 9), shadow);
    switch (tile.item) {
      case GardenDetail.empty:
        canvas.drawLine(const Offset(25, 44), const Offset(28, 42), outline);
        canvas.drawLine(const Offset(29, 44), const Offset(32, 42), outline);
      case GardenDetail.flowers:
        for (var index = 0; index < tile.detail; index++) {
          final x = _spread(index, tile.detail);
          final y = index.isOdd ? 16.0 : 21.0;
          canvas.drawLine(Offset(x, y + 5), Offset(x - 2, 45), outline);
          canvas.drawOval(Rect.fromLTWH(x - 2, 32, 8, 4), leaf);
          for (final offset in const [
            Offset(-4, 0),
            Offset(0, -4),
            Offset(4, 0),
            Offset(0, 4),
          ]) {
            canvas.drawCircle(Offset(x, y) + offset, 3.0, accent);
          }
          canvas.drawCircle(Offset(x, y), 2, shadow);
        }
      case GardenDetail.stones:
        for (var index = 0; index < tile.detail; index++) {
          final x = _spread(index, tile.detail);
          final shape = Path()
            ..moveTo(x - 8, 42)
            ..lineTo(x - 9, 34)
            ..lineTo(x - 3, (28 - index * 2).toDouble())
            ..lineTo(x + 6, (30 - index * 2).toDouble())
            ..lineTo(x + 9, 39)
            ..lineTo(x + 4, 44)
            ..close();
          canvas.drawPath(shape, shadow);
          canvas.drawPath(shape, outline);
        }
      case GardenDetail.mushrooms:
        canvas.drawRRect(
          RRect.fromRectAndRadius(
            const Rect.fromLTWH(24, 25, 8, 19),
            const Radius.circular(3),
          ),
          leaf,
        );
        final cap = Path()
          ..moveTo(9, 29)
          ..quadraticBezierTo(15, 10, 28, 11)
          ..quadraticBezierTo(43, 11, 48, 29)
          ..quadraticBezierTo(28, 34, 9, 29)
          ..close();
        canvas.drawPath(cap, accent);
        for (var index = 0; index < tile.detail; index++) {
          canvas.drawCircle(
            Offset(_spread(index, tile.detail), 25),
            2.5,
            shadow,
          );
        }
      case GardenDetail.lantern:
        canvas.drawArc(
          const Rect.fromLTWH(23, 6, 10, 12),
          3.14,
          3.14,
          false,
          outline,
        );
        final housing = RRect.fromRectAndRadius(
          const Rect.fromLTWH(14, 15, 28, 28),
          const Radius.circular(4),
        );
        canvas.drawRRect(housing, shadow);
        canvas.drawRRect(housing, outline);
        for (var index = 0; index < tile.detail; index++) {
          final x = 22.0 + (index - (tile.detail - 1) / 2) * 6 + 6;
          canvas.drawRRect(
            RRect.fromRectAndRadius(
              Rect.fromLTWH(x - 1, 22, 2.5, 14),
              const Radius.circular(1.2),
            ),
            accent,
          );
        }
      case GardenDetail.reeds:
        for (var index = 0; index < tile.detail; index++) {
          final x = _spread(index, tile.detail);
          final y = (index == 1 ? 13 : 21).toDouble();
          canvas.drawLine(Offset(x + 2, 44), Offset(x, y), outline);
          canvas.drawOval(Rect.fromLTWH(x - 3, y - 4, 6, 12), accent);
          canvas.drawOval(Rect.fromLTWH(x + 1, 34, 7, 4), leaf);
        }
      case GardenDetail.pond:
        const pond = Rect.fromLTWH(4, 19, 48, 28);
        canvas.drawOval(pond, shadow);
        canvas.drawOval(pond, outline);
        for (var index = 0; index < tile.detail; index++) {
          final x = _spread(index, tile.detail);
          canvas.drawCircle(Offset(x, 33), 4, leaf);
          canvas.drawLine(
            Offset(x, 33),
            Offset(x + 3, 30),
            Paint()
              ..color = _light
              ..strokeWidth = 1.4,
          );
        }
    }
    canvas.restore();
  }

  double _spread(int index, int count) => 28 + (index - (count - 1) / 2) * 12;

  @override
  bool shouldRepaint(covariant _GardenScenePainter old) => old.tile != tile;
}
