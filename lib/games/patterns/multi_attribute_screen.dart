import 'package:flutter/material.dart';

import '../framework/pick_round.dart';
import '../framework/play/play.dart';
import 'token_pictures.dart';
import '../../l10n/generated/app_localizations.dart';
import '../framework/choice_training_screen.dart';
import '../speed/flash_compare_screen.dart';
import 'multi_attribute_rules.dart';
import 'multi_attribute_session.dart';

class MultiAttributeScreen extends StatelessWidget {
  const MultiAttributeScreen({
    super.key,
    required this.initialSeed,
    required this.store,
  });

  final int initialSeed;
  final MultiAttributeStore store;

  @override
  Widget build(BuildContext context) {
    final copy = AppLocalizations.of(context);
    return ChoiceTrainingScreen<
      MultiAttributeRun,
      MultiAttributeSession,
      MultiAttributeConflict
    >(
      initialSeed: initialSeed,
      title: copy.multiAttributeTitle,
      introduction: copy.multiAttributeIntro,
      resultTitle: copy.multiAttributeResult,
      resultSummary: (copy, run) =>
          copy.colorPatternSummary(run.totalCorrect, run.roundCount),
      tierDescription: (index) {
        final tier = MultiAttributeTier.values[index];
        return copy.multiAttributeScope(tier.rounds, tier.length, tier.varying);
      },
      practice: () => MultiAttributeRun(MultiAttributeDeck.practice()),
      playRound: _play,
      actions: (
        active: store.activeMultiAttribute,
        latest: store.latestMultiAttribute,
        start: (seed, tier) => store.startMultiAttribute(
          seed: seed,
          tier: MultiAttributeTier.values[tier],
        ),
        save: (session, action, elapsed) =>
            store.saveMultiAttribute(session, action, activeMs: elapsed),
        saveTime: store.saveMultiAttributeTime,
        discard: store.discardMultiAttribute,
      ),
    );
  }
}

PlayRound _play(
  BuildContext context,
  MultiAttributeRun run,
  ValueChanged<String>? act,
) {
  final copy = AppLocalizations.of(context);
  final puzzle = run.puzzle;
  return pickRound(
    context,
    ask: PlayAsk(copy.multiAttributePrompt),
    right: PlayAsk(copy.colorPatternCorrect),
    wrong: PlayAsk(copy.colorPatternIncorrect),
    said: copy.shapeTransformationAnswer(puzzle.answerIndex + 1),
    board: PlayPick(
      run: run,
      send: act,
      count: puzzle.optionCount,
      answer: puzzle.answerIndex,
      selected: run.selected,
      action: MultiAttributeRun.answerAction,
      painted: true,
      label: (index) =>
          '${copy.shapeTransformationOption(index + 1)}. '
          '${cardName(copy, puzzle.choices[index])}',

      content: (index, ink) => CardPicture(puzzle.choices[index]),
      stimulus: PlayStimulus(
        aspect: 1.8,
        label: [
          for (final (i, card) in puzzle.row.indexed)
            copy.multiAttributeCard(
              i + 1,
              i == puzzle.gap ? copy.colorPatternBlank : cardName(copy, card),
            ),
        ].join('; '),
        child: PlayCells(
          count: puzzle.row.length,
          gap: puzzle.gap,
          known: run.reviewing,
          pad: .06,
          builder: (index) => CardPicture(puzzle.row[index]),
        ),
      ),
    ),
  );
}
