import 'dart:math' as math;

import 'package:flutter/material.dart';

import 'object_recall_rules.dart';

/// Original line illustrations. Fill, silhouette and printed marks all remain
/// independently visible when the theme loses its hue.
class RecallObjectArt extends StatelessWidget {
  const RecallObjectArt(this.object, {super.key});

  final RecallObject object;

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    final fill = switch (object.family.index % 3) {
      0 => colors.primaryContainer,
      1 => colors.tertiaryContainer,
      _ => colors.secondaryContainer,
    };
    return CustomPaint(
      size: const Size(76, 62),
      painter: _ObjectPainter(
        object.family,
        object.mark,
        fill,
        colors.onSurface,
      ),
    );
  }
}

class _ObjectPainter extends CustomPainter {
  const _ObjectPainter(this.family, this.mark, this.fill, this.ink);

  final RecallFamily family;
  final RecallMark mark;
  final Color fill;
  final Color ink;

  @override
  void paint(Canvas canvas, Size size) {
    canvas.save();
    canvas.scale(size.width / 96, size.height / 80);
    final body = Paint()..color = fill;
    final edge = Paint()
      ..color = ink
      ..style = PaintingStyle.stroke
      ..strokeWidth = 2.6
      ..strokeJoin = StrokeJoin.round
      ..strokeCap = StrokeCap.round;
    final detail = Paint()
      ..color = ink
      ..strokeWidth = 2.4
      ..strokeCap = StrokeCap.round;

    void draw(Path path) {
      canvas.drawPath(path, body);
      canvas.drawPath(path, edge);
    }

    void line(double x, double y, double toX, double toY) =>
        canvas.drawLine(Offset(x, y), Offset(toX, toY), edge);

    Offset marking;
    switch (family) {
      case RecallFamily.cup:
        canvas.drawRRect(
          RRect.fromRectAndRadius(
            const Rect.fromLTRB(60, 29, 79, 48),
            const Radius.circular(8),
          ),
          edge,
        );
        draw(
          Path()
            ..moveTo(23, 25)
            ..lineTo(66, 25)
            ..lineTo(63, 52)
            ..quadraticBezierTo(61, 63, 52, 63)
            ..lineTo(37, 63)
            ..quadraticBezierTo(27, 63, 26, 53)
            ..close(),
        );
        line(17, 68, 72, 68);
        marking = const Offset(44, 44);
      case RecallFamily.boat:
        draw(
          Path()
            ..moveTo(43, 13)
            ..lineTo(43, 48)
            ..lineTo(24, 48)
            ..close(),
        );
        draw(
          Path()
            ..moveTo(49, 18)
            ..lineTo(70, 48)
            ..lineTo(49, 48)
            ..close(),
        );
        draw(
          Path()
            ..moveTo(17, 52)
            ..lineTo(82, 52)
            ..lineTo(72, 69)
            ..lineTo(28, 69)
            ..close(),
        );
        marking = const Offset(48, 60);
      case RecallFamily.lantern:
        canvas.drawArc(
          const Rect.fromLTRB(39, 8, 57, 26),
          -math.pi,
          math.pi,
          false,
          edge,
        );
        draw(
          Path()
            ..moveTo(27, 27)
            ..lineTo(35, 20)
            ..lineTo(61, 20)
            ..lineTo(69, 27)
            ..lineTo(69, 58)
            ..lineTo(63, 66)
            ..lineTo(33, 66)
            ..lineTo(27, 58)
            ..close(),
        );
        line(27, 31, 69, 31);
        line(28, 55, 68, 55);
        marking = const Offset(48, 43);
      case RecallFamily.kite:
        canvas.drawPath(
          Path()
            ..moveTo(48, 57)
            ..quadraticBezierTo(42, 64, 50, 68)
            ..quadraticBezierTo(56, 72, 47, 76),
          edge,
        );
        draw(
          Path()
            ..moveTo(48, 9)
            ..lineTo(73, 32)
            ..lineTo(48, 60)
            ..lineTo(23, 32)
            ..close(),
        );
        line(23, 32, 73, 32);
        marking = const Offset(48, 40);
      case RecallFamily.leaf:
        draw(
          Path()
            ..moveTo(23, 60)
            ..cubicTo(14, 24, 49, 15, 76, 15)
            ..cubicTo(76, 49, 58, 69, 23, 60)
            ..close(),
        );
        line(18, 68, 31, 55);
        marking = const Offset(50, 39);
      case RecallFamily.fish:
        draw(
          Path()
            ..moveTo(20, 40)
            ..quadraticBezierTo(39, 13, 68, 35)
            ..lineTo(82, 24)
            ..lineTo(82, 57)
            ..lineTo(68, 47)
            ..quadraticBezierTo(43, 68, 20, 40)
            ..close(),
        );
        canvas.drawCircle(const Offset(33, 37), 2.4, detail);
        marking = const Offset(51, 41);
      case RecallFamily.car:
        draw(
          Path()
            ..moveTo(18, 56)
            ..lineTo(18, 41)
            ..lineTo(28, 38)
            ..lineTo(36, 26)
            ..lineTo(59, 26)
            ..lineTo(68, 38)
            ..lineTo(78, 42)
            ..lineTo(78, 56)
            ..close(),
        );
        line(29, 38, 67, 38);
        for (final x in [32.0, 64.0]) {
          canvas.drawCircle(Offset(x, 57), 6, body);
          canvas.drawCircle(Offset(x, 57), 6, edge);
        }
        marking = const Offset(48, 47);
      case RecallFamily.cap:
        draw(
          Path()
            ..moveTo(19, 52)
            ..lineTo(20, 44)
            ..cubicTo(21, 19, 60, 16, 67, 44)
            ..quadraticBezierTo(86, 45, 84, 52)
            ..quadraticBezierTo(79, 58, 19, 52)
            ..close(),
        );
        line(20, 47, 66, 47);
        marking = const Offset(42, 38);
    }

    switch (mark) {
      case RecallMark.bars:
        for (final y in [-2.4, 2.4]) {
          canvas.drawLine(
            marking.translate(-7, y),
            marking.translate(7, y),
            detail,
          );
        }
      case RecallMark.dots:
        for (final x in [-6.0, 0.0, 6.0]) {
          canvas.drawCircle(marking.translate(x, 0), 1.65, detail);
        }
      case RecallMark.chevron:
        final tip = marking.translate(0, 3);
        canvas.drawLine(marking.translate(-7, -3), tip, detail);
        canvas.drawLine(tip, marking.translate(7, -3), detail);
    }
    canvas.restore();
  }

  @override
  bool shouldRepaint(_ObjectPainter oldDelegate) =>
      family != oldDelegate.family ||
      mark != oldDelegate.mark ||
      fill != oldDelegate.fill ||
      ink != oldDelegate.ink;
}
