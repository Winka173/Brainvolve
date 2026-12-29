import 'package:flutter/material.dart';

import '../framework/pick_round.dart';
import '../framework/play/play.dart';
import '../../l10n/generated/app_localizations.dart';
import '../framework/choice_run.dart';
import '../framework/choice_training_screen.dart';
import 'number_sequence_rules.dart';
import 'number_sequence_session.dart';

class NumberSequenceScreen extends StatelessWidget {
  const NumberSequenceScreen({
    super.key,
    required this.initialSeed,
    required this.store,
  });

  final int initialSeed;
  final NumberSequenceStore store;

  @override
  Widget build(BuildContext context) {
    final copy = AppLocalizations.of(context);
    return ChoiceTrainingScreen<
      NumberSequenceRun,
      NumberSequenceSession,
      NumberSequenceConflict
    >(
      initialSeed: initialSeed,
      title: copy.numberSequenceTitle,
      introduction: copy.numberSequenceIntro,
      resultTitle: copy.numberSequenceResult,
      resultSummary: (copy, run) =>
          copy.choiceCorrectCount(run.totalCorrect, run.roundCount),
      tierDescription: (index) {
        final tier = NumberSequenceTier.values[index];
        return copy.numberSequenceScope(tier.rounds, tier.rules.length);
      },
      practice: () => NumberSequenceRun(const NumberSequenceDeck.practice()),
      playRound: _play,
      actions: (
        active: store.activeNumberSequence,
        latest: store.latestNumberSequence,
        start: (seed, tier) => store.startNumberSequence(
          seed: seed,
          tier: NumberSequenceTier.values[tier],
        ),
        save: (session, action, activeMs) =>
            store.saveNumberSequence(session, action, activeMs: activeMs),
        saveTime: store.saveNumberSequenceTime,
        discard: store.discardNumberSequence,
      ),
    );
  }
}

PlayRound _play(
  BuildContext context,
  ChoiceRun<NumberPuzzle> run,
  ValueChanged<String>? act,
) {
  final copy = AppLocalizations.of(context);
  final puzzle = run.puzzle;

  final terms = puzzle.terms;
  final rule = copy.numberSequenceExplanation(_calculation(puzzle));
  final feedback = copy.numberSequenceFeedback(
    puzzle.choices[run.selected ?? 0],
    puzzle.answer,
  );
  return pickRound(
    context,
    ask: PlayAsk(
      copy.numberSequencePrompt,
      note: copy.numberSequenceRule(puzzle.rule.name),
    ),
    right: PlayAsk(copy.numberSequenceRight(puzzle.answer), note: rule),
    wrong: PlayAsk(feedback, note: rule),
    said:
        '${run.correct ? copy.numberSequenceRight(puzzle.answer) : feedback} '
        '$rule',
    board: PlayPick(
      run: run,
      buffered: false,
      send: act,
      count: puzzle.choices.length,
      answer: puzzle.answerIndex,
      selected: run.selected,
      label: (index) => '${puzzle.choices[index]}',
      content: (index, ink) => FigureText('${puzzle.choices[index]}', ink),
      stimulus: PlayStimulus(
        aspect: 2.2,
        least: 120,
        label: copy.numberSequenceShown(terms.join(', ')),
        // Numbers run left to right in every language.
        child: Directionality(
          textDirection: TextDirection.ltr,
          child: CellRow(
            count: terms.length + 1,
            gap: terms.length,
            known: run.reviewing,
            pad: .12,
            builder: (index) => FigureText(
              '${index < terms.length ? terms[index] : puzzle.answer}',
              PlayTone.onFace,
              size: 34,
            ),
          ),
        ),
      ),
    ),
  );
}

String _calculation(NumberPuzzle puzzle) => [
  puzzle.base.toString(),
  if (puzzle.multiplier != 1) '× ${puzzle.multiplier}',
  if (puzzle.adjustment > 0) '+ ${puzzle.adjustment}',
  if (puzzle.adjustment < 0) '− ${puzzle.adjustment.abs()}',
  '= ${puzzle.answer}',
].join(' ');
