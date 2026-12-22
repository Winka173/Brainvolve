import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../../l10n/generated/app_localizations.dart';
import 'mental_rotation_rules.dart';

String describeRotationShape(AppLocalizations copy, RotationShape shape) => [
  for (var y = 0; y < shape.height; y++)
    copy.rotationShapeRow(
      y + 1,
      shape.cells
          .where((cell) => cell.$2 == y)
          .map((cell) => cell.$1 + 1)
          .join(', '),
    ),
].join(' ');

class RotationDiagram extends StatelessWidget {
  const RotationDiagram({
    super.key,
    required this.shape,
    required this.columns,
    required this.rows,
    required this.color,
  });

  final RotationShape shape;

  /// The room to draw in, in cells: the same for all shapes of a board, so
  /// their cells are the same size.
  final int columns, rows;
  final Color color;

  @override
  Widget build(BuildContext context) => Center(
    child: AspectRatio(
      aspectRatio: columns / rows,
      child: RepaintBoundary(
        child: CustomPaint(
          painter: _RotationPainter(shape, columns, rows, color),
        ),
      ),
    ),
  );
}

class _RotationPainter extends CustomPainter {
  const _RotationPainter(this.shape, this.columns, this.rows, this.color);

  final RotationShape shape;
  final int columns, rows;
  final Color color;

  @override
  void paint(Canvas canvas, Size size) {
    final unit = math.min(size.width / columns, size.height / rows);
    final left = (size.width - shape.width * unit) / 2;
    final top = (size.height - shape.height * unit) / 2;
    final gap = math.min(1.5, unit * 0.12);
    final radius = Radius.circular(math.min(3, unit * 0.2));
    final paint = Paint()..color = color;
    for (final (x, y) in shape.cells) {
      final tile = Rect.fromLTWH(
        left + x * unit + gap / 2,
        top + y * unit + gap / 2,
        unit - gap,
        unit - gap,
      );
      canvas.drawRRect(RRect.fromRectAndRadius(tile, radius), paint);
    }
  }

  @override
  bool shouldRepaint(_RotationPainter oldDelegate) =>
      shape != oldDelegate.shape ||
      columns != oldDelegate.columns ||
      rows != oldDelegate.rows ||
      color != oldDelegate.color;
}
