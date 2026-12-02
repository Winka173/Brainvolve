import 'package:flutter/material.dart';

import '../../l10n/generated/app_localizations.dart';
import '../framework/choice_training_screen.dart';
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
      buildBoard: _board,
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

List<Widget> _board(
  BuildContext context,
  DeductionCardsRun run,
  ValueChanged<String>? act,
) {
  final copy = AppLocalizations.of(context);
  final last = run.clueIndex + 1 == run.puzzle.clues.length;
  final selected = run.selected;
  return [
    ChoiceHeading(
      copy.deductionCardsClueTitle(run.clueIndex + 1, run.puzzle.clues.length),
    ),
    const SizedBox(height: 8),
    Text(
      _clueText(copy, run.clue),
      style: Theme.of(context).textTheme.titleMedium,
    ),
    const SizedBox(height: 8),
    Text(
      run.reviewing
          ? copy.deductionCardsGrade(run.clueHits, run.available.length)
          : copy.deductionCardsProgress(selected.length, run.available.length),
    ),
    const SizedBox(height: 12),
    LayoutBuilder(
      builder: (context, limits) {
        const spacing = 8.0;
        final columns = limits.maxWidth >= 510 ? 3 : 2;
        final width = (limits.maxWidth - spacing * (columns - 1)) / columns;
        return Wrap(
          spacing: spacing,
          runSpacing: spacing,
          children: [
            for (final index in run.available)
              SizedBox(
                width: width,
                child: _Candidate(
                  index: index,
                  card: run.puzzle.cards[index],
                  selected: selected.contains(index),
                  kept: run.reviewing
                      ? run.clue.accepts(run.puzzle.cards[index])
                      : null,
                  toggle: act == null
                      ? null
                      : () => act(DeductionCardsRun.select(index)),
                ),
              ),
          ],
        );
      },
    ),
    if (run.reviewing) ...[
      const SizedBox(height: 12),
      Text(
        last
            ? copy.deductionCardsTarget(_description(copy, run.puzzle.target))
            : copy.deductionCardsContinueHelp,
      ),
    ] else ...[
      const SizedBox(height: 14),
      FilledButton(
        onPressed: act != null && run.canApply(DeductionCardsRun.gradeAction)
            ? () => act(DeductionCardsRun.gradeAction)
            : null,
        child: Text(copy.deductionCardsCheck),
      ),
    ],
  ];
}

class _Candidate extends StatelessWidget {
  const _Candidate({
    required this.index,
    required this.card,
    required this.selected,
    required this.kept,
    required this.toggle,
  });

  final int index;
  final DeductionCard card;
  final bool selected;
  final bool? kept;
  final VoidCallback? toggle;

  @override
  Widget build(BuildContext context) {
    final copy = AppLocalizations.of(context);
    final theme = Theme.of(context);
    final colors = theme.colorScheme;
    final name = _description(copy, card);
    final survival = kept;
    final verdict = survival == null
        ? null
        : switch ((survival, selected)) {
            (true, false) => copy.deductionCardsKept,
            (true, true) => copy.deductionCardsShouldKeep,
            (false, true) => copy.deductionCardsEliminated,
            (false, false) => copy.deductionCardsShouldEliminate,
          };
    final contents = Padding(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 10),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          _Emblem(card),
          const SizedBox(height: 7),
          Text(
            name,
            textAlign: TextAlign.center,
            style: theme.textTheme.bodySmall,
          ),
          if (verdict != null) ...[
            const SizedBox(height: 6),
            Text(
              verdict,
              textAlign: TextAlign.center,
              style: theme.textTheme.labelLarge,
            ),
          ],
        ],
      ),
    );
    if (survival != null) {
      return Card(
        margin: EdgeInsets.zero,
        color: selected == survival
            ? colors.errorContainer
            : colors.surfaceContainerLow,
        child: contents,
      );
    }
    return Semantics(
      selected: selected,
      child: OutlinedButton(
        onPressed: toggle,
        style: OutlinedButton.styleFrom(
          minimumSize: const Size(0, 48),
          padding: EdgeInsets.zero,
          backgroundColor: selected
              ? colors.primaryContainer
              : colors.surfaceContainerLow,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(14),
          ),
        ),
        child: Semantics(
          label: copy.deductionCardsCard(index + 1, name),
          excludeSemantics: true,
          child: contents,
        ),
      ),
    );
  }
}

class _Emblem extends StatelessWidget {
  const _Emblem(this.card);

  final DeductionCard card;

  @override
  Widget build(BuildContext context) {
    final line = Theme.of(context).colorScheme.outline;
    final icons = Wrap(
      alignment: WrapAlignment.center,
      children: [
        for (var item = 0; item < card.quantity; item++)
          MemoryMatrixToken(
            shape: MatrixShape.values[card.shape],
            texture: _texture(card.mark),
          ),
      ],
    );
    return Container(
      decoration: BoxDecoration(
        border: Border.all(color: line),
        borderRadius: BorderRadius.circular(7),
      ),
      padding: const EdgeInsets.all(2),
      child: card.border == 0
          ? icons
          : DecoratedBox(
              decoration: BoxDecoration(
                border: Border.all(color: line),
                borderRadius: BorderRadius.circular(5),
              ),
              child: icons,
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
