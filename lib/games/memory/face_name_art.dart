import 'package:flutter/material.dart';

import 'face_name_rules.dart';

class FictionalPortraitArt extends StatelessWidget {
  const FictionalPortraitArt(this.portrait, {super.key, this.size = 88});

  final FictionalPortrait portrait;
  final double size;

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    return CustomPaint(
      size: Size.square(size),
      painter: _PortraitPainter(portrait, colors),
    );
  }
}

class _PortraitPainter extends CustomPainter {
  const _PortraitPainter(this.portrait, this.colors);

  final FictionalPortrait portrait;
  final ColorScheme colors;

  @override
  void paint(Canvas canvas, Size size) {
    canvas.save();
    canvas.scale(size.width / 100, size.height / 100);
    final stage = RRect.fromRectAndRadius(
      const Rect.fromLTRB(4, 4, 96, 96),
      const Radius.circular(24),
    );
    canvas.clipRRect(stage);
    final tint = switch (portrait.accessory) {
      PortraitAccessory.glasses => colors.tertiaryContainer,
      PortraitAccessory.earrings => colors.primaryContainer,
      PortraitAccessory.headband => colors.secondaryContainer,
      PortraitAccessory.scarf => colors.surfaceContainerHighest,
    };
    final accent = switch (portrait.accessory) {
      PortraitAccessory.glasses => const Color(0xffad6729),
      PortraitAccessory.earrings => const Color(0xffe8b93a),
      PortraitAccessory.headband => const Color(0xffdf5a8d),
      PortraitAccessory.scarf => const Color(0xffa64262),
    };
    const skins = [
      Color(0xfff4bd94),
      Color(0xffca8663),
      Color(0xff9b5d44),
      Color(0xffe8af85),
      Color(0xff754532),
    ];
    const hairs = [
      Color(0xff32283a),
      Color(0xff664534),
      Color(0xff242937),
      Color(0xff643e31),
      Color(0xff443144),
    ];
    final skin =
        skins[(portrait.hair.index + 2 * portrait.accessory.index) %
            skins.length];
    final hair =
        hairs[(portrait.hair.index + portrait.accessory.index) % hairs.length];
    final trace = Paint()
      ..color = colors.onSurface
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.4
      ..strokeJoin = StrokeJoin.round;
    final detail = Paint()
      ..color = ThemeData.estimateBrightnessForColor(skin) == Brightness.dark
          ? const Color(0xfffff0dd)
          : const Color(0xff382b2f)
      ..strokeWidth = 2
      ..strokeCap = StrokeCap.round;

    void fill(Path path, Color color) {
      canvas.drawPath(path, Paint()..color = color);
      canvas.drawPath(path, trace);
    }

    canvas.drawRRect(stage, Paint()..color = tint);
    fill(
      Path()
        ..moveTo(17, 101)
        ..quadraticBezierTo(19, 78, 40, 75)
        ..lineTo(61, 75)
        ..quadraticBezierTo(83, 78, 84, 101)
        ..close(),
      colors.surfaceContainerHigh,
    );
    canvas.drawRRect(
      RRect.fromRectAndRadius(
        const Rect.fromLTRB(42, 66, 58, 84),
        const Radius.circular(7),
      ),
      Paint()..color = skin,
    );

    if (portrait.hair == PortraitHair.bun) {
      canvas.drawCircle(const Offset(59, 22), 13, Paint()..color = hair);
      canvas.drawCircle(const Offset(59, 22), 13, trace);
    }
    if (portrait.hair == PortraitHair.bob) {
      fill(
        Path()
          ..moveTo(28, 40)
          ..quadraticBezierTo(25, 19, 50, 21)
          ..quadraticBezierTo(76, 19, 74, 41)
          ..quadraticBezierTo(74, 58, 79, 71)
          ..quadraticBezierTo(67, 76, 56, 70)
          ..lineTo(42, 70)
          ..quadraticBezierTo(31, 77, 22, 69)
          ..quadraticBezierTo(28, 59, 28, 40)
          ..close(),
        hair,
      );
    }
    if (portrait.hair == PortraitHair.waves) {
      fill(
        Path()
          ..moveTo(28, 37)
          ..quadraticBezierTo(25, 19, 50, 20)
          ..quadraticBezierTo(78, 18, 75, 43)
          ..cubicTo(71, 52, 85, 57, 77, 66)
          ..cubicTo(71, 73, 86, 80, 78, 88)
          ..quadraticBezierTo(70, 93, 57, 76)
          ..lineTo(43, 76)
          ..quadraticBezierTo(26, 95, 19, 85)
          ..cubicTo(15, 76, 30, 73, 23, 64)
          ..cubicTo(17, 55, 32, 51, 28, 37)
          ..close(),
        hair,
      );
    }

    final (left, right, chin) = switch (portrait.shape) {
      PortraitShape.oval => (32.0, 68.0, 75.0),
      PortraitShape.round => (30.0, 70.0, 72.0),
      PortraitShape.angular => (29.0, 71.0, 75.0),
    };
    fill(
      Path()
        ..moveTo(left, 43)
        ..quadraticBezierTo(left, 28, 50, 28)
        ..quadraticBezierTo(right, 28, right, 43)
        ..lineTo(right - 1, 59)
        ..quadraticBezierTo(right - 3, chin, 50, chin)
        ..quadraticBezierTo(left + 3, chin, left + 1, 59)
        ..close(),
      skin,
    );

    switch (portrait.hair) {
      case PortraitHair.crop || PortraitHair.bun:
        fill(
          Path()
            ..moveTo(left - 1, 43)
            ..cubicTo(left - 3, 18, right + 3, 19, right + 2, 44)
            ..quadraticBezierTo(58, 32, 47, 32)
            ..quadraticBezierTo(43, 40, left - 1, 43)
            ..close(),
          hair,
        );
      case PortraitHair.bob:
        fill(
          Path()
            ..moveTo(left - 4, 54)
            ..cubicTo(left - 7, 19, right + 9, 14, right + 3, 47)
            ..quadraticBezierTo(59, 34, 48, 34)
            ..quadraticBezierTo(44, 42, left + 1, 45)
            ..lineTo(left - 4, 54)
            ..close(),
          hair,
        );
      case PortraitHair.curls:
        for (final (x, y, radius) in [
          (34.0, 34.0, 7.0),
          (43.0, 29.0, 9.0),
          (53.0, 27.0, 9.0),
          (63.0, 30.0, 8.0),
          (69.0, 36.0, 7.0),
        ]) {
          canvas.drawCircle(Offset(x, y), radius, Paint()..color = hair);
          canvas.drawCircle(Offset(x, y), radius, trace);
        }
      case PortraitHair.waves:
        fill(
          Path()
            ..moveTo(left - 4, 47)
            ..cubicTo(left - 4, 21, right + 8, 17, right + 5, 45)
            ..cubicTo(62, 33, 57, 44, 47, 35)
            ..cubicTo(41, 32, 35, 44, left - 4, 47)
            ..close(),
          hair,
        );
        final highlight = Paint()
          ..color = Color.lerp(hair, Colors.white, .56)!
          ..style = PaintingStyle.stroke
          ..strokeWidth = 1.7
          ..strokeCap = StrokeCap.round;
        canvas.drawPath(
          Path()
            ..moveTo(left + 2, 34)
            ..cubicTo(42, 23, 48, 27, 52, 31)
            ..quadraticBezierTo(59, 36, right - 1, 33),
          highlight,
        );
    }

    for (final x in [42.0, 58.0]) {
      canvas.drawCircle(Offset(x, 49), 1.8, detail);
    }
    canvas.drawArc(
      const Rect.fromLTRB(44, 55, 56, 64),
      0.20,
      2.74,
      false,
      Paint()
        ..color = detail.color
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1.5,
    );

    switch (portrait.accessory) {
      case PortraitAccessory.glasses:
        final frames = Paint()
          ..color = detail.color
          ..style = PaintingStyle.stroke
          ..strokeWidth = 1.5;
        canvas.drawLine(const Offset(48, 48), const Offset(52, 48), frames);
        for (final x in [42.0, 58.0]) {
          canvas.drawCircle(Offset(x, 49), 6.2, frames);
        }
      case PortraitAccessory.earrings:
        for (final x in [30.0, 70.0]) {
          canvas.drawCircle(Offset(x, 59), 3.5, Paint()..color = accent);
          canvas.drawCircle(Offset(x, 59), 3.5, trace);
        }
      case PortraitAccessory.headband:
        canvas.drawPath(
          Path()
            ..moveTo(31, 38)
            ..quadraticBezierTo(50, 21, 69, 37),
          Paint()
            ..color = accent
            ..style = PaintingStyle.stroke
            ..strokeWidth = 4.5
            ..strokeCap = StrokeCap.round,
        );
      case PortraitAccessory.scarf:
        fill(
          Path()
            ..moveTo(38, 74)
            ..quadraticBezierTo(48, 81, 62, 74)
            ..lineTo(64, 80)
            ..lineTo(57, 84)
            ..lineTo(58, 96)
            ..lineTo(48, 91)
            ..lineTo(49, 84)
            ..lineTo(39, 80)
            ..close(),
          accent,
        );
    }
    canvas.restore();
  }

  @override
  bool shouldRepaint(_PortraitPainter oldDelegate) =>
      portrait.id != oldDelegate.portrait.id || colors != oldDelegate.colors;
}
