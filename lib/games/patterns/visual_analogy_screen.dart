import 'package:flutter/material.dart';

import '../framework/pick_round.dart';
import '../framework/play/play.dart';
import '../../l10n/generated/app_localizations.dart';
import '../framework/choice_training_screen.dart';
import '../spatial/shape_transformation_screen.dart';
import '../speed/color_rush_screen.dart';
import 'visual_analogy_rules.dart';
import 'visual_analogy_session.dart';

class VisualAnalogyScreen extends StatelessWidget {
  const VisualAnalogyScreen({
    super.key,
    required this.initialSeed,
    required this.store,
  });

  final int initialSeed;
  final VisualAnalogyStore store;

  @override
  Widget build(BuildContext context) {
    final copy = AppLocalizations.of(context);
    return ChoiceTrainingScreen<
      VisualAnalogyRun,
      VisualAnalogySession,
      VisualAnalogyConflict
    >(
      initialSeed: initialSeed,
      title: copy.visualAnalogyTitle,
      introduction: copy.visualAnalogyIntro,
      resultTitle: copy.visualAnalogyResult,
      resultSummary: (copy, run) =>
          copy.colorPatternSummary(run.totalCorrect, run.roundCount),
      tierDescription: (index) {
        final tier = VisualAnalogyTier.values[index];
        return tier.recolour
            ? copy.visualAnalogyScopeColour(tier.rounds)
            : tier.reflections
            ? copy.visualAnalogyScopeMirror(tier.rounds)
            : copy.visualAnalogyScopeTurn(tier.rounds);
      },
      practice: () => VisualAnalogyRun(VisualAnalogyDeck.practice()),
      playRound: _play,
      actions: (
        active: store.activeVisualAnalogy,
        latest: store.latestVisualAnalogy,
        start: (seed, tier) => store.startVisualAnalogy(
          seed: seed,
          tier: VisualAnalogyTier.values[tier],
        ),
        save: (session, action, elapsed) =>
            store.saveVisualAnalogy(session, action, activeMs: elapsed),
        saveTime: store.saveVisualAnalogyTime,
        discard: store.discardVisualAnalogy,
      ),
    );
  }
}

/// Colour name plus rows of the shape, for screen readers.
String figureText(AppLocalizations copy, Figure figure) =>
    copy.visualAnalogyFigure(
      colourWord(copy, figure.colour),
      shapeRows(figure.shape),
    );

String colourWord(AppLocalizations copy, RushCategory colour) =>
    switch (colour) {
      RushCategory.amberCircle => copy.flashCompareAmber,
      RushCategory.greenTriangle => copy.flashCompareGreen,
      RushCategory.blueSquare => copy.flashCompareBlue,
      RushCategory.roseDiamond => copy.flashCompareRose,
    };

PlayRound _play(
  BuildContext context,
  VisualAnalogyRun run,
  ValueChanged<String>? act,
) {
  final copy = AppLocalizations.of(context);
  final puzzle = run.puzzle;

  Widget figure(Figure figure) => CellsPicture.shape(
    figure.shape.rows,
    figure.shape.columns,
    (r, c) => figure.shape.cells.contains((r, c)),
    ink: rushColors[figure.colour]!,
    frame: 4,
  );
  return pickRound(
    context,
    ask: PlayAsk(copy.visualAnalogyPrompt),
    right: PlayAsk(copy.colorPatternCorrect),
    wrong: PlayAsk(copy.colorPatternIncorrect),
    said: copy.shapeTransformationAnswer(puzzle.answerIndex + 1),
    board: PlayPick(
      run: run,
      send: act,
      count: puzzle.optionCount,
      answer: puzzle.answerIndex,
      selected: run.selected,
      action: VisualAnalogyRun.answerAction,
      painted: true,
      label: (index) =>
          '${copy.shapeTransformationOption(index + 1)}. '
          '${figureText(copy, puzzle.choices[index])}',

      content: (index, ink) => figure(puzzle.choices[index]),
      stimulus: PlayStimulus(
        aspect: 1.6,
        least: 150,
        label: copy.visualAnalogyStatement(
          figureText(copy, puzzle.a),
          figureText(copy, puzzle.b),
          figureText(copy, puzzle.c),
        ),
        child: PlayPairs([
          (_Named('A', figure(puzzle.a)), _Named('B', figure(puzzle.b))),
          (_Named('C', figure(puzzle.c)), null),
        ], answer: run.reviewing ? figure(puzzle.answer) : null),
      ),
    ),
  );
}

/// The letter the question calls a shape by, in its corner.
class _Named extends StatelessWidget {
  const _Named(this.name, this.child);

  final String name;
  final Widget child;

  @override
  Widget build(BuildContext context) => Stack(
    fit: StackFit.expand,
    clipBehavior: Clip.none,
    children: [
      Padding(padding: const EdgeInsets.only(left: 12, top: 2), child: child),
      Positioned(
        left: 0,
        top: -3,
        child: Text(
          name,
          textScaler: TextScaler.noScaling,
          style: playText(context, 15, color: PlayTone.onFace),
        ),
      ),
    ],
  );
}
