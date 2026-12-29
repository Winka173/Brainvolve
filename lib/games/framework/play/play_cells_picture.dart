import 'dart:math' as math;

import 'package:flutter/material.dart';

/// A drawing made of square cells, as large as its place allows: the filled
/// ones in ink, the others as a faint floor, so rows stay countable.
class CellsPicture extends StatelessWidget {
  const CellsPicture({
    super.key,
    required this.rows,
    required this.columns,
    required this.shade,
    required this.ink,
    this.floor = .1,
    this.mirror,
  });

  /// A shape of its own size in the middle of a [frame] by [frame] floor.
  factory CellsPicture.shape(
    int rows,
    int columns,
    bool Function(int row, int column) filled, {
    Key? key,
    required Color ink,
    required int frame,
  }) {
    final top = (frame - rows) ~/ 2, left = (frame - columns) ~/ 2;
    return CellsPicture(
      key: key,
      rows: frame,
      columns: frame,
      ink: ink,
      floor: .13,
      shade: (r, c) => filled(r - top, c - left) ? 1 : 0,
    );
  }

  final int rows, columns;

  /// How dark a cell is, 0 to 1; 0 leaves the floor.
  final double Function(int row, int column) shade;
  final Color ink;
  final double floor;

  /// A dashed mirror line, from and to in parts of the picture.
  final (Offset, Offset)? mirror;

  @override
  Widget build(BuildContext context) =>
      CustomPaint(size: Size.infinite, painter: _CellsPainter(this));
}

class _CellsPainter extends CustomPainter {
  const _CellsPainter(this.picture);

  final CellsPicture picture;

  @override
  void paint(Canvas canvas, Size size) {
    final CellsPicture(:rows, :columns, :ink) = picture;
    final unit = math.min(size.width / columns, size.height / rows);
    final box = Size(unit * columns, unit * rows);
    final origin = Offset(
      (size.width - box.width) / 2,
      (size.height - box.height) / 2,
    );
    final gap = (unit * .05).clamp(.5, 3.0);
    final radius = Radius.circular(unit * .16);
    for (var r = 0; r < rows; r++) {
      for (var c = 0; c < columns; c++) {
        final shade = picture.shade(r, c);
        canvas.drawRRect(
          RRect.fromRectAndRadius(
            (origin + Offset(c * unit, r * unit) & Size.square(unit)).deflate(
              gap,
            ),
            radius,
          ),
          Paint()
            ..color = ink.withValues(
              alpha: ink.a * (shade > 0 ? shade : picture.floor),
            ),
        );
      }
    }
    if (picture.mirror case (final from, final to)?) {
      Offset at(Offset part) =>
          origin + Offset(part.dx * box.width, part.dy * box.height);
      final a = at(from), b = at(to);
      final pen = Paint()
        ..color = ink
        ..strokeCap = StrokeCap.round
        ..strokeWidth = (box.shortestSide * .022).clamp(1.5, 4.0);
      final dashes = math.max(5, (a - b).distance ~/ 14);
      for (var i = 0; i < dashes; i++) {
        canvas.drawLine(
          Offset.lerp(a, b, (i + .2) / dashes)!,
          Offset.lerp(a, b, (i + .8) / dashes)!,
          pen,
        );
      }
    }
  }

  @override
  bool shouldRepaint(_CellsPainter old) => true;
}
