import 'package:flutter/material.dart';

import '../../l10n/generated/app_localizations.dart';
import '../framework/buffered_round_input.dart';
import '../framework/play/play.dart';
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
      playRound: _play,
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

PlayRound _play(
  BuildContext context,
  ShapeDeductionRun run,
  ValueChanged<String>? act,
) {
  final copy = AppLocalizations.of(context);

  final puzzle = run.puzzle;
  final review = run.reviewing;
  final tight = PlayAsk.tight(context);
  final sideways = PlayFrame.sideways(context);
  final traits = ShapeTrait.values.take(puzzle.tier.traits).toList();
  final visible = review ? puzzle.target : traits.map(run.getChoice).toList();
  final hits = copy.shapeDeductionHits(run.designHits, puzzle.tier.traits);
  final ask = PlayAsk(copy.shapeDeductionBuild, brief: tight);
  final wrong = PlayAsk(copy.shapeDeductionSolution, note: hits, brief: tight);
  final clues = tight
      ? 220.0
      : 24.0 +
            puzzle.clues.length *
                (MediaQuery.sizeOf(context).width < 400 ? 45 : 26);
  final rows = traits.length * (tight ? 80.0 : 68.0);
  final facts = PlayLines([
    for (final (i, clue) in puzzle.clues.indexed)
      copy.shapeDeductionClue(i + 1, _clue(copy, clue)),
  ]);
  final design = CuePiece(
    aspect: 2.4,
    most: 130,
    child: visible[0] == null
        ? const SizedBox.expand()
        : ExcludeSemantics(
            child: PieceInk(
              PlayTone.onFace,
              child: FittedBox(
                child: SizedBox(
                  height: 60,
                  child: Row(
                    mainAxisAlignment: MainAxisAlignment.center,
                    spacing: 4,
                    children: [
                      for (var i = 0; i < (visible[2] ?? 0) + 1; i++)
                        SizedBox.square(
                          dimension:
                              30.0 +
                              9 * (visible.length < 4 ? 1 : visible[3] ?? 0),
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
  );
  return PlayRound(
    ask: review && !run.correct ? wrong : ask,
    asks: [ask, if (review) wrong],
    said: review ? saidVerdict(context, run.correct, hits) : null,
    minBoard: sideways ? 200 : clues + rows + 98,
    action: FilledButton(
      onPressed: act != null && run.canApply(ShapeDeductionRun.gradeAction)
          ? () => act(ShapeDeductionRun.gradeAction)
          : null,
      child: Text(copy.shapeDeductionCheck, textAlign: TextAlign.center),
    ),
    board: BufferedRoundInput(
      run: run,
      send: act,
      builder: (context, queue) {
        final choices = Column(
          children: [
            for (final (t, trait) in traits.indexed)
              Expanded(
                child: Column(
                  children: [
                    Text(
                      _trait(copy, trait),
                      semanticsLabel: review
                          ? copy.shapeDeductionReview(
                              _trait(copy, trait),
                              _option(copy, trait, puzzle.target[trait.index]),
                              _option(copy, trait, run.getChoice(trait)!),
                            )
                          : null,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      textScaler: const TextScaler.linear(1.1),
                      style: playText(context, 14),
                    ),
                    Expanded(
                      child: PlayPad(
                        size: 20,
                        gap: 6,
                        face: PlayTheme.of(context).face(t),
                        direction: Directionality.of(context),
                        rows: [
                          [
                            for (
                              var value = 0;
                              value < puzzle.tier.options;
                              value++
                            )
                              PadKey(
                                text: _option(copy, trait, value),
                                label: copy.shapeDeductionControl(
                                  _trait(copy, trait),
                                  _option(copy, trait, value),
                                ),
                                selected: review
                                    ? null
                                    : run.getChoice(trait) == value,
                                look: review
                                    ? gradedLook(
                                        value,
                                        answer: puzzle.target[trait.index],
                                        chosen: run.getChoice(trait),
                                      )
                                    : run.getChoice(trait) == value
                                    ? PieceLook.lit
                                    : PieceLook.idle,
                                onTap: review
                                    ? null
                                    : () => queue(
                                        ShapeDeductionRun.select(trait, value),
                                      ),
                              ),
                          ],
                        ],
                      ),
                    ),
                    const SizedBox(height: 6),
                  ],
                ),
              ),
          ],
        );
        if (sideways) {
          return Row(
            spacing: 12,
            children: [
              Expanded(child: SingleChildScrollView(child: facts)),
              Expanded(child: choices),
            ],
          );
        }
        return Column(
          spacing: 12,
          children: [
            ConstrainedBox(
              constraints: BoxConstraints(maxHeight: clues),
              child: SingleChildScrollView(child: facts),
            ),
            Expanded(child: design),
            SizedBox(height: rows, child: choices),
          ],
        );
      },
    ),
  );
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
