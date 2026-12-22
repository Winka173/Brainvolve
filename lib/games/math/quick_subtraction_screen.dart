import 'package:flutter/material.dart';

import '../../l10n/generated/app_localizations.dart';
import '../framework/play/play.dart';
import '../framework/choice_training_screen.dart';
import 'quick_subtraction_rules.dart';
import 'quick_subtraction_session.dart';

class QuickSubtractionScreen extends StatelessWidget {
  const QuickSubtractionScreen({
    super.key,
    required this.initialSeed,
    required this.store,
  });

  final int initialSeed;
  final SubtractionStore store;

  @override
  Widget build(BuildContext context) {
    final copy = AppLocalizations.of(context);
    return ChoiceTrainingScreen<
      SubtractionRun,
      SubtractionSession,
      SubtractionConflict
    >(
      initialSeed: initialSeed,
      title: copy.subtractionTitle,
      introduction: copy.subtractionIntro,
      resultTitle: copy.subtractionResult,
      resultSummary: (copy, run) =>
          copy.choiceCorrectCount(run.totalCorrect, run.roundCount),
      tierDescription: (index) {
        final tier = SubtractionTier.values[index];
        return copy.subtractionScope(
          tier.rounds,
          tier.magnitude,
          tier.negativeQuestions,
        );
      },
      practice: () => SubtractionRun(const SubtractionDeck.practice()),
      playRound: _play,
      actions: (
        active: store.activeSubtraction,
        latest: store.latestSubtraction,
        start: (seed, tier) => store.startSubtraction(
          seed: seed,
          tier: SubtractionTier.values[tier],
        ),
        save: (previous, action, elapsed) =>
            store.saveSubtraction(previous, action, activeMs: elapsed),
        saveTime: store.saveSubtractionTime,
        discard: store.discardSubtraction,
      ),
    );
  }
}

PlayRound _play(
  BuildContext context,
  SubtractionRun run,
  ValueChanged<String>? act,
) {
  final copy = AppLocalizations.of(context);

  final puzzle = run.puzzle;
  final review = run.reviewing;
  final solution = '${puzzle.left} − ${puzzle.right} = ${puzzle.answer}';
  final said = !review
      ? null
      : run.correct
      ? copy.subtractionRight(solution)
      : copy.subtractionReview(puzzle.choices[run.selected!], solution);
  final hint = puzzle.answer < 0
      ? copy.subtractionNegative
      : puzzle.borrows > 0
      ? copy.subtractionBorrow(puzzle.borrows)
      : null;
  final ask = PlayAsk(copy.subtractionPrompt);
  final wrong = PlayAsk(
    copy.subtractionPrompt,
    note: copy.subtractionReview(puzzle.answer, solution),
    line: hint,
  );
  return PlayRound(
    ask: review && !run.correct
        ? PlayAsk(copy.subtractionPrompt, note: said, line: hint)
        : ask,
    asks: [ask, wrong],
    said: said,
    minBoard: 120 + PlayGrid.least(puzzle.choices.length),
    board: SampleBoard(
      height: 170,
      aspect: 2.1,
      share: .34,
      sample: CueFormula(
        review ? solution : '${puzzle.left} − ${puzzle.right}',
        label: copy.subtractionEquation(puzzle.left, puzzle.right),
      ),
      board: PlayGrid(
        count: puzzle.choices.length,
        maxAspect: 2.2,
        builder: (context, i) => PlayPiece(
          order: i,
          look: gradedLook(
            i,
            answer: puzzle.answerIndex,
            chosen: run.selected,
            graded: review,
          ),
          face: PlayTheme.of(context).face(run.round),
          settles: i == run.selected,
          label: '${puzzle.choices[i]}',
          onTap: act == null || review ? null : () => act('$i'),
          content: (look, ink) => PieceText(
            '${puzzle.choices[i]}'.replaceFirst('-', '−'),
            color: ink,
            size: 40,
            direction: TextDirection.ltr,
          ),
        ),
      ),
    ),
  );
}
