import 'package:flutter/material.dart';

import '../framework/candy_mark.dart';
import '../../l10n/generated/app_localizations.dart';
import '../framework/choice_training_screen.dart';
import '../memory/memory_matrix_grid.dart';
import '../memory/memory_matrix_rules.dart';
import 'shape_deduction_rules.dart';
import 'shape_deduction_session.dart';

class ShapeDeductionScreen extends StatelessWidget {
  const ShapeDeductionScreen({
    super.key,
    required this.initialSeed,
    required this.store,
  });

  final int initialSeed;
  final ShapeDeductionStore store;

  @override
  Widget build(BuildContext context) {
    final copy = AppLocalizations.of(context);
    return ChoiceTrainingScreen<
      ShapeDeductionRun,
      ShapeDeductionSession,
      ShapeDeductionConflict
    >(
      initialSeed: initialSeed,
      title: copy.shapeDeductionTitle,
      introduction: copy.shapeDeductionIntro,
      resultTitle: copy.shapeDeductionResult,
      resultSummary: (copy, run) => copy.shapeDeductionHits(
        run.hits,
        run.roundCount * run.puzzle.tier.traits,
      ),
      tierDescription: (index) {
        final tier = ShapeDeductionTier.values[index];
        return copy.shapeDeductionScope(tier.rounds, tier.traits, tier.options);
      },
      practice: () => ShapeDeductionRun(const ShapeDeductionDeck.practice()),
      buildBoard: _board,
      actions: (
        active: store.activeShapeDeduction,
        latest: store.latestShapeDeduction,
        start: (seed, tier) => store.startShapeDeduction(
          seed: seed,
          tier: ShapeDeductionTier.values[tier],
        ),
        save: (session, action, elapsed) =>
            store.saveShapeDeduction(session, action, activeMs: elapsed),
        saveTime: store.saveShapeDeductionTime,
        discard: store.discardShapeDeduction,
      ),
    );
  }
}

List<Widget> _board(
  BuildContext context,
  ShapeDeductionRun run,
  ValueChanged<String>? act,
) {
  final copy = AppLocalizations.of(context);
  final theme = Theme.of(context);
  final colors = theme.colorScheme;
  final puzzle = run.puzzle;
  final traits = ShapeTrait.values.take(puzzle.tier.traits).toList();
  final visible = run.reviewing
      ? puzzle.target
      : traits.map(run.getChoice).toList();
  return [
    ChoiceHeading(copy.shapeDeductionClues),
    const SizedBox(height: 8),
    for (final (index, clue) in puzzle.clues.indexed)
      Padding(
        padding: const EdgeInsets.only(bottom: 6),
        child: Text(copy.shapeDeductionClue(index + 1, _clue(copy, clue))),
      ),
    const SizedBox(height: 10),
    ChoiceHeading(
      run.reviewing ? copy.shapeDeductionSolution : copy.shapeDeductionBuild,
    ),
    const SizedBox(height: 7),
    if (run.reviewing)
      Text(copy.shapeDeductionHits(run.designHits, puzzle.tier.traits)),
    if (visible[0] != null)
      Padding(
        padding: const EdgeInsets.only(top: 7, bottom: 12),
        child: ExcludeSemantics(
          child: DecoratedBox(
            decoration: BoxDecoration(
              color: colors.surfaceContainerLow,
              borderRadius: BorderRadius.circular(11),
            ),
            child: Padding(
              padding: const EdgeInsets.all(8),
              child: Wrap(
                spacing: 4,
                alignment: WrapAlignment.center,
                children: [
                  for (var index = 0; index < (visible[2] ?? 0) + 1; index++)
                    SizedBox.square(
                      dimension:
                          26.0 + 8 * (visible.length < 4 ? 0 : visible[3] ?? 0),
                      child: MemoryMatrixToken(
                        shape: MatrixShape.values[visible[0]!],
                        texture: MatrixTexture.values[visible[1] ?? 0],
                      ),
                    ),
                ],
              ),
            ),
          ),
        ),
      ),
    for (final trait in traits) ...[
      const SizedBox(height: 8),
      if (run.reviewing)
        Text(
          copy.shapeDeductionReview(
            _trait(copy, trait),
            _option(copy, trait, puzzle.target[trait.index]),
            _option(copy, trait, run.getChoice(trait)!),
          ),
          style: theme.textTheme.bodyLarge,
        )
      else ...[
        Text(_trait(copy, trait), style: theme.textTheme.titleSmall),
        const SizedBox(height: 4),
        Wrap(
          spacing: 7,
          runSpacing: 4,
          children: [
            for (var value = 0; value < puzzle.tier.options; value++)
              MergeSemantics(
                child: Semantics(
                  checked: run.getChoice(trait) == value,
                  inMutuallyExclusiveGroup: true,
                  child: OutlinedButton(
                    onPressed: act == null
                        ? null
                        : () => act(ShapeDeductionRun.select(trait, value)),
                    style: OutlinedButton.styleFrom(
                      minimumSize: const Size(52, 48),
                      backgroundColor: run.getChoice(trait) == value
                          ? colors.primaryContainer
                          : null,
                      padding: const EdgeInsets.symmetric(horizontal: 10),
                    ),
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Flexible(
                          child: Text(
                            _option(copy, trait, value),
                            semanticsLabel: copy.shapeDeductionControl(
                              _trait(copy, trait),
                              _option(copy, trait, value),
                            ),
                          ),
                        ),
                        if (run.getChoice(trait) == value) ...[
                          const SizedBox(width: 4),
                          const Icon(CandyIcons.check, size: 15),
                        ],
                      ],
                    ),
                  ),
                ),
              ),
          ],
        ),
      ],
    ],
    if (!run.reviewing) ...[
      const SizedBox(height: 14),
      FilledButton(
        onPressed: act == null || !run.canApply(ShapeDeductionRun.gradeAction)
            ? null
            : () => act(ShapeDeductionRun.gradeAction),
        child: Text(copy.shapeDeductionCheck),
      ),
    ],
  ];
}

String _trait(AppLocalizations copy, ShapeTrait trait) => switch (trait) {
  ShapeTrait.shape => copy.shapeDeductionShape,
  ShapeTrait.texture => copy.shapeDeductionTexture,
  ShapeTrait.quantity => copy.shapeDeductionQuantity,
  ShapeTrait.size => copy.shapeDeductionSize,
};

String _option(AppLocalizations copy, ShapeTrait trait, int value) =>
    switch (trait) {
      ShapeTrait.shape => matrixShapeName(copy, MatrixShape.values[value]),
      ShapeTrait.texture => matrixTextureName(
        copy,
        MatrixTexture.values[value],
      ),
      ShapeTrait.quantity => '${value + 1}',
      ShapeTrait.size => switch (value) {
        0 => copy.shapeDeductionSmall,
        1 => copy.shapeDeductionMedium,
        2 => copy.shapeDeductionLarge,
        _ => copy.shapeDeductionXL,
      },
    };

String _clue(AppLocalizations copy, ShapeClue clue) {
  String claim(ShapeClaim claim) => copy.shapeDeductionControl(
    _trait(copy, claim.trait),
    _option(copy, claim.trait, claim.value),
  );
  final left = claim(clue.left);
  final right = claim(clue.right);
  return switch (clue.relation) {
    ShapeRelation.exactlyOne => copy.shapeDeductionExactlyOne(left, right),
    ShapeRelation.neither => copy.shapeDeductionNeither(left, right),
    ShapeRelation.implies => copy.shapeDeductionImplies(left, right),
    ShapeRelation.equivalent => copy.shapeDeductionEquivalent(left, right),
  };
}
