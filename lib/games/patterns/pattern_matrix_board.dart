import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../../l10n/generated/app_localizations.dart';
import 'pattern_matrix_rules.dart';

class PatternBoard extends StatelessWidget {
  const PatternBoard({super.key, required this.puzzle, required this.reveal});

  final PatternPuzzle puzzle;
  final bool reveal;

  @override
  Widget build(BuildContext context) {
    final copy = AppLocalizations.of(context);
    final colors = Theme.of(context).colorScheme;
    return Container(
      padding: const EdgeInsets.all(10),
      decoration: BoxDecoration(
        color: colors.surfaceContainerHighest,
        borderRadius: BorderRadius.circular(24),
      ),
      child: Column(
        children: [
          for (var row = 0; row < 3; row++) ...[
            if (row > 0) const SizedBox(height: 6),
            Row(
              children: [
                for (var column = 0; column < 3; column++) ...[
                  if (column > 0) const SizedBox(width: 6),
                  Expanded(child: _cell(copy, colors, row, column)),
                ],
              ],
            ),
          ],
        ],
      ),
    );
  }

  Widget _cell(AppLocalizations copy, ColorScheme colors, int row, int column) {
    final index = row * 3 + column;
    final missing = index == 8;
    final tile = missing
        ? reveal
              ? puzzle.options[puzzle.answerIndex]
              : null
        : puzzle.clues[index];
    final description = tile == null
        ? copy.patternMissing
        : describePatternTile(copy, tile, puzzle.usesMark);
    final foreground = missing ? colors.onPrimaryContainer : colors.onSurface;
    return Semantics(
      container: true,
      label: copy.patternClue(row + 1, column + 1, description),
      child: ExcludeSemantics(
        child: AspectRatio(
          aspectRatio: 1.25,
          child: DecoratedBox(
            decoration: BoxDecoration(
              color: missing ? colors.primaryContainer : colors.surface,
              border: missing ? Border.all(color: colors.primary) : null,
              borderRadius: BorderRadius.circular(13),
            ),
            child: tile == null
                ? Icon(Icons.question_mark_rounded, color: foreground)
                : PatternGlyphs(
                    tile: tile,
                    color: foreground,
                    usesMark: puzzle.usesMark,
                  ),
          ),
        ),
      ),
    );
  }
}

String describePatternTile(
  AppLocalizations copy,
  PatternTile tile,
  bool marks,
) {
  final symbol = switch (tile.symbol) {
    0 => copy.patternCircle,
    1 => copy.patternTriangle,
    _ => copy.patternSquare,
  };
  if (!marks) return copy.patternDetail(tile.count + 1, symbol);
  final fill = switch (tile.mark) {
    0 => copy.patternOutline,
    1 => copy.patternSolid,
    _ => copy.patternDotted,
  };
  return copy.patternFilledDetail(tile.count + 1, symbol, fill);
}

class PatternGlyphs extends StatelessWidget {
  const PatternGlyphs({
    super.key,
    required this.tile,
    required this.color,
    required this.usesMark,
  });

  final PatternTile tile;
  final Color color;
  final bool usesMark;

  @override
  Widget build(BuildContext context) => CustomPaint(
    painter: _GlyphPainter(tile, color, usesMark),
    child: const SizedBox.expand(),
  );
}

class _GlyphPainter extends CustomPainter {
  const _GlyphPainter(this.tile, this.color, this.usesMark);

  final PatternTile tile;
  final Color color;
  final bool usesMark;

  @override
  void paint(Canvas canvas, Size size) {
    final count = tile.count + 1;
    final unit = math.min(32.0, math.min(size.height * .64, size.width / 3.9));
    final spacing = unit * 1.13;
    final ink = Paint()
      ..color = color
      ..strokeWidth = math.max(1, unit * .10)
      ..strokeJoin = StrokeJoin.round;
    final fill = usesMark ? tile.mark : 1;
    for (var i = 0; i < count; i++) {
      final center = Offset(
        size.width / 2 + (i - (count - 1) / 2) * spacing,
        size.height / 2,
      );
      final radius = unit * .43;
      final path = switch (tile.symbol) {
        0 => Path()..addOval(Rect.fromCircle(center: center, radius: radius)),
        1 =>
          Path()
            ..moveTo(center.dx, center.dy - radius * 1.15)
            ..lineTo(center.dx + radius, center.dy + radius * .82)
            ..lineTo(center.dx - radius, center.dy + radius * .82)
            ..close(),
        _ =>
          Path()..addRRect(
            RRect.fromRectAndRadius(
              Rect.fromCircle(center: center, radius: radius * .91),
              Radius.circular(radius * .12),
            ),
          ),
      };
      ink.style = fill == 1 ? PaintingStyle.fill : PaintingStyle.stroke;
      canvas.drawPath(path, ink);
      if (fill == 2) {
        ink.style = PaintingStyle.fill;
        for (final dx in [-.44, 0.0, .44]) {
          canvas.drawCircle(
            center + Offset(dx * radius, radius * .22),
            radius * .12,
            ink,
          );
        }
        canvas.drawCircle(center - Offset(0, radius * .37), radius * .12, ink);
      }
    }
  }

  @override
  bool shouldRepaint(_GlyphPainter oldDelegate) =>
      tile != oldDelegate.tile ||
      color != oldDelegate.color ||
      usesMark != oldDelegate.usesMark;
}
