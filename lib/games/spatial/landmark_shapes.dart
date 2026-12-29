import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../../l10n/generated/app_localizations.dart';
import 'object_orientation_rules.dart';

export 'object_orientation_rules.dart' show LandmarkShape;

String shapeName(AppLocalizations copy, LandmarkShape shape) => switch (shape) {
  LandmarkShape.star => copy.objectOrientationStar,
  LandmarkShape.circle => copy.objectOrientationCircle,
  LandmarkShape.square => copy.objectOrientationSquare,
  LandmarkShape.triangle => copy.objectOrientationTriangle,
  LandmarkShape.diamond => copy.objectOrientationDiamond,
};

/// Outline of a landmark centred on [c] with radius [r].
Path landmarkPath(LandmarkShape shape, Offset c, double r) => switch (shape) {
  LandmarkShape.circle =>
    Path()..addOval(Rect.fromCircle(center: c, radius: r)),
  LandmarkShape.square =>
    Path()
      ..addRect(Rect.fromCenter(center: c, width: r * 1.7, height: r * 1.7)),
  LandmarkShape.triangle =>
    Path()..addPolygon([
      c + Offset(0, -r),
      c + Offset(r * .95, r * .75),
      c + Offset(-r * .95, r * .75),
    ], true),
  LandmarkShape.diamond =>
    Path()..addPolygon([
      c + Offset(0, -r),
      c + Offset(r, 0),
      c + Offset(0, r),
      c + Offset(-r, 0),
    ], true),
  LandmarkShape.star =>
    Path()..addPolygon([
      for (var point = 0; point < 10; point++)
        c +
            Offset.fromDirection(
              -math.pi / 2 + point * math.pi / 5,
              point.isEven ? r * 1.1 : r * .45,
            ),
    ], true),
};

/// Colours keyed by shape, so shape and colour both identify a landmark.
Color landmarkColor(ColorScheme colors, LandmarkShape shape) => [
  colors.tertiary,
  colors.secondary,
  colors.error,
  colors.primary,
  colors.onSurfaceVariant,
][shape.index];

class LandmarkIcon extends StatelessWidget {
  const LandmarkIcon(this.shape, {super.key, this.size = 22, this.color});
  final LandmarkShape shape;

  /// One ink on play pieces; the shape's own colour elsewhere.
  final Color? color;
  final double size;

  @override
  Widget build(BuildContext context) => SizedBox.square(
    dimension: size,
    child: CustomPaint(
      painter: _LandmarkPainter(shape, Theme.of(context).colorScheme, color),
    ),
  );
}

class _LandmarkPainter extends CustomPainter {
  _LandmarkPainter(this.shape, this.colors, this.color);
  final LandmarkShape shape;
  final ColorScheme colors;
  final Color? color;

  @override
  void paint(Canvas canvas, Size size) => canvas.drawPath(
    landmarkPath(shape, size.center(Offset.zero), size.shortestSide * .42),
    Paint()..color = color ?? landmarkColor(colors, shape),
  );

  @override
  bool shouldRepaint(_LandmarkPainter oldDelegate) =>
      oldDelegate.shape != shape ||
      oldDelegate.colors != colors ||
      oldDelegate.color != color;
}
