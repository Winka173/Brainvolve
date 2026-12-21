import 'package:flutter/material.dart';

import '../framework/candy_mark.dart';
import '../framework/board_kit.dart';
import '../../l10n/generated/app_localizations.dart';
import '../framework/answer_feedback.dart';
import '../framework/choice_training_screen.dart';
import 'pattern_matrix_board.dart';
import 'pattern_matrix_rules.dart';
import 'shape_sequence_rules.dart';
import 'shape_sequence_session.dart';

class ShapeSequenceScreen extends StatelessWidget {
  const ShapeSequenceScreen({
    super.key,
    required this.initialSeed,
    required this.store,
  });

  final int initialSeed;
  final ShapeSequenceStore store;

  @override
  Widget build(BuildContext context) {
    final copy = AppLocalizations.of(context);
    return ChoiceTrainingScreen<
      ShapeSequenceRun,
      ShapeSequenceSession,
      ShapeSequenceConflict
    >(
      initialSeed: initialSeed,
      title: copy.shapeSequenceTitle,
      introduction: copy.shapeSequenceIntro,
      resultTitle: copy.shapeSequenceResult,
      resultSummary: (copy, run) =>
          copy.choiceCorrectCount(run.totalCorrect, run.roundCount),
      tierDescription: (index) {
        final tier = ShapeSequenceTier.values[index];
        return copy.shapeSequenceScope(tier.rounds, tier.traits);
      },
      practice: () => ShapeSequenceRun(const ShapeSequenceDeck.practice()),
      buildBoard: _board,
      actions: (
        active: store.activeShapeSequence,
        latest: store.latestShapeSequence,
        start: (seed, tier) => store.startShapeSequence(
          seed: seed,
          tier: ShapeSequenceTier.values[tier],
        ),
        save: (session, action, elapsed) =>
            store.saveShapeSequence(session, action, activeMs: elapsed),
        saveTime: store.saveShapeSequenceTime,
        discard: store.discardShapeSequence,
      ),
    );
  }
}

List<Widget> _board(
  BuildContext context,
  ShapeSequenceRun run,
  ValueChanged<String>? act,
) {
  final copy = AppLocalizations.of(context);
  final colors = Theme.of(context).colorScheme;
  final puzzle = run.puzzle;
  String describe(PatternTile tile) =>
      describePatternTile(copy, tile, puzzle.showFill);
  return [
    ChoiceHeading(copy.shapeSequencePrompt),
    const SizedBox(height: 8),
    Text(copy.shapeSequenceRhythm(puzzle.rhythm.name)),
    const SizedBox(height: 12),
    Wrap(
      spacing: 6,
      runSpacing: 6,
      children: [
        for (final (index, tile) in puzzle.shown.indexed)
          Semantics(
            label: copy.shapeSequenceShown(index + 1, describe(tile)),
            excludeSemantics: true,
            child: SizedBox(
              width: 61,
              height: 61,
              child: DecoratedBox(
                decoration: BoxDecoration(
                  color: colors.surfaceContainerHighest,
                  borderRadius: BorderRadius.circular(10),
                ),
                child: Column(
                  children: [
                    Expanded(
                      child: PatternGlyphs(
                        tile: tile,
                        color: colors.onSurface,
                        usesMark: puzzle.showFill,
                      ),
                    ),
                    Padding(
                      padding: const EdgeInsets.only(bottom: 3),
                      child: Text(
                        (index + 1).toString(),
                        style: Theme.of(context).textTheme.labelSmall,
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
        Semantics(
          label: copy.shapeSequenceMissing,
          excludeSemantics: true,
          child: Container(
            width: 61,
            height: 61,
            decoration: BoxDecoration(
              color: colors.primaryContainer,
              border: Border.all(color: colors.primary),
              borderRadius: BorderRadius.circular(10),
            ),
            child: BlankPulse(
              child: Icon(
                Icons.question_mark,
                color: colors.onPrimaryContainer,
              ),
            ),
          ),
        ),
      ],
    ),
    const SizedBox(height: 20),
    LayoutBuilder(
      builder: (context, constraints) {
        const gap = 8.0;
        final width = ((constraints.maxWidth - 3 * gap) / 4).floorToDouble();
        return Wrap(
          spacing: gap,
          runSpacing: gap,
          children: [
            for (final (index, tile) in puzzle.options.indexed)
              ChoiceMark(
                reviewing: run.reviewing,
                answer: index == puzzle.answerIndex,
                chosen: index == run.selected,
                child: SizedBox(
                  width: width,
                  height: 62,
                  child: _option(
                    context,
                    copy.shapeSequenceOption(index + 1, describe(tile)),
                    tile,
                    index,
                    run,
                    act,
                  ),
                ),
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
              ? copy.shapeSequenceRight(puzzle.answerIndex + 1)
              : copy.shapeSequenceWrong(
                  run.selected! + 1,
                  puzzle.answerIndex + 1,
                ),
        ),
      ),
      const SizedBox(height: 8),
      Text(copy.shapeSequenceWhy(describe(puzzle.options[puzzle.answerIndex]))),
    ],
  ];
}

Widget _option(
  BuildContext context,
  String label,
  PatternTile tile,
  int index,
  ShapeSequenceRun run,
  ValueChanged<String>? act,
) {
  final colors = Theme.of(context).colorScheme;
  final right = run.reviewing && index == run.puzzle.answerIndex;
  final wrong = run.reviewing && index == run.selected && !right;
  final fill = right
      ? colors.primaryContainer
      : wrong
      ? colors.errorContainer
      : colors.surfaceContainerLow;
  final ink = right
      ? colors.onPrimaryContainer
      : wrong
      ? colors.onErrorContainer
      : colors.onSurface;
  final choose = act == null ? null : () => act(index.toString());
  return Semantics(
    label: label,
    button: true,
    enabled: choose != null,
    onTap: choose,
    excludeSemantics: true,
    child: OutlinedButton(
      onPressed: choose,
      style: OutlinedButton.styleFrom(
        padding: const EdgeInsets.all(4),
        backgroundColor: fill,
        disabledBackgroundColor: fill,
        side: BorderSide(color: colors.outlineVariant),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
      ),
      child: Stack(
        fit: StackFit.expand,
        children: [
          PatternGlyphs(tile: tile, color: ink, usesMark: run.puzzle.showFill),
          if (right || wrong)
            Positioned(
              top: 0,
              right: 0,
              child: Icon(
                right ? CandyIcons.check : CandyIcons.cross,
                color: ink,
                size: 12,
              ),
            ),
        ],
      ),
    ),
  );
}
