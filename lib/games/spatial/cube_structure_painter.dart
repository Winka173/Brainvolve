import 'dart:math' as math;

import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';

import 'cube_counting_rules.dart';

class CubeStructurePainter extends CustomPainter {
  CubeStructurePainter(
    CubeCountingPuzzle puzzle,
    int turn,
    ColorScheme colors, {
    bool showOrientation = false,
  }) : this.heights(
         puzzle.side,
         puzzle.heights,
         turn,
         colors,
         showOrientation: showOrientation,
       );

  CubeStructurePainter.heights(
    this.side,
    this.heights,
    this.turn,
    this.colors, {
    this.showOrientation = false,
    int? scale,
  }) : scale = scale ?? heights.fold(0, (top, h) => h > top ? h : top);

  final int side;
  final List<int> heights;

  /// Number of layers the drawing reserves vertical space for.
  final int scale;
  final int turn;
  final ColorScheme colors;
  final bool showOrientation;

  @override
  void paint(Canvas canvas, Size size) {
    if (size.isEmpty) return;
    final unit = math.min(
      size.width / (side * 2 + 1),
      (size.height - 22) / (scale + side * 0.9),
    );
    final origin = Offset(
      size.width / 2,
      (size.height - (scale + side * 0.9) * unit) / 2 + scale * unit,
    );
    Offset project(int x, int y, int z) =>
        origin + Offset((x - y) * unit, ((x + y) * 0.45 - z) * unit);
    final outline = Paint()
      ..color = colors.outline
      ..style = PaintingStyle.stroke
      ..strokeJoin = StrokeJoin.round
      ..strokeWidth = 1.1;

    void face(List<Offset> corners, Color color) {
      final path = Path()..addPolygon(corners, true);
      canvas.drawPath(path, Paint()..color = color);
      canvas.drawPath(path, outline);
    }

    for (var row = 0; row < side; row++) {
      for (var col = 0; col < side; col++) {
        face([
          project(col, row, 0),
          project(col + 1, row, 0),
          project(col + 1, row + 1, 0),
          project(col, row + 1, 0),
        ], colors.surfaceContainerHighest);
      }
    }
    final base = colors.primaryContainer;
    final top = Color.lerp(base, Colors.white, .45)!;
    final left = base;
    final right = Color.lerp(base, colors.primary, .38)!;
    for (var depth = 0; depth <= 2 * (side - 1); depth++) {
      for (var row = 0; row < side; row++) {
        final col = depth - row;
        if (col < 0 || col >= side) continue;
        final h = heights[rotatedCubeIndex(side, row, col, turn)];
        for (var z = 1; z <= h; z++) {
          final a = project(col, row, z);
          final b = project(col + 1, row, z);
          final c = project(col + 1, row + 1, z);
          final d = project(col, row + 1, z);
          final e = project(col + 1, row, z - 1);
          final f = project(col + 1, row + 1, z - 1);
          final g = project(col, row + 1, z - 1);
          // One light from the upper left: bright top, mid left, dark right.
          face([d, c, f, g], left);
          face([b, c, f, e], right);
          face([a, b, c, d], top);
        }
      }
    }
    if (showOrientation) {
      final edges = [
        (project(0, side, 0), project(side, side, 0)),
        (project(side, 0, 0), project(side, side, 0)),
        (project(0, 0, 0), project(side, 0, 0)),
        (project(0, 0, 0), project(0, side, 0)),
      ];
      final (frontStart, frontFinish) = edges[(4 - turn % 4) % 4];
      canvas.drawLine(
        frontStart,
        frontFinish,
        Paint()
          ..color = colors.primary
          ..strokeWidth = 2.6,
      );
      final (rightStart, rightFinish) = edges[(5 - turn % 4) % 4];
      final guide = Paint()
        ..color = colors.tertiary
        ..strokeWidth = 2.6;
      for (var dash = 0; dash < 12; dash++) {
        canvas.drawLine(
          Offset.lerp(rightStart, rightFinish, dash / 12)!,
          Offset.lerp(rightStart, rightFinish, (dash + .62) / 12)!,
          guide,
        );
      }
    }
  }

  @override
  bool shouldRepaint(CubeStructurePainter oldDelegate) =>
      oldDelegate.side != side ||
      oldDelegate.scale != scale ||
      !listEquals(oldDelegate.heights, heights) ||
      oldDelegate.turn != turn ||
      oldDelegate.colors != colors ||
      oldDelegate.showOrientation != showOrientation;
}
