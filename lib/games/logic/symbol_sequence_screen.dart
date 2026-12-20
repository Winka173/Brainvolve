import 'package:flutter/material.dart';

import '../framework/board_kit.dart';
import '../../l10n/generated/app_localizations.dart';
import '../framework/answer_feedback.dart';
import '../framework/choice_training_screen.dart';
import '../memory/memory_matrix_grid.dart';
import '../memory/memory_matrix_rules.dart';
import 'symbol_sequence_rules.dart';
import 'symbol_sequence_session.dart';

class SymbolSequenceScreen extends StatelessWidget {
  const SymbolSequenceScreen({
    super.key,
    required this.initialSeed,
    required this.store,
  });

  final int initialSeed;
  final SymbolSequenceStore store;

  @override
  Widget build(BuildContext context) {
    final copy = AppLocalizations.of(context);
    return ChoiceTrainingScreen<
      SymbolSequenceRun,
      SymbolSequenceSession,
      SymbolSequenceConflict
    >(
      initialSeed: initialSeed,
      title: copy.symbolSequenceTitle,
      introduction: copy.symbolSequenceIntro,
      resultTitle: copy.symbolSequenceResult,
      resultSummary: (copy, run) =>
          copy.choiceCorrectCount(run.totalCorrect, run.roundCount),
      tierDescription: (index) {
        final tier = SymbolSequenceTier.values[index];
        return copy.symbolSequenceScope(tier.rounds, tier.period);
      },
      practice: () => SymbolSequenceRun(const SymbolSequenceDeck.practice()),
      buildBoard: _board,
      actions: (
        active: store.activeSymbolSequence,
        latest: store.latestSymbolSequence,
        start: (seed, tier) => store.startSymbolSequence(
          seed: seed,
          tier: SymbolSequenceTier.values[tier],
        ),
        save: (session, action, elapsed) =>
            store.saveSymbolSequence(session, action, activeMs: elapsed),
        saveTime: store.saveSymbolSequenceTime,
        discard: store.discardSymbolSequence,
      ),
    );
  }
}

List<Widget> _board(
  BuildContext context,
  SymbolSequenceRun run,
  ValueChanged<String>? act,
) {
  final copy = AppLocalizations.of(context);
  final colors = Theme.of(context).colorScheme;
  final puzzle = run.puzzle;
  return [
    ChoiceHeading(copy.symbolSequencePrompt),
    const SizedBox(height: 8),
    Text(copy.symbolSequencePattern(puzzle.pattern.length)),
    const SizedBox(height: 8),
    Text(copy.symbolSequenceCycle),
    const SizedBox(height: 12),
    _SymbolRow(
      tileWidth: 58,
      children: [
        for (final (index, tile) in puzzle.shown.indexed)
          Semantics(
            container: true,
            label: copy.symbolSequenceShown(index + 1, _describe(copy, tile)),
            excludeSemantics: true,
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                _SymbolCard(tile: tile),
                const SizedBox(height: 3),
                Text(
                  '${index + 1}',
                  style: Theme.of(context).textTheme.labelMedium,
                ),
              ],
            ),
          ),
        Semantics(
          container: true,
          label: copy.symbolSequenceMissing,
          excludeSemantics: true,
          child: Container(
            width: 58,
            height: 54,
            decoration: BoxDecoration(
              color: colors.primaryContainer,
              border: Border.all(color: colors.primary),
              borderRadius: BorderRadius.circular(12),
            ),
            child: BlankPulse(
              child: Icon(
                Icons.question_mark_rounded,
                color: colors.onPrimaryContainer,
              ),
            ),
          ),
        ),
      ],
    ),
    const SizedBox(height: 20),
    if (!run.reviewing)
      _SymbolRow(
        tileWidth: 62,
        children: [
          for (final (index, tile) in puzzle.options.indexed)
            ChoiceMark(
              reviewing: run.reviewing,
              answer: index == puzzle.answerIndex,
              chosen: index == run.selected,
              child: OutlinedButton(
                onPressed: act == null ? null : () => act('$index'),
                style: OutlinedButton.styleFrom(
                  minimumSize: const Size(62, 58),
                  padding: const EdgeInsets.all(2),
                ),
                child: Semantics(
                  label: _describe(copy, tile),
                  excludeSemantics: true,
                  child: _SymbolCard(tile: tile, decorated: false),
                ),
              ),
            ),
        ],
      ),
    if (run.reviewing) ...[
      ChoiceHeading(
        run.correct ? copy.symbolSequenceRight : copy.symbolSequenceWrong,
      ),
      const SizedBox(height: 8),
      if (!run.correct)
        Text(
          copy.symbolSequenceSelected(
            _describe(copy, puzzle.options[run.selected!]),
          ),
        ),
      Text(
        copy.symbolSequenceExpected(
          _describe(copy, puzzle.options[puzzle.answerIndex]),
        ),
      ),
      const SizedBox(height: 12),
      for (final (index, operation) in puzzle.pattern.indexed)
        Padding(
          padding: const EdgeInsets.only(bottom: 6),
          child: Text(
            copy.symbolSequenceOperation(
              index + 1,
              _operation(copy, operation),
            ),
          ),
        ),
      const SizedBox(height: 4),
      Text(copy.symbolSequenceApplied(_operation(copy, puzzle.nextTransform))),
    ],
  ];
}

