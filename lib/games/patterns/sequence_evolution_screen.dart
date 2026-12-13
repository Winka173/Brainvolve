import 'package:flutter/material.dart';

import '../../l10n/generated/app_localizations.dart';
import '../framework/buffered_round_input.dart';
import '../framework/answer_feedback.dart';
import '../framework/choice_training_screen.dart';
import '../speed/color_rush_screen.dart';
import '../speed/flash_compare_screen.dart';
import 'sequence_evolution_rules.dart';
import 'sequence_evolution_session.dart';

class SequenceEvolutionScreen extends StatelessWidget {
  const SequenceEvolutionScreen({
    super.key,
    required this.initialSeed,
    required this.store,
  });

  final int initialSeed;
  final SequenceEvolutionStore store;

  @override
  Widget build(BuildContext context) {
    final copy = AppLocalizations.of(context);
    return ChoiceTrainingScreen<
      SequenceEvolutionRun,
      SequenceEvolutionSession,
      SequenceEvolutionConflict
    >(
      initialSeed: initialSeed,
      title: copy.sequenceEvolutionTitle,
      introduction: copy.sequenceEvolutionIntro,
      resultTitle: copy.sequenceEvolutionResult,
      resultSummary: (copy, run) =>
          copy.colorPatternSummary(run.totalCorrect, run.roundCount),
      tierDescription: (index) {
        final tier = SequenceEvolutionTier.values[index];
        return copy.sequenceEvolutionScope(
          tier.rounds,
          tier.slots,
          tier.markers,
        );
      },
      practice: () => SequenceEvolutionRun(SequenceEvolutionDeck.practice()),
      buildBoard: (context, run, act) => [
        BufferedRoundInput(
          key: ValueKey(run.round),
          run: run,
          send: act,
          builder: (context, submit) => _EvolutionBoard(run, submit),
        ),
      ],
      actions: (
        active: store.activeSequenceEvolution,
        latest: store.latestSequenceEvolution,
        start: (seed, tier) => store.startSequenceEvolution(
          seed: seed,
          tier: SequenceEvolutionTier.values[tier],
        ),
        save: (session, action, elapsed) =>
            store.saveSequenceEvolution(session, action, activeMs: elapsed),
        saveTime: store.saveSequenceEvolutionTime,
        discard: store.discardSequenceEvolution,
      ),
    );
  }
}

/// Markers in symbol order with colour and slot, for screen readers.
String stateText(AppLocalizations copy, List<Marker> state) =>
    ([...state]..sort((a, b) => a.symbol.index - b.symbol.index))
        .map(
          (m) => copy.sequenceEvolutionMarker(
            shapeWord(copy, m.symbol),
            colourWordFor(copy, m.colour),
            m.slot + 1,
          ),
        )
        .join('; ');

String colourWordFor(AppLocalizations copy, RushCategory colour) =>
    switch (colour) {
      RushCategory.amberCircle => copy.flashCompareAmber,
      RushCategory.greenTriangle => copy.flashCompareGreen,
      RushCategory.blueSquare => copy.flashCompareBlue,
      RushCategory.roseDiamond => copy.flashCompareRose,
    };

class _EvolutionBoard extends StatelessWidget {
  const _EvolutionBoard(this.run, this.submit);

  final SequenceEvolutionRun run;
  final ValueChanged<String> submit;

  @override
  Widget build(BuildContext context) {
    final copy = AppLocalizations.of(context);
    final puzzle = run.puzzle;
    final spoken = [
      for (final (t, state) in puzzle.shown.indexed)
        copy.sequenceEvolutionStep(t + 1, stateText(copy, state)),
    ].join(' ');
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        ChoiceHeading(
          !run.reviewing
              ? copy.sequenceEvolutionPrompt(
                  SequenceEvolutionPuzzle.shownSteps + 1,
                )
              : run.correct
              ? copy.colorPatternCorrect
              : copy.colorPatternIncorrect,
        ),
        const SizedBox(height: 8),
        Semantics(
          container: true,
          label: spoken,
          excludeSemantics: true,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              for (final (t, state) in puzzle.shown.indexed)
                Padding(
                  padding: const EdgeInsets.only(bottom: 4),
                  child: Row(
                    children: [
                      SizedBox(width: 28, child: Text('${t + 1}')),
                      Strip(puzzle.slots, state, 30),
                    ],
                  ),
                ),
            ],
          ),
        ),
        const SizedBox(height: 10),
        for (final (index, choice) in puzzle.choices.indexed)
          ChoiceMark(
            reviewing: run.reviewing,
            answer: index == puzzle.answerIndex,
            chosen: index == run.selected,
            child: Padding(
              padding: const EdgeInsets.only(bottom: 6),
              child: _Choice(
                run: run,
                index: index,
                state: choice,
                submit: submit,
              ),
            ),
          ),
        if (run.reviewing) ...[
          const SizedBox(height: 4),
          Text(copy.shapeTransformationAnswer(puzzle.answerIndex + 1)),
        ],
      ],
    );
  }
}

class Strip extends StatelessWidget {
  const Strip(this.slots, this.state, this.cell, {super.key});

  final int slots;
  final List<Marker> state;
  final double cell;

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    return Flexible(
      child: FittedBox(
        fit: BoxFit.scaleDown,
        alignment: AlignmentDirectional.centerStart,
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            for (var slot = 0; slot < slots; slot++)
              Container(
                width: cell + 6,
                height: cell + 6,
                margin: const EdgeInsets.all(1),
                alignment: Alignment.center,
                decoration: BoxDecoration(
                  color: colors.surfaceContainerLow,
                  border: Border.all(color: colors.outlineVariant),
                  borderRadius: BorderRadius.circular(6),
                ),
                child: () {
                  final here = state.where((m) => m.slot == slot);
                  return here.isEmpty
                      ? null
                      : RushToken(
                          here.single.symbol,
                          size: cell * .8,
                          color: rushColors[here.single.colour],
                        );
                }(),
              ),
          ],
        ),
      ),
    );
  }
}

class _Choice extends StatelessWidget {
  const _Choice({
    required this.run,
    required this.index,
    required this.state,
    required this.submit,
  });

  final SequenceEvolutionRun run;
  final int index;
  final List<Marker> state;
  final ValueChanged<String> submit;

  @override
  Widget build(BuildContext context) {
    final copy = AppLocalizations.of(context);
    final colors = Theme.of(context).colorScheme;
    final action = SequenceEvolutionRun.answerAction(index);
    final isAnswer = run.reviewing && index == run.puzzle.answerIndex;
    final isWrong = run.reviewing && index == run.selected && !isAnswer;
    final title = copy.shapeTransformationOption(index + 1);
    return OutlinedButton(
      style: OutlinedButton.styleFrom(
        padding: const EdgeInsets.all(8),
        alignment: AlignmentDirectional.centerStart,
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
        label: '$title. ${stateText(copy, state)}',
        child: Row(
          children: [
            SizedBox(width: 28, child: Text('${index + 1}.')),
            Strip(run.puzzle.slots, state, 26),
          ],
        ),
      ),
    );
  }
}
