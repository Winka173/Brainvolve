import 'package:flutter/material.dart';

import '../../l10n/generated/app_localizations.dart';
import '../framework/buffered_round_input.dart';
import '../framework/answer_feedback.dart';
import '../framework/choice_training_screen.dart';
import '../speed/color_rush_rules.dart' show RushCategory;
import '../speed/color_rush_screen.dart';
import 'grid_transformation_rules.dart';
import 'grid_transformation_session.dart';

class GridTransformationScreen extends StatelessWidget {
  const GridTransformationScreen({
    super.key,
    required this.initialSeed,
    required this.store,
  });

  final int initialSeed;
  final GridTransformationStore store;

  @override
  Widget build(BuildContext context) {
    final copy = AppLocalizations.of(context);
    return ChoiceTrainingScreen<
      GridTransformationRun,
      GridTransformationSession,
      GridTransformationConflict
    >(
      initialSeed: initialSeed,
      title: copy.gridTransformationTitle,
      introduction: copy.gridTransformationIntro,
      resultTitle: copy.gridTransformationResult,
      resultSummary: (copy, run) =>
          copy.colorPatternSummary(run.totalCorrect, run.roundCount),
      tierDescription: (index) {
        final tier = GridTransformationTier.values[index];
        return copy.gridTransformationScope(
          tier.rounds,
          tier.size,
          tier.operators.length,
          tier.depth,
        );
      },
      practice: () => GridTransformationRun(GridTransformationDeck.practice()),
      buildBoard: (context, run, act) => [
        BufferedRoundInput(
          key: ValueKey(run.round),
          run: run,
          send: act,
          builder: (context, submit) => _TransformationBoard(run, submit),
        ),
      ],
      actions: (
        active: store.activeGridTransformation,
        latest: store.latestGridTransformation,
        start: (seed, tier) => store.startGridTransformation(
          seed: seed,
          tier: GridTransformationTier.values[tier],
        ),
        save: (session, action, elapsed) =>
            store.saveGridTransformation(session, action, activeMs: elapsed),
        saveTime: store.saveGridTransformationTime,
        discard: store.discardGridTransformation,
      ),
    );
  }
}

/// Rows of cell names, for screen readers.
String gridText(AppLocalizations copy, ColourGrid grid) => [
  for (var r = 0; r < grid.size; r++)
    [
      for (var c = 0; c < grid.size; c++)
        grid.at(r, c) < 0
            ? copy.gridTransformationEmpty
            : categoryName(copy, RushCategory.values[grid.at(r, c)]),
    ].join(', '),
].join('; ');

class _TransformationBoard extends StatelessWidget {
  const _TransformationBoard(this.run, this.submit);

  final GridTransformationRun run;
  final ValueChanged<String> submit;

  @override
  Widget build(BuildContext context) {
    final copy = AppLocalizations.of(context);
    final colors = Theme.of(context).colorScheme;
    final puzzle = run.puzzle;
    final spoken = [
      for (final (index, input) in puzzle.examples.indexed)
        copy.gridTransformationExample(
          index + 1,
          gridText(copy, input),
          gridText(copy, puzzle.output(input)),
        ),
      copy.gridTransformationTest(gridText(copy, puzzle.test)),
    ].join(' ');
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        ChoiceHeading(
          !run.reviewing
              ? copy.gridTransformationPrompt
              : run.correct
              ? copy.colorPatternCorrect
              : copy.colorPatternIncorrect,
        ),
        const SizedBox(height: 8),
        Semantics(
          container: true,
          label: spoken,
          excludeSemantics: true,
          child: Wrap(
            alignment: WrapAlignment.center,
            spacing: 18,
            runSpacing: 10,
            children: [
              for (final input in puzzle.examples)
                _Pair(input, puzzle.output(input), colors),
              _Pair(puzzle.test, run.reviewing ? puzzle.answer : null, colors),
            ],
          ),
        ),
        const SizedBox(height: 12),
        Wrap(
          spacing: 8,
          runSpacing: 8,
          alignment: WrapAlignment.center,
          children: [
            for (final (index, choice) in puzzle.choices.indexed)
              ChoiceMark(
                reviewing: run.reviewing,
                answer: index == puzzle.answerIndex,
                chosen: index == run.selected,
                child: _Choice(
                  run: run,
                  index: index,
                  grid: choice,
                  submit: submit,
                ),
              ),
          ],
        ),
        if (run.reviewing) ...[
          const SizedBox(height: 8),
          Text(copy.shapeTransformationAnswer(puzzle.answerIndex + 1)),
        ],
      ],
    );
  }
}

class _Pair extends StatelessWidget {
  const _Pair(this.input, this.output, this.colors);

  final ColourGrid input;
  final ColourGrid? output;
  final ColorScheme colors;

  @override
  Widget build(BuildContext context) => Row(
    mainAxisSize: MainAxisSize.min,
    children: [
      ColourGridView(input, 18, colors),
      const Padding(
        padding: EdgeInsets.symmetric(horizontal: 4),
        child: Icon(Icons.arrow_forward, size: 18),
      ),
      output == null
          ? Container(
              width: input.size * 20.0,
              height: input.size * 20.0,
              alignment: Alignment.center,
              decoration: BoxDecoration(
                border: Border.all(color: colors.primary, width: 2),
              ),
              child: const Text('?'),
            )
          : ColourGridView(output!, 18, colors),
    ],
  );
}

class _Choice extends StatelessWidget {
  const _Choice({
    required this.run,
    required this.index,
    required this.grid,
    required this.submit,
  });

  final GridTransformationRun run;
  final int index;
  final ColourGrid grid;
  final ValueChanged<String> submit;

  @override
  Widget build(BuildContext context) {
    final copy = AppLocalizations.of(context);
    final colors = Theme.of(context).colorScheme;
    final action = GridTransformationRun.answerAction(index);
    final isAnswer = run.reviewing && index == run.puzzle.answerIndex;
    final isWrong = run.reviewing && index == run.selected && !isAnswer;
    final title = copy.shapeTransformationOption(index + 1);
    return OutlinedButton(
      style: OutlinedButton.styleFrom(
        padding: const EdgeInsets.all(8),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
        backgroundColor: isAnswer
            ? colors.primaryContainer
            : isWrong
            ? colors.errorContainer
            : null,
      ),
      onPressed: run.canApply(action) ? () => submit(action) : null,
      child: Semantics(
        excludeSemantics: true,
        label: '$title. ${gridText(copy, grid)}',
        child: Column(
          children: [
            Text(title),
            const SizedBox(height: 4),
            ColourGridView(grid, 22, colors),
          ],
        ),
      ),
    );
  }
}

class ColourGridView extends StatelessWidget {
  const ColourGridView(this.grid, this.cell, this.colors, {super.key});

  final ColourGrid grid;
  final double cell;
  final ColorScheme colors;

  @override
  Widget build(BuildContext context) => Column(
    mainAxisSize: MainAxisSize.min,
    children: [
      for (var r = 0; r < grid.size; r++)
        Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            for (var c = 0; c < grid.size; c++)
              Container(
                width: cell + 2,
                height: cell + 2,
                alignment: Alignment.center,
                decoration: BoxDecoration(
                  color: colors.surfaceContainerLow,
                  border: Border.all(color: colors.outlineVariant, width: .6),
                ),
                child: grid.at(r, c) < 0
                    ? null
                    : RushToken(
                        RushCategory.values[grid.at(r, c)],
                        size: cell * .8,
                      ),
              ),
          ],
        ),
    ],
  );
}
