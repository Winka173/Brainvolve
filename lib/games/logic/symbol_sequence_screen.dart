import 'package:flutter/material.dart';

import '../framework/pick_round.dart';
import '../framework/play/play.dart';
import '../../l10n/generated/app_localizations.dart';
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
      playRound: _play,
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

PlayRound _play(
  BuildContext context,
  SymbolSequenceRun run,
  ValueChanged<String>? act,
) {
  final copy = AppLocalizations.of(context);
  final puzzle = run.puzzle;

  final shown = puzzle.shown;
  final answer = puzzle.options[puzzle.answerIndex];
  final expected = copy.symbolSequenceExpected(_describe(copy, answer));
  final applied = copy.symbolSequenceApplied(
    _operation(copy, puzzle.nextTransform),
  );
  return pickRound(
    context,
    ask: PlayAsk(
      copy.symbolSequencePrompt,
      note: copy.symbolSequencePattern(puzzle.pattern.length),
      line: copy.symbolSequenceCycle,
    ),
    right: PlayAsk(copy.symbolSequenceRight, note: applied),
    wrong: PlayAsk(copy.symbolSequenceWrong, note: expected, line: applied),
    said: [
      if (!run.correct && run.reviewing)
        copy.symbolSequenceSelected(
          _describe(copy, puzzle.options[run.selected!]),
        ),
      expected,
      for (final (index, operation) in puzzle.pattern.indexed)
        copy.symbolSequenceOperation(index + 1, _operation(copy, operation)),
      applied,
    ].join('. '),
    board: PlayPick(
      run: run,
      buffered: false,
      send: act,
      count: puzzle.options.length,
      answer: puzzle.answerIndex,
      selected: run.selected,
      label: (index) => _describe(copy, puzzle.options[index]),
      pad: .04,
      content: (index, ink) => _SymbolCard(puzzle.options[index]),
      stimulus: PlayStimulus(
        aspect: 2,
        child: PlayCells(
          count: shown.length + 1,
          label: (index) => index < shown.length
              ? copy.symbolSequenceShown(
                  index + 1,
                  _describe(copy, shown[index]),
                )
              : copy.symbolSequenceMissing,
          gap: shown.length,
          known: run.reviewing,
          pad: .02,
          builder: (index) =>
              _SymbolCard(index < shown.length ? shown[index] : answer),
        ),
      ),
    ),
  );
}

/// A shape with a pointer on the side it is turned to.
class _SymbolCard extends StatelessWidget {
  const _SymbolCard(this.tile);

  final SymbolForm tile;

  static const _sides = [
    Alignment.topCenter,
    Alignment.centerRight,
    Alignment.bottomCenter,
    Alignment.centerLeft,
  ];

  @override
  Widget build(BuildContext context) => FittedBox(
    child: SizedBox.square(
      dimension: 56,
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
            alignment: _sides[tile.turns],
            child: RotatedBox(
              quarterTurns: tile.turns,
              child: const Icon(Icons.navigation_rounded, size: 15),
            ),
          ),
        ],
      ),
    ),
  );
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
