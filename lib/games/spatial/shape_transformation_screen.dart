import 'package:flutter/material.dart';

import '../framework/pick_round.dart';
import '../framework/play/play.dart';
import '../../l10n/generated/app_localizations.dart';
import '../framework/choice_training_screen.dart';
import 'shape_transformation_rules.dart';
import 'shape_transformation_session.dart';

class ShapeTransformationScreen extends StatelessWidget {
  const ShapeTransformationScreen({
    super.key,
    required this.initialSeed,
    required this.store,
  });

  final int initialSeed;
  final ShapeTransformationStore store;

  @override
  Widget build(BuildContext context) {
    final copy = AppLocalizations.of(context);
    return ChoiceTrainingScreen<
      ShapeTransformationRun,
      ShapeTransformationSession,
      ShapeTransformationConflict
    >(
      initialSeed: initialSeed,
      title: copy.shapeTransformationTitle,
      introduction: copy.shapeTransformationIntro,
      resultTitle: copy.shapeTransformationResult,
      resultSummary: (copy, run) =>
          copy.shapeTransformationSummary(run.totalCorrect, run.roundCount),
      tierDescription: (index) {
        final tier = ShapeTransformationTier.values[index];
        return copy.shapeTransformationScope(
          tier.rounds,
          tier.operators,
          tier.choices,
        );
      },
      practice: () =>
          ShapeTransformationRun(ShapeTransformationDeck.practice()),
      playRound: _play,
      actions: (
        active: store.activeShapeTransformation,
        latest: store.latestShapeTransformation,
        start: (seed, tier) => store.startShapeTransformation(
          seed: seed,
          tier: ShapeTransformationTier.values[tier],
        ),
        save: (session, action, elapsed) =>
            store.saveShapeTransformation(session, action, activeMs: elapsed),
        saveTime: store.saveShapeTransformationTime,
        discard: store.discardShapeTransformation,
      ),
    );
  }
}

String operatorName(AppLocalizations copy, ShapeOperator operator) =>
    switch (operator) {
      ShapeOperator.turnRight => copy.shapeTransformationTurnRight,
      ShapeOperator.turnLeft => copy.shapeTransformationTurnLeft,
      ShapeOperator.halfTurn => copy.shapeTransformationHalfTurn,
      ShapeOperator.flipAcross => copy.shapeTransformationFlipAcross,
      ShapeOperator.flipDown => copy.shapeTransformationFlipDown,
    };

String shapeRows(GridShape shape) => [
  for (var row = 0; row < shape.rows; row++)
    [
      for (var column = 0; column < shape.columns; column++)
        shape.cells.contains((row, column)) ? '1' : '0',
    ].join(' '),
].join(' · ');

PlayRound _play(
  BuildContext context,
  ShapeTransformationRun run,
  ValueChanged<String>? act,
) {
  final copy = AppLocalizations.of(context);
  final puzzle = run.puzzle;

  Widget figure(GridShape shape, [Color ink = PlayTone.onFace]) =>
      CellsPicture.shape(
        shape.rows,
        shape.columns,
        (r, c) => shape.cells.contains((r, c)),
        ink: ink,
        frame: 4,
      );
  final steps = [
    for (final (index, operator) in puzzle.operators.indexed)
      copy.shapeTransformationStep(index + 1, operatorName(copy, operator)),
  ].join('\n');
  return pickRound(
    context,
    ask: PlayAsk(copy.shapeTransformationPrompt, note: steps),
    right: PlayAsk(copy.shapeTransformationCorrect, note: steps),
    wrong: PlayAsk(copy.shapeTransformationIncorrect, note: steps),
    said: copy.shapeTransformationAnswer(puzzle.answerIndex + 1),
    board: PlayPick(
      run: run,
      send: act,
      count: puzzle.optionCount,
      answer: puzzle.answerIndex,
      selected: run.selected,
      action: ShapeTransformationRun.answerAction,
      label: (index) => copy.shapeTransformationRows(
        copy.shapeTransformationOption(index + 1),
        shapeRows(puzzle.choices[index]),
      ),
      pad: .07,
      content: (index, ink) => figure(puzzle.choices[index], ink),
      stimulus: PlayStimulus(
        aspect: 2.3,
        least: 120,
        label: copy.shapeTransformationRows(
          copy.shapeTransformationSource,
          shapeRows(puzzle.source),
        ),
        child: PlayPairs(
          [(figure(puzzle.source), null)],
          answer: run.reviewing
              ? figure(puzzle.choices[puzzle.answerIndex])
              : null,
        ),
      ),
    ),
  );
}

class GridShapeView extends StatelessWidget {
  const GridShapeView(this.shape, this.color, this.size, {super.key});

  final GridShape shape;
  final Color color;
  final double size;

  @override
  Widget build(BuildContext context) => SizedBox.square(
    dimension: size,
    child: CustomPaint(
      painter: _ShapePainter(shape, color, Theme.of(context).colorScheme),
    ),
  );
}

class _ShapePainter extends CustomPainter {
  _ShapePainter(this.shape, this.color, this.colors);

  final GridShape shape;
  final Color color;
  final ColorScheme colors;

  @override
  void paint(Canvas canvas, Size size) {
    const frame = 4;
    final unit = size.width / frame;
    final offset = Offset(
      (frame - shape.columns) * unit / 2,
      (frame - shape.rows) * unit / 2,
    );
    final guide = Paint()
      ..color = colors.outlineVariant
      ..style = PaintingStyle.stroke;
    for (var row = 0; row < frame; row++) {
      for (var column = 0; column < frame; column++) {
        canvas.drawRect(
          Rect.fromLTWH(column * unit, row * unit, unit, unit),
          guide,
        );
      }
    }
    final fill = Paint()..color = color;
    final edge = Paint()
      ..color = colors.onSurface
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.5;
    for (final (row, column) in shape.cells) {
      final rect = Rect.fromLTWH(
        offset.dx + column * unit,
        offset.dy + row * unit,
        unit,
        unit,
      ).deflate(1.5);
      canvas.drawRect(rect, fill);
      canvas.drawRect(rect, edge);
    }
  }

  @override
  bool shouldRepaint(_ShapePainter oldDelegate) =>
      oldDelegate.shape.signature != shape.signature ||
      oldDelegate.color != color ||
      oldDelegate.colors != colors;
}
