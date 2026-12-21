import 'dart:math' as math;

import '../framework/candy_mark.dart';
import 'package:flutter/material.dart';

import '../../l10n/generated/app_localizations.dart';
import 'memory_matrix_rules.dart';

class MemoryMatrixGrid extends StatelessWidget {
  const MemoryMatrixGrid({
    super.key,
    required this.side,
    required this.marked,
    required this.shapes,
    required this.textures,
    this.canChoose,
    this.onChoose,
  });

  final int side;
  final Set<int> marked;
  final Map<int, MatrixShape> shapes;
  final Map<int, MatrixTexture> textures;
  final bool Function(int cell)? canChoose;
  final ValueChanged<int>? onChoose;

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(
      builder: (context, limits) => Align(
        alignment: AlignmentDirectional.centerStart,
        child: SizedBox.square(
          dimension: math.min(limits.maxWidth, 405.0),
          child: GridView.count(
            padding: EdgeInsets.zero,
            physics: const NeverScrollableScrollPhysics(),
            crossAxisCount: side,
            crossAxisSpacing: 4,
            mainAxisSpacing: 4,
            children: [
              for (var cell = 0; cell < side * side; cell++)
                _cell(context, cell),
            ],
          ),
        ),
      ),
    );
  }

  Widget _cell(BuildContext context, int cell) {
    final copy = AppLocalizations.of(context);
    final colors = Theme.of(context).colorScheme;
    final position = matrixCoordinate(copy, side, cell);
    final occupied = marked.contains(cell);
    final shape = shapes[cell];
    final texture = textures[cell];
    final choose = onChoose;
    final onTap = choose != null && (canChoose?.call(cell) ?? true)
        ? () => choose(cell)
        : null;
    final label = switch ((shape, texture, occupied)) {
      (final MatrixShape s, final MatrixTexture t, _) => copy.memoryMatrixTile(
        position,
        matrixShapeName(copy, s),
        matrixTextureName(copy, t),
      ),
      (final MatrixShape s, null, _) => copy.memoryMatrixShaped(
        position,
        matrixShapeName(copy, s),
      ),
      (null, _, true) => copy.memoryMatrixMarked(position),
      _ => position,
    };
    return Semantics(
      container: true,
      excludeSemantics: true,
      label: label,
      button: choose == null ? null : true,
      enabled: choose == null ? null : onTap != null,
      onTap: onTap,
      child: Material(
        color: occupied ? colors.primaryContainer : colors.surfaceContainerLow,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(10),
          side: BorderSide(
            color: occupied ? colors.primary : colors.outlineVariant,
          ),
        ),
        clipBehavior: Clip.antiAlias,
        child: InkWell(
          onTap: onTap,
          child: Center(
            child: shape != null
                ? MemoryMatrixToken(shape: shape, texture: texture)
                : occupied
                ? Icon(
                    CandyIcons.check,
                    color: colors.onPrimaryContainer,
                    size: 20,
                  )
                : null,
          ),
        ),
      ),
    );
  }
}

class MemoryMatrixToken extends StatelessWidget {
  const MemoryMatrixToken({super.key, required this.shape, this.texture});

  final MatrixShape shape;
  final MatrixTexture? texture;

  @override
  Widget build(BuildContext context) => CustomPaint(
    size: const Size.square(30),
    painter: _Token(
      shape,
      texture ?? MatrixTexture.outline,
      Theme.of(context).colorScheme.onSurface,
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
