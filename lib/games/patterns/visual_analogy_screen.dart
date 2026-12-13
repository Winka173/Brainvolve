import 'package:flutter/material.dart';

import '../../l10n/generated/app_localizations.dart';
import '../framework/buffered_round_input.dart';
import '../framework/answer_feedback.dart';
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
      buildBoard: (context, run, act) => [
        BufferedRoundInput(
          key: ValueKey(run.round),
          run: run,
          send: act,
          builder: (context, submit) => _AnalogyBoard(run, submit),
        ),
      ],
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

class _AnalogyBoard extends StatelessWidget {
  const _AnalogyBoard(this.run, this.submit);

  final VisualAnalogyRun run;
  final ValueChanged<String> submit;

  @override
  Widget build(BuildContext context) {
    final copy = AppLocalizations.of(context);
    final colors = Theme.of(context).colorScheme;
    final puzzle = run.puzzle;
    Widget figure(Figure f, double size) => Container(
      padding: const EdgeInsets.all(6),
      decoration: BoxDecoration(
        color: colors.surfaceContainerLow,
        border: Border.all(color: colors.outlineVariant),
        borderRadius: BorderRadius.circular(10),
      ),
      child: GridShapeView(f.shape, rushColors[f.colour]!, size),
    );
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        ChoiceHeading(
          !run.reviewing
              ? copy.visualAnalogyPrompt
              : run.correct
              ? copy.colorPatternCorrect
              : copy.colorPatternIncorrect,
        ),
        const SizedBox(height: 8),
        Semantics(
          container: true,
          label: copy.visualAnalogyStatement(
            figureText(copy, puzzle.a),
            figureText(copy, puzzle.b),
            figureText(copy, puzzle.c),
          ),
          excludeSemantics: true,
          child: Wrap(
            alignment: WrapAlignment.center,
            crossAxisAlignment: WrapCrossAlignment.center,
            spacing: 8,
            runSpacing: 8,
            children: [
              figure(puzzle.a, 64),
              const Icon(Icons.arrow_forward),
              figure(puzzle.b, 64),
              Text('::', style: Theme.of(context).textTheme.headlineSmall),
              figure(puzzle.c, 64),
              const Icon(Icons.arrow_forward),
              Container(
                width: 78,
                height: 78,
                alignment: Alignment.center,
                decoration: BoxDecoration(
                  border: Border.all(color: colors.primary, width: 2),
                  borderRadius: BorderRadius.circular(10),
                ),
                child: run.reviewing
                    ? GridShapeView(
                        puzzle.answer.shape,
                        rushColors[puzzle.answer.colour]!,
                        64,
                      )
                    : const Text('?'),
              ),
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
                  figure: choice,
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

class _Choice extends StatelessWidget {
  const _Choice({
    required this.run,
    required this.index,
    required this.figure,
    required this.submit,
  });

  final VisualAnalogyRun run;
  final int index;
  final Figure figure;
  final ValueChanged<String> submit;

  @override
  Widget build(BuildContext context) {
    final copy = AppLocalizations.of(context);
    final colors = Theme.of(context).colorScheme;
    final action = VisualAnalogyRun.answerAction(index);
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
        label: '$title. ${figureText(copy, figure)}',
        child: Column(
          children: [
            Text(title),
            const SizedBox(height: 4),
            GridShapeView(figure.shape, rushColors[figure.colour]!, 64),
          ],
        ),
      ),
    );
  }
}
