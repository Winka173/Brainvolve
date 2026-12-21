import 'package:flutter/material.dart';

import '../framework/candy_mark.dart';
import '../../l10n/generated/app_localizations.dart';
import '../framework/choice_run.dart';
import '../framework/choice_training_screen.dart';
import '../patterns/pattern_matrix_board.dart';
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
      buildBoard: _board,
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

List<Widget> _board(
  BuildContext context,
  ChoiceRun<OddOneOutPuzzle> run,
  ValueChanged<String>? answer,
) {
  final copy = AppLocalizations.of(context);
  final puzzle = run.puzzle;
  return [
    ChoiceHeading(copy.oddHeading),
    const SizedBox(height: 8),
    Text(puzzle.usesFill ? copy.oddCompareThree : copy.oddCompareTwo),
    const SizedBox(height: 16),
    LayoutBuilder(
      builder: (context, bounds) {
        const gap = 8.0;
        final columns = switch (puzzle.optionCount) {
          4 when bounds.maxWidth < 478 => 2,
          7 when bounds.maxWidth >= 350 => 4,
          _ => bounds.maxWidth >= 478 ? 4 : 3,
        };
        final size = ((bounds.maxWidth - gap * (columns - 1)) / columns)
            .floorToDouble();
        return Wrap(
          spacing: gap,
          runSpacing: gap,
          children: [
            for (final (index, _) in puzzle.tiles.indexed)
              SizedBox(
                width: size,
                height: 94,
                child: _option(context, copy, run, index, answer),
              ),
          ],
        );
      },
    ),
    if (run.reviewing) ...[
      const SizedBox(height: 16),
      Semantics(
        liveRegion: true,
        child: Text(
          run.correct
              ? copy.oddRight(puzzle.answerIndex + 1)
              : copy.oddReview(run.selected! + 1, puzzle.answerIndex + 1),
        ),
      ),
      const SizedBox(height: 8),
      Text(copy.oddExplanation(puzzle.trait.name)),
    ],
  ];
}

Widget _option(
  BuildContext context,
  AppLocalizations copy,
  ChoiceRun<OddOneOutPuzzle> run,
  int index,
  ValueChanged<String>? answer,
) {
  final puzzle = run.puzzle;
  final tile = puzzle.tiles[index];
  final colors = Theme.of(context).colorScheme;
  final correct = run.reviewing && index == puzzle.answerIndex;
  final missed = run.reviewing && run.selected == index && !correct;
  final text = copy.oddTile(
    index + 1,
    describePatternTile(copy, tile, puzzle.usesFill),
  );
  final onPressed = answer == null ? null : () => answer(index.toString());
  final color = correct
      ? colors.onPrimaryContainer
      : missed
      ? colors.onErrorContainer
      : colors.onSurface;
  return Semantics(
    button: true,
    enabled: onPressed != null,
    label: text,
    onTap: onPressed,
    excludeSemantics: true,
    child: OutlinedButton(
      onPressed: onPressed,
      style: OutlinedButton.styleFrom(
        padding: const EdgeInsets.all(5),
        backgroundColor: colors.surfaceContainerLow,
        disabledBackgroundColor: correct
            ? colors.primaryContainer
            : missed
            ? colors.errorContainer
            : colors.surfaceContainerLow,
        side: BorderSide(color: colors.outlineVariant),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
      ),
      child: Column(
        children: [
          Expanded(
            child: PatternGlyphs(
              tile: tile,
              color: color,
              usesMark: puzzle.usesFill,
            ),
          ),
          Row(
            mainAxisAlignment: MainAxisAlignment.center,
            spacing: 5,
            children: [
              Text((index + 1).toString(), style: TextStyle(color: color)),
              if (correct || missed)
                Icon(
                  correct ? CandyIcons.check : CandyIcons.cross,
                  color: color,
                  size: 17,
                ),
            ],
          ),
        ],
      ),
    ),
  );
}
