import 'package:flutter/material.dart';

import '../framework/pick_round.dart';
import '../framework/play/play.dart';
import '../../l10n/generated/app_localizations.dart';
import '../framework/choice_training_screen.dart';
import 'fractal_pattern_rules.dart';
import 'fractal_pattern_session.dart';

class FractalPatternScreen extends StatelessWidget {
  const FractalPatternScreen({
    super.key,
    required this.initialSeed,
    required this.store,
  });

  final int initialSeed;
  final FractalPatternStore store;

  @override
  Widget build(BuildContext context) {
    final copy = AppLocalizations.of(context);
    return ChoiceTrainingScreen<
      FractalPatternRun,
      FractalPatternSession,
      FractalPatternConflict
    >(
      initialSeed: initialSeed,
      title: copy.fractalPatternTitle,
      introduction: copy.fractalPatternIntro,
      resultTitle: copy.fractalPatternResult,
      resultSummary: (copy, run) =>
          copy.colorPatternSummary(run.totalCorrect, run.roundCount),
      tierDescription: (index) {
        final tier = FractalPatternTier.values[index];
        return copy.fractalPatternScope(tier.rounds, tier.scale, tier.ask);
      },
      practice: () => FractalPatternRun(FractalPatternDeck.practice()),
      playRound: _play,
      actions: (
        active: store.activeFractalPattern,
        latest: store.latestFractalPattern,
        start: (seed, tier) => store.startFractalPattern(
          seed: seed,
          tier: FractalPatternTier.values[tier],
        ),
        save: (session, action, elapsed) =>
            store.saveFractalPattern(session, action, activeMs: elapsed),
        saveTime: store.saveFractalPatternTime,
        discard: store.discardFractalPattern,
      ),
    );
  }
}

/// Rows of filled (1) and empty (0) cells, for screen readers.
String gridRows(FractalGrid grid) => [
  for (var r = 0; r < grid.size; r++)
    [for (var c = 0; c < grid.size; c++) grid.at(r, c) ? '1' : '0'].join(),
].join(' · ');

PlayRound _play(
  BuildContext context,
  FractalPatternRun run,
  ValueChanged<String>? act,
) {
  final copy = AppLocalizations.of(context);
  final puzzle = run.puzzle;

  return pickRound(
    context,
    ask: PlayAsk(copy.fractalPatternPrompt(puzzle.ask)),
    right: PlayAsk(copy.colorPatternCorrect),
    wrong: PlayAsk(copy.colorPatternIncorrect),
    said: copy.shapeTransformationAnswer(puzzle.answerIndex + 1),
    board: PlayPick(
      run: run,
      send: act,
      count: puzzle.optionCount,
      answer: puzzle.answerIndex,
      selected: run.selected,
      action: FractalPatternRun.answerAction,
      pad: .06,
      label: (index) => copy.fractalPatternChoice(
        copy.shapeTransformationOption(index + 1),
        gridRows(puzzle.choices[index]),
      ),
      content: (index, ink) => _picture(puzzle.choices[index], ink),
      share: .44,
      stimulus: PlayStimulus(
        aspect: 1.5,
        least: 190,
        label: [
          copy.fractalPatternFilledRule(gridRows(puzzle.filled)),
          copy.fractalPatternEmptyRule(gridRows(puzzle.empty)),
          for (final (index, grid) in puzzle.shown.indexed)
            copy.fractalPatternStep(index + 1, gridRows(grid)),
        ].join(' '),
        child: _Growth(puzzle),
      ),
    ),
  );
}

Widget _picture(FractalGrid grid, Color ink) => CellsPicture(
  rows: grid.size,
  columns: grid.size,
  ink: ink,
  shade: (r, c) => grid.at(r, c) ? 1 : 0,
);

/// What a full and an empty cell turn into, and the steps so far.
class _Growth extends StatelessWidget {
  const _Growth(this.puzzle);

  final FractalPatternPuzzle puzzle;

  @override
  Widget build(BuildContext context) {
    final copy = AppLocalizations.of(context);
    final ink = PlayTheme.of(context).ink;
    Widget rule(FractalGrid from, FractalGrid to) => Row(
      mainAxisAlignment: MainAxisAlignment.center,
      children: [
        SizedBox.square(dimension: 26, child: _picture(from, ink)),
        const Padding(
          padding: EdgeInsets.symmetric(horizontal: 6),
          child: Icon(Icons.arrow_forward_rounded, size: 22),
        ),
        Flexible(child: AspectRatio(aspectRatio: 1, child: _picture(to, ink))),
      ],
    );
    return Column(
      children: [
        Expanded(
          flex: 2,
          child: Row(
            children: [
              Expanded(child: rule(FractalGrid.seed(), puzzle.filled)),
              const SizedBox(width: 12),
              Expanded(child: rule(FractalGrid.blank(1), puzzle.empty)),
            ],
          ),
        ),
        const SizedBox(height: 10),
        Expanded(
          flex: 5,
          child: Row(
            children: [
              for (final (index, grid) in puzzle.shown.indexed)
                Expanded(
                  child: Column(
                    children: [
                      Expanded(child: _picture(grid, ink)),
                      const SizedBox(height: 4),
                      SizedBox(
                        height: 20,
                        child: FigureText(
                          copy.fractalPatternStepTitle(index + 1),
                          ink,
                          size: 16,
                        ),
                      ),
                    ],
                  ),
                ),
            ],
          ),
        ),
      ],
    );
  }
}
