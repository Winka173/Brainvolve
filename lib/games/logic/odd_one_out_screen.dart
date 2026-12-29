import 'package:flutter/material.dart';

import '../../l10n/generated/app_localizations.dart';
import '../framework/choice_run.dart';
import '../framework/choice_training_screen.dart';
import '../framework/play/play.dart';
import '../patterns/pattern_matrix_board.dart';
import '../patterns/raised_glyphs.dart';
import 'odd_one_out_rules.dart';
import 'odd_one_out_session.dart';

class OddOneOutScreen extends StatelessWidget {
  const OddOneOutScreen({
    super.key,
    required this.initialSeed,
    required this.store,
  });

  final int initialSeed;
  final OddOneOutStore store;

  @override
  Widget build(BuildContext context) {
    final copy = AppLocalizations.of(context);
    return ChoiceTrainingScreen<
      OddOneOutRun,
      OddOneOutSession,
      OddOneOutConflict
    >(
      initialSeed: initialSeed,
      title: copy.oddTitle,
      introduction: copy.oddIntro,
      resultTitle: copy.oddResult,
      resultSummary: (copy, run) =>
          copy.choiceCorrectCount(run.totalCorrect, run.roundCount),
      tierDescription: (index) {
        final tier = OddOneOutTier.values[index];
        return copy.oddScope(tier.rounds, tier.tiles);
      },
      practice: () => OddOneOutRun(const OddOneOutDeck.practice()),
      playRound: _play,
      actions: (
        active: store.activeOddOneOut,
        latest: store.latestOddOneOut,
        start: (seed, tier) =>
            store.startOddOneOut(seed: seed, tier: OddOneOutTier.values[tier]),
        save: (session, action, activeMs) =>
            store.saveOddOneOut(session, action, activeMs: activeMs),
        saveTime: store.saveOddOneOutTime,
        discard: store.discardOddOneOut,
      ),
    );
  }
}

PlayRound _play(
  BuildContext context,
  ChoiceRun<OddOneOutPuzzle> run,
  ValueChanged<String>? answer,
) {
  final copy = AppLocalizations.of(context);
  final puzzle = run.puzzle;
  final ask = PlayAsk(
    copy.oddHeading,
    note: puzzle.usesFill ? copy.oddCompareThree : copy.oddCompareTwo,
  );
  final reason = PlayAsk(copy.oddExplanation(puzzle.trait.name));
  return PlayRound(
    ask: run.reviewing && !run.correct ? reason : ask,
    asks: [ask, reason],
    minBoard: PlayGrid.least(puzzle.optionCount),
    said: !run.reviewing
        ? null
        : run.correct
        ? copy.oddRight(puzzle.answerIndex + 1)
        : copy.oddReview(run.selected! + 1, puzzle.answerIndex + 1),
    board: PlayGrid(
      count: puzzle.optionCount,
      builder: (context, index) {
        final tile = puzzle.tiles[index];
        final chosen = run.selected == index;
        return PlayPiece(
          order: index,
          face: PlayTheme.of(context).face(run.round),
          settles: chosen,
          look: !run.reviewing
              ? PieceLook.idle
              : index == puzzle.answerIndex
              ? (chosen ? PieceLook.right : PieceLook.answer)
              : chosen
              ? PieceLook.wrong
              : PieceLook.rest,
          label: copy.oddTile(
            index + 1,
            describePatternTile(copy, tile, puzzle.usesFill),
          ),
          onTap: answer == null ? null : () => answer(index.toString()),
          content: (look, ink) =>
              RaisedGlyphs(tile, ink, usesFill: puzzle.usesFill),
        );
      },
    ),
  );
}
