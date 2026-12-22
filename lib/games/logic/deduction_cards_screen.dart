import 'package:flutter/material.dart';

import '../../l10n/generated/app_localizations.dart';
import '../framework/choice_training_screen.dart';
import '../framework/play/play.dart';
import '../memory/memory_matrix_grid.dart';
import '../memory/memory_matrix_rules.dart';
import 'deduction_cards_rules.dart';
import 'deduction_cards_session.dart';

class DeductionCardsScreen extends StatelessWidget {
  const DeductionCardsScreen({
    super.key,
    required this.initialSeed,
    required this.store,
  });

  final int initialSeed;
  final DeductionCardsStore store;

  @override
  Widget build(BuildContext context) {
    final copy = AppLocalizations.of(context);
    return ChoiceTrainingScreen<
      DeductionCardsRun,
      DeductionCardsSession,
      DeductionCardsConflict
    >(
      initialSeed: initialSeed,
      title: copy.deductionCardsTitle,
      introduction: copy.deductionCardsIntro,
      resultTitle: copy.deductionCardsResult,
      resultSummary: (copy, run) =>
          copy.deductionCardsGrade(run.hits, run.opportunities),
      tierDescription: (index) {
        final tier = DeductionCardsTier.values[index];
        return copy.deductionCardsScope(
          tier.rounds,
          tier.cards,
          tier.eliminations.length,
        );
      },
      practice: () => DeductionCardsRun(const DeductionCardsDeck.practice()),
      playRound: _play,
      showRoundProgress: false,
      progress: (run) => run.clueMarks.length / run.clueCount,
      itemMarks: (run) => run.clueMarks,
      advanceLabel: (copy, run) => run.clueIndex + 1 < run.puzzle.clues.length
          ? copy.deductionCardsNext
          : copy.sequenceNextRound,
      actions: (
        active: store.activeDeductionCards,
        latest: store.latestDeductionCards,
        start: (seed, tier) => store.startDeductionCards(
          seed: seed,
          tier: DeductionCardsTier.values[tier],
        ),
        save: (session, action, elapsed) =>
            store.saveDeductionCards(session, action, activeMs: elapsed),
        saveTime: store.saveDeductionCardsTime,
        discard: store.discardDeductionCards,
      ),
    );
  }
}

PlayRound _play(
  BuildContext context,
  DeductionCardsRun run,
  ValueChanged<String>? act,
) {
  final copy = AppLocalizations.of(context);
  final cards = run.puzzle.cards;
  final available = run.available;
  final clues = run.puzzle.clues.length;
  final clue = _clueText(copy, run.clue);
  final step = copy.deductionCardsClueTitle(run.clueIndex + 1, clues);
  final grade = copy.deductionCardsGrade(run.clueHits, available.length);
  final after = run.clueIndex + 1 == clues
      ? copy.deductionCardsTarget(_description(copy, run.puzzle.target))
      : copy.deductionCardsContinueHelp;
  final ask = PlayAsk(
    clue,
    note: step,
    line: copy.deductionCardsProgress(run.selected.length, available.length),
  );
  bool out(int card) => !run.clue.accepts(cards[card]);
  return PlayRound(
    ask: run.reviewing ? PlayAsk(grade, note: clue, line: after) : ask,
    asks: [
      ask,
      PlayAsk(grade, note: clue, line: after),
    ],
    said: run.reviewing
        ? saidVerdict(context, run.correct, '$grade. $after')
        : null,
    // The target card is worth a look before the next puzzle.
    auto: run.clueIndex + 1 < clues,
    hold: 1500,
    figure: '${run.round + 1}/${run.roundCount}',
    figureLabel: copy.sequenceRound(run.round + 1, run.roundCount),
    minBoard: PlayGrid.least(available.length),
    board: RecallGrid(
      key: ValueKey((run.round, run.clueIndex)),
      run: run,
      send: act,
      count: available.length,
      toggles: true,
      instant: true,
      maxAspect: 1,
      minAspect: .55,
      face: PlayTheme.of(context).face(run.round),
      look: (index) => markLook(
        marked: run.selected.contains(available[index]),
        target: out(available[index]),
        graded: run.reviewing,
      ),
      content: (index, look, ink) => _Emblem(cards[available[index]], ink),
      label: (index) {
        final card = available[index];
        final name = copy.deductionCardsCard(
          card + 1,
          _description(copy, cards[card]),
        );
        if (!run.reviewing) return name;
        final verdict = switch ((!out(card), run.selected.contains(card))) {
          (true, false) => copy.deductionCardsKept,
          (true, true) => copy.deductionCardsShouldKeep,
          (false, true) => copy.deductionCardsEliminated,
          (false, false) => copy.deductionCardsShouldEliminate,
        };
        return '$name. $verdict';
      },
      action: (index) => act == null || run.reviewing
          ? null
          : DeductionCardsRun.select(available[index]),
    ),
    action: FilledButton(
      onPressed: act != null && run.canApply(DeductionCardsRun.gradeAction)
          ? () => act(DeductionCardsRun.gradeAction)
          : null,
      child: Text(copy.deductionCardsCheck, textAlign: TextAlign.center),
    ),
  );
}

/// The shapes of a card in its single or double frame.
class _Emblem extends StatelessWidget {
  const _Emblem(this.card, this.ink);

  final DeductionCard card;
  final Color ink;

  @override
  Widget build(BuildContext context) {
    Widget frame(double radius, Widget child) => DecoratedBox(
      decoration: BoxDecoration(
        border: Border.all(color: ink, width: 2.5),
        borderRadius: BorderRadius.circular(radius),
      ),
      child: Padding(padding: const EdgeInsets.all(5), child: child),
    );
    final shapes = FittedBox(
      child: Row(
        children: [
          for (var item = 0; item < card.quantity; item++)
            MemoryMatrixToken(
              shape: MatrixShape.values[card.shape],
              texture: _texture(card.mark),
              ink: ink,
            ),
        ],
      ),
    );
    return Padding(
      padding: const EdgeInsets.all(9),
      child: SizedBox.expand(
        child: frame(12, card.border == 0 ? shapes : frame(7, shapes)),
      ),
    );
  }
}

MatrixTexture _texture(int mark) => switch (mark) {
  0 => MatrixTexture.outline,
  1 => MatrixTexture.stripes,
  _ => MatrixTexture.dots,
};

String _frame(AppLocalizations copy, int border) =>
    border == 0 ? copy.deductionCardsSingle : copy.deductionCardsDouble;

String _description(AppLocalizations copy, DeductionCard card) =>
    copy.deductionCardsTraits(
      card.quantity,
      matrixShapeName(copy, MatrixShape.values[card.shape]),
      matrixTextureName(copy, _texture(card.mark)),
      _frame(copy, card.border),
    );

String _clueText(AppLocalizations copy, DeductionClue clue) => switch ((
  clue.trait,
  clue.relation,
)) {
  (DeductionTrait.shape, DeductionRelation.either) => copy.deductionCardsEither(
    matrixShapeName(copy, MatrixShape.values[clue.value]),
    _frame(copy, clue.otherBorder!),
  ),
  (DeductionTrait.shape, _) => copy.deductionCardsShape(
    matrixShapeName(copy, MatrixShape.values[clue.value]),
  ),
  (DeductionTrait.quantity, _) => copy.deductionCardsQuantity(clue.value),
  (DeductionTrait.mark, _) => copy.deductionCardsTexture(
    matrixTextureName(copy, _texture(clue.value)),
  ),
  (DeductionTrait.border, _) => copy.deductionCardsExcludeFrame(
    _frame(copy, clue.value),
  ),
};
