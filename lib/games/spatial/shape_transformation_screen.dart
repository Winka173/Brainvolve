import 'package:flutter/material.dart';

import '../../l10n/generated/app_localizations.dart';
import '../framework/buffered_round_input.dart';
import '../framework/answer_feedback.dart';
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
      buildBoard: (context, run, act) => [
        BufferedRoundInput(
          key: ValueKey(run.round),
          run: run,
          send: act,
          builder: (context, submit) => _TransformBoard(run, submit),
        ),
      ],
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

class _TransformBoard extends StatelessWidget {
  const _TransformBoard(this.run, this.submit);

  final ShapeTransformationRun run;
  final ValueChanged<String> submit;

  @override
  Widget build(BuildContext context) {
    final copy = AppLocalizations.of(context);
    final colors = Theme.of(context).colorScheme;
    final puzzle = run.puzzle;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        ChoiceHeading(
          !run.reviewing
              ? copy.shapeTransformationPrompt
              : run.correct
              ? copy.shapeTransformationCorrect
              : copy.shapeTransformationIncorrect,
        ),
        const SizedBox(height: 8),
        Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            SizedBox(
              width: 120,
              child: Semantics(
                container: true,
                image: true,
                excludeSemantics: true,
                label: copy.shapeTransformationRows(
                  copy.shapeTransformationSource,
                  shapeRows(puzzle.source),
                ),
                child: Column(
                  children: [
                    Text(copy.shapeTransformationSource),
                    const SizedBox(height: 4),
                    GridShapeView(puzzle.source, colors.primary, 112),
                  ],
                ),
              ),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  for (final (index, operator) in puzzle.operators.indexed)
                    Padding(
                      padding: const EdgeInsets.only(bottom: 4),
                      child: Text(
                        copy.shapeTransformationStep(
                          index + 1,
                          operatorName(copy, operator),
                        ),
                      ),
                    ),
                ],
              ),
            ),
          ],
        ),
        const SizedBox(height: 12),
        LayoutBuilder(
          builder: (context, limits) {
            final columns = limits.maxWidth >= 520 ? puzzle.optionCount : 2;
            final width = (limits.maxWidth - 8 * (columns - 1)) / columns;
            return Wrap(
              spacing: 8,
              runSpacing: 8,
              children: [
                for (final (index, shape) in puzzle.choices.indexed)
                  ChoiceMark(
                    reviewing: run.reviewing,
                    answer: index == puzzle.answerIndex,
                    chosen: index == run.selected,
                    child: SizedBox(
                      width: width,
                      child: _Option(
                        run: run,
                        index: index,
                        shape: shape,
                        submit: submit,
                      ),
                    ),
                  ),
              ],
            );
          },
        ),
        if (run.reviewing) ...[
          const SizedBox(height: 8),
          Text(copy.shapeTransformationAnswer(puzzle.answerIndex + 1)),
        ],
      ],
    );
  }
}

class _Option extends StatelessWidget {
  const _Option({
    required this.run,
    required this.index,
    required this.shape,
    required this.submit,
  });

  final ShapeTransformationRun run;
  final int index;
  final GridShape shape;
  final ValueChanged<String> submit;

  @override
  Widget build(BuildContext context) {
    final copy = AppLocalizations.of(context);
    final colors = Theme.of(context).colorScheme;
    final action = ShapeTransformationRun.answerAction(index);
    final isAnswer = run.reviewing && index == run.puzzle.answerIndex;
    final isWrong = run.reviewing && index == run.selected && !isAnswer;
    final title = copy.shapeTransformationOption(index + 1);
    return OutlinedButton(
      style: OutlinedButton.styleFrom(
        padding: const EdgeInsets.all(8),
        backgroundColor: isAnswer
            ? colors.primaryContainer
            : isWrong
            ? colors.errorContainer
            : null,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
      ),
      onPressed: run.canApply(action) ? () => submit(action) : null,
      child: Semantics(
        excludeSemantics: true,
        label: copy.shapeTransformationRows(title, shapeRows(shape)),
        child: Column(
          children: [
            Text(title),
            const SizedBox(height: 4),
            GridShapeView(shape, colors.secondary, 84),
          ],
        ),
      ),
    );
  }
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
