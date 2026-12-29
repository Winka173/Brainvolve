import 'package:flutter/material.dart';

import '../framework/pick_round.dart';
import '../framework/play/play.dart';
import 'token_pictures.dart';
import '../../l10n/generated/app_localizations.dart';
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
      playRound: _play,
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

PlayRound _play(
  BuildContext context,
  SequenceEvolutionRun run,
  ValueChanged<String>? act,
) {
  final copy = AppLocalizations.of(context);
  final puzzle = run.puzzle;
  return pickRound(
    context,
    ask: PlayAsk(
      copy.sequenceEvolutionPrompt(SequenceEvolutionPuzzle.shownSteps + 1),
    ),
    right: PlayAsk(copy.colorPatternCorrect),
    wrong: PlayAsk(copy.colorPatternIncorrect),
    said: copy.shapeTransformationAnswer(puzzle.answerIndex + 1),
    board: PlayPick(
      run: run,
      send: act,
      count: puzzle.optionCount,
      answer: puzzle.answerIndex,
      selected: run.selected,
      action: SequenceEvolutionRun.answerAction,
      painted: true,
      label: (index) =>
          '${copy.shapeTransformationOption(index + 1)}. '
          '${stateText(copy, puzzle.choices[index])}',

      stacked: true,
      content: (index, ink) => Strip(
        puzzle.slots,
        puzzle.choices[index],
        cell: ink.withValues(alpha: .12),
      ),
      stimulus: PlayStimulus(
        aspect: 2.1,
        least: 116,
        label: [
          for (final (t, state) in puzzle.shown.indexed)
            copy.sequenceEvolutionStep(t + 1, stateText(copy, state)),
        ].join(' '),
        child: Builder(
          builder: (context) {
            final tone = PlayTheme.of(context);
            return Column(
              children: [
                for (final (t, state) in puzzle.shown.indexed)
                  Expanded(
                    child: Padding(
                      padding: const EdgeInsets.symmetric(vertical: 2),
                      child: Row(
                        children: [
                          SizedBox(
                            width: 24,
                            child: FigureText('${t + 1}', tone.ink, size: 18),
                          ),
                          Expanded(
                            child: PlayInk(
                              PlayTone.onFace,
                              child: Strip(
                                puzzle.slots,
                                state,
                                cell: playCellFace(tone),
                              ),
                            ),
                          ),
                          const SizedBox(width: 24),
                        ],
                      ),
                    ),
                  ),
              ],
            );
          },
        ),
      ),
    ),
  );
}

/// A row of places with the markers in theirs.
class Strip extends StatelessWidget {
  const Strip(this.slots, this.state, {super.key, required this.cell});

  final int slots;
  final List<Marker> state;
  final Color cell;

  @override
  Widget build(BuildContext context) => FittedBox(
    child: Row(
      children: [
        for (var slot = 0; slot < slots; slot++)
          Container(
            width: 44,
            height: 44,
            margin: const EdgeInsets.all(2),
            padding: const EdgeInsets.all(3),
            decoration: BoxDecoration(
              color: cell,
              borderRadius: BorderRadius.circular(9),
            ),
            child: switch (state.where((m) => m.slot == slot).firstOrNull) {
              final marker? => TokenPicture(
                marker.symbol,
                color: rushColors[marker.colour],
              ),
              null => null,
            },
          ),
      ],
    ),
  );
}
