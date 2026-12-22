import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../framework/play/play.dart';
import 'three_d_rotation_rules.dart';

class RotationModelPainter extends CustomPainter {
  const RotationModelPainter(this.puzzle, this.rotation, this.face);

  final ThreeDRotationPuzzle puzzle;
  final SpatialRotation rotation;
  final Color face;

  static final _camera = SpatialRotation.around(
    RotationAxis.y,
    -39,
  ).turn(RotationAxis.x, 27);

  static const _faces = <(CubePosition, List<CubePosition>)>[
    ((1, 0, 0), [(1, -1, -1), (1, 1, -1), (1, 1, 1), (1, -1, 1)]),
    ((-1, 0, 0), [(-1, -1, -1), (-1, -1, 1), (-1, 1, 1), (-1, 1, -1)]),
    ((0, 1, 0), [(-1, 1, -1), (-1, 1, 1), (1, 1, 1), (1, 1, -1)]),
    ((0, -1, 0), [(-1, -1, -1), (1, -1, -1), (1, -1, 1), (-1, -1, 1)]),
    ((0, 0, 1), [(-1, -1, 1), (1, -1, 1), (1, 1, 1), (-1, 1, 1)]),
    ((0, 0, -1), [(-1, -1, -1), (-1, 1, -1), (1, 1, -1), (1, -1, -1)]),
  ];

  @override
  void paint(Canvas canvas, Size size) {
    final view = _camera * rotation;
    final cells = puzzle.cells.toSet();
    final radius = cells
        .map((cell) {
          final (x, y, z) = cell;
          return math.sqrt(x * x + y * y + z * z);
        })
        .reduce(math.max);
    final scale = (size.shortestSide - 12) / (2 * (radius + 1.75));
    final center = size.center(Offset.zero);
    final surfaces = <(Path, double, double)>[];
    for (final (x, y, z) in cells) {
      for (final ((nx, ny, nz), face) in _faces) {
        final (_, _, visibility) = view.transform((
          nx.toDouble(),
          ny.toDouble(),
          nz.toDouble(),
        ));
        if (visibility < 1e-6 ||
            cells.contains((x + 2 * nx, y + 2 * ny, z + 2 * nz))) {
          continue;
        }
        final points = [
          for (final (dx, dy, dz) in face)
            view.transform((
              (x + dx).toDouble(),
              (y + dy).toDouble(),
              (z + dz).toDouble(),
            )),
        ];
        final path = Path()
          ..addPolygon([
            for (final (u, v, _) in points)
              center + Offset(u * scale, -v * scale),
          ], true);
        final depth = points.fold(0.0, (sum, point) => sum + point.$3) / 4;
        final normal = view.transform((
          nx.toDouble(),
          ny.toDouble(),
          nz.toDouble(),
        ));
        final light =
            (0.5 + 0.34 * normal.$2 - 0.24 * normal.$1 + 0.15 * normal.$3)
                .clamp(0.0, 1.0);
        surfaces.add((path, depth, light));
      }
    }
    surfaces.sort((a, b) => a.$2.compareTo(b.$2));
    final ink = Paint();
    final edges = Paint()
      ..style = PaintingStyle.stroke
      ..color = PlayTone.onFace
      ..strokeWidth = 2
      ..strokeJoin = StrokeJoin.round;
    for (final (path, _, light) in surfaces) {
      ink.color = Color.lerp(
        PlayTone.edge(face),
        Color.lerp(face, Colors.white, .35),
        light,
      )!;
      canvas.drawPath(path, ink);
      canvas.drawPath(path, edges);
    }
  }

  @override
  bool shouldRepaint(RotationModelPainter oldDelegate) =>
      puzzle != oldDelegate.puzzle ||
      rotation.distance(oldDelegate.rotation) > 0.00001 ||
      face != oldDelegate.face;
}
