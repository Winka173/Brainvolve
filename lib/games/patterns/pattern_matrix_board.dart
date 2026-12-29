import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../../l10n/generated/app_localizations.dart';
import '../framework/play/play.dart';
import 'pattern_matrix_rules.dart';

class PatternBoard extends StatelessWidget {
  const PatternBoard({super.key, required this.puzzle, required this.reveal});

  final PatternPuzzle puzzle;
  final bool reveal;

  @override
  Widget build(BuildContext context) => Directionality(
    // Rows are read the same way in every language.
    textDirection: TextDirection.ltr,
    child: Column(
      spacing: 6,
      children: [
        for (var row = 0; row < 3; row++)
          Expanded(
            child: Row(
              spacing: 6,
              children: [
                for (var column = 0; column < 3; column++)
                  Expanded(child: _cell(context, row, column)),
              ],
            ),
          ),
      ],
    ),
  );

  Widget _cell(BuildContext context, int row, int column) {
    final copy = AppLocalizations.of(context);
    final index = row * 3 + column;
    final missing = index == 8;
    final tile = !missing
        ? puzzle.clues[index]
        : reveal
        ? puzzle.options[puzzle.answerIndex]
        : null;
    final glyphs = tile == null
        ? null
        : Padding(
            padding: const EdgeInsets.all(4),
            child: PatternGlyphs(
              tile: tile,
              color: PlayTone.onFace,
              usesMark: puzzle.usesMark,
              fill: true,
            ),
          );
    return Semantics(
      container: true,
      label: copy.patternClue(
        row + 1,
        column + 1,
        tile == null
            ? copy.patternMissing
            : describePatternTile(copy, tile, puzzle.usesMark),
      ),
      excludeSemantics: true,
      child: missing
          ? PlayGap(face: playCellFace(PlayTheme.of(context)), child: glyphs)
          : CellPiece(child: glyphs!),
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
    this.fill = false,
  });

  final PatternTile tile;
  final Color color;
  final bool usesMark;

  /// As large as the piece allows, whatever the number of symbols.
  final bool fill;

  @override
  Widget build(BuildContext context) => CustomPaint(
    painter: _GlyphPainter(tile, color, usesMark, fill),
    child: const SizedBox.expand(),
  );
}

class _GlyphPainter extends CustomPainter {
  const _GlyphPainter(this.tile, this.color, this.usesMark, this.fill);

  final PatternTile tile;
  final Color color;
  final bool usesMark, fill;

  @override
  void paint(Canvas canvas, Size size) {
    final count = tile.count + 1;
    final unit = fill
        ? math.min(
            60.0,
            math.min(size.height * .8, size.width / (count * 1.13 + .1)),
          )
        : math.min(32.0, math.min(size.height * .64, size.width / 3.9));
    final spacing = unit * 1.13;
    final ink = Paint()
      ..color = color
      ..strokeWidth = math.max(1, unit * .10)
      ..strokeJoin = StrokeJoin.round;
    final style = usesMark ? tile.mark : 1;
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
      ink.style = style == 1 ? PaintingStyle.fill : PaintingStyle.stroke;
      canvas.drawPath(path, ink);
      if (style == 2) {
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
      usesMark != oldDelegate.usesMark ||
      fill != oldDelegate.fill;
}
