import 'package:flutter/material.dart';

import '../../l10n/generated/app_localizations.dart';
import 'memory_matrix_rules.dart';

class MemoryMatrixToken extends StatelessWidget {
  const MemoryMatrixToken({
    super.key,
    required this.shape,
    this.ink,
    this.texture,
  });

  /// The theme's own ink unless given.
  final Color? ink;

  final MatrixShape shape;
  final MatrixTexture? texture;

  @override
  Widget build(BuildContext context) => CustomPaint(
    size: const Size.square(30),
    painter: _Token(
      shape,
      texture ?? MatrixTexture.outline,
      ink ?? Theme.of(context).colorScheme.onSurface,
    ),
  );
}

class _Token extends CustomPainter {
  const _Token(this.shape, this.texture, this.color);

  final MatrixShape shape;
  final MatrixTexture texture;
  final Color color;

  @override
  void paint(Canvas canvas, Size size) {
    final width = size.width;
    final height = size.height;
    final frame = Rect.fromLTWH(
      width * .14,
      height * .14,
      width * .72,
      height * .72,
    );
    final outline = switch (shape) {
      MatrixShape.circle => Path()..addOval(frame),
      MatrixShape.square =>
        Path()
          ..addRRect(RRect.fromRectAndRadius(frame, const Radius.circular(2))),
      MatrixShape.triangle =>
        Path()
          ..moveTo(width * .5, frame.top)
          ..lineTo(frame.right, frame.bottom)
          ..lineTo(frame.left, frame.bottom)
          ..close(),
      MatrixShape.diamond =>
        Path()
          ..moveTo(width * .5, frame.top)
          ..lineTo(frame.right, height * .5)
          ..lineTo(width * .5, frame.bottom)
          ..lineTo(frame.left, height * .5)
          ..close(),
    };
    final ink = Paint()..color = color;
    switch (texture) {
      case MatrixTexture.outline:
        break;
      case MatrixTexture.solid:
        canvas.drawPath(outline, ink);
      case MatrixTexture.stripes:
        canvas.save();
        canvas.clipPath(outline);
        for (var x = -height; x < width; x += 5) {
          canvas.drawLine(
            Offset(x, height),
            Offset(x + height, 0),
            ink..strokeWidth = 1.5,
          );
        }
        canvas.restore();
      case MatrixTexture.dots:
        canvas.save();
        canvas.clipPath(outline);
        for (double x = 6; x < width; x += 6) {
          for (double y = 6; y < height; y += 6) {
            canvas.drawCircle(Offset(x, y), 1.3, ink);
          }
        }
        canvas.restore();
    }
    canvas.drawPath(
      outline,
      ink
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1.7,
    );
  }

  @override
  bool shouldRepaint(_Token oldDelegate) =>
      oldDelegate.shape != shape ||
      oldDelegate.texture != texture ||
      oldDelegate.color != color;
}

String matrixCoordinate(AppLocalizations copy, int side, int cell) =>
    copy.memoryPathCoordinate(cell ~/ side + 1, cell % side + 1);

String matrixShapeName(AppLocalizations copy, MatrixShape shape) =>
    switch (shape) {
      MatrixShape.circle => copy.dualMemoryCircle,
      MatrixShape.square => copy.dualMemorySquare,
      MatrixShape.triangle => copy.dualMemoryTriangle,
      MatrixShape.diamond => copy.dualMemoryDiamond,
    };

String matrixTextureName(AppLocalizations copy, MatrixTexture texture) =>
    switch (texture) {
      MatrixTexture.outline => copy.memoryMatrixOutline,
      MatrixTexture.stripes => copy.memoryMatrixStripes,
      MatrixTexture.dots => copy.memoryMatrixDots,
      MatrixTexture.solid => copy.memoryMatrixSolid,
    };