class _SymbolRow extends StatelessWidget {
  const _SymbolRow({required this.tileWidth, required this.children});

  final double tileWidth;
  final List<Widget> children;

  @override
  Widget build(BuildContext context) => LayoutBuilder(
    builder: (context, limits) {
      const gap = 8.0;
      final capacity = ((limits.maxWidth + gap) / (tileWidth + gap))
          .floor()
          .clamp(1, children.length);
      final rows = (children.length / capacity).ceil();
      final columns = (children.length / rows).ceil();
      return Align(
        alignment: AlignmentDirectional.centerStart,
        child: SizedBox(
          width: columns * (tileWidth + gap) - gap,
          child: Wrap(spacing: gap, runSpacing: gap, children: children),
        ),
      );
    },
  );
}

class _SymbolCard extends StatelessWidget {
  const _SymbolCard({required this.tile, this.decorated = true});

  final SymbolForm tile;
  final bool decorated;

  static const alignments = [
    Alignment.topCenter,
    Alignment.centerRight,
    Alignment.bottomCenter,
    Alignment.centerLeft,
  ];

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    return Container(
      width: 58,
      height: 54,
      decoration: decorated
          ? BoxDecoration(
              color: colors.surfaceContainerLow,
              border: Border.all(color: colors.outlineVariant),
              borderRadius: BorderRadius.circular(12),
            )
          : null,
      child: Stack(
        children: [
          Center(
            child: MemoryMatrixToken(
              shape: _shape(tile.shape),
              texture: tile.filled
                  ? MatrixTexture.solid
                  : MatrixTexture.outline,
            ),
          ),
          Align(
            alignment: alignments[tile.turns],
            child: RotatedBox(
              quarterTurns: tile.turns,
              child: Icon(
                Icons.navigation_rounded,
                size: 12,
                color: colors.primary,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

MatrixShape _shape(SequenceSymbol shape) => switch (shape) {
  SequenceSymbol.circle => MatrixShape.circle,
  SequenceSymbol.square => MatrixShape.square,
  SequenceSymbol.triangle => MatrixShape.triangle,
  SequenceSymbol.diamond => MatrixShape.diamond,
};

String _describe(AppLocalizations copy, SymbolForm symbol) {
  final direction = switch (symbol.turns) {
    0 => copy.visualSnapshotUp,
    1 => copy.visualSnapshotEast,
    2 => copy.visualSnapshotDown,
    _ => copy.visualSnapshotWest,
  };
  return copy.symbolSequenceTraits(
    matrixShapeName(copy, _shape(symbol.shape)),
    symbol.filled ? copy.memoryMatrixSolid : copy.memoryMatrixOutline,
    direction,
  );
}

String _operation(AppLocalizations copy, SymbolTransform operation) => [
  if (operation.shift == 1) copy.symbolSequenceShapeNext,
  if (operation.shift == 3) copy.symbolSequenceShapePrevious,
  if (operation.turns == 1) copy.symbolSequenceTurnRight,
  if (operation.turns == 2) copy.symbolSequenceTurnAround,
  if (operation.turns == 3) copy.symbolSequenceTurnLeft,
  if (operation.invert) copy.symbolSequenceFlipFill,
].join(' + ');
