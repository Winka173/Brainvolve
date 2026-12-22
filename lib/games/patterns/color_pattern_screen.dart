import 'package:flutter/material.dart';

import '../framework/pick_round.dart';
import '../framework/play/play.dart';
import 'token_pictures.dart';
import '../../l10n/generated/app_localizations.dart';
import '../framework/choice_training_screen.dart';
import '../speed/color_rush_screen.dart';
import 'color_pattern_rules.dart';
import 'color_pattern_session.dart';

class ColorPatternScreen extends StatelessWidget {
  const ColorPatternScreen({
    super.key,
    required this.initialSeed,
    required this.store,
  });

  final int initialSeed;
  final ColorPatternStore store;

  @override
  Widget build(BuildContext context) {
    final copy = AppLocalizations.of(context);
    return ChoiceTrainingScreen<
      ColorPatternRun,
      ColorPatternSession,
      ColorPatternConflict
    >(
      initialSeed: initialSeed,
      title: copy.colorPatternTitle,
      introduction: copy.colorPatternIntro,
      resultTitle: copy.colorPatternResult,
      resultSummary: (copy, run) =>
          copy.colorPatternSummary(run.totalCorrect, run.roundCount),
      tierDescription: (index) {
        final tier = ColorPatternTier.values[index];
        return copy.colorPatternScope(tier.rounds, tier.length, tier.maxUnit);
      },
      practice: () => ColorPatternRun(ColorPatternDeck.practice()),
      playRound: _play,
      actions: (
        active: store.activeColorPattern,
        latest: store.latestColorPattern,
        start: (seed, tier) => store.startColorPattern(
          seed: seed,
          tier: ColorPatternTier.values[tier],
        ),
        save: (session, action, elapsed) =>
            store.saveColorPattern(session, action, activeMs: elapsed),
        saveTime: store.saveColorPatternTime,
        discard: store.discardColorPattern,
      ),
    );
  }
}

PlayRound _play(
  BuildContext context,
  ColorPatternRun run,
  ValueChanged<String>? act,
) {
  final copy = AppLocalizations.of(context);
  final puzzle = run.puzzle;

  final names = [
    for (final (index, token) in puzzle.row.indexed)
      index == puzzle.blank
          ? copy.colorPatternBlank
          : categoryName(copy, token),
  ];
  final answer = copy.colorPatternAnswer(categoryName(copy, puzzle.answer));
  return pickRound(
    context,
    ask: PlayAsk(copy.colorPatternPrompt),
    right: PlayAsk(copy.colorPatternCorrect),
    wrong: PlayAsk(copy.colorPatternIncorrect, note: answer),
    said: answer,
    board: PlayPick(
      run: run,
      send: act,
      count: puzzle.choices.length,
      answer: puzzle.answerIndex,
      selected: run.selected,
      action: ColorPatternRun.answerAction,
      painted: true,
      label: (index) => copy.colorRushOption(
        index + 1,
        categoryName(copy, puzzle.choices[index]),
      ),
      content: (index, ink) => TokenPicture(puzzle.choices[index]),
      stimulus: PlayStimulus(
        aspect: 1.9,
        label: copy.colorPatternRow(names.join(', ')),
        child: PlayCells(
          count: puzzle.row.length,
          gap: puzzle.blank,
          known: run.reviewing,
          builder: (index) => TokenPicture(puzzle.row[index]),
        ),
      ),
    ),
  );
}
