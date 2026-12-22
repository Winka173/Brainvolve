import 'package:flutter/material.dart';

import '../framework/pick_round.dart';
import '../framework/play/play.dart';
import 'token_pictures.dart';
import '../../l10n/generated/app_localizations.dart';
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
      playRound: _play,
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

PlayRound _play(
  BuildContext context,
  GridTransformationRun run,
  ValueChanged<String>? act,
) {
  final copy = AppLocalizations.of(context);
  final puzzle = run.puzzle;

  Widget picture(ColourGrid grid) => TokenPatch(grid.size, [
    for (final cell in grid.cells) cell < 0 ? null : RushCategory.values[cell],
  ]);
  return pickRound(
    context,
    ask: PlayAsk(copy.gridTransformationPrompt),
    right: PlayAsk(copy.colorPatternCorrect),
    wrong: PlayAsk(copy.colorPatternIncorrect),
    said: copy.shapeTransformationAnswer(puzzle.answerIndex + 1),
    board: PlayPick(
      run: run,
      send: act,
      count: puzzle.optionCount,
      answer: puzzle.answerIndex,
      selected: run.selected,
      action: GridTransformationRun.answerAction,
      painted: true,
      label: (index) =>
          '${copy.shapeTransformationOption(index + 1)}. '
          '${gridText(copy, puzzle.choices[index])}',

      content: (index, ink) => picture(puzzle.choices[index]),
      share: .5,
      stimulus: PlayStimulus(
        aspect: 1.3,
        least: 190,
        label: [
          for (final (index, input) in puzzle.examples.indexed)
            copy.gridTransformationExample(
              index + 1,
              gridText(copy, input),
              gridText(copy, puzzle.output(input)),
            ),
          copy.gridTransformationTest(gridText(copy, puzzle.test)),
        ].join(' '),
        child: PlayPairs([
          for (final input in puzzle.examples)
            (picture(input), picture(puzzle.output(input))),
          (picture(puzzle.test), null),
        ], answer: run.reviewing ? picture(puzzle.answer) : null),
      ),
    ),
  );
}
