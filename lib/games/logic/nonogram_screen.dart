import 'package:flutter/material.dart';

import '../../core/design/motion.dart';
import '../../l10n/generated/app_localizations.dart';
import '../framework/choice_training_screen.dart';
import '../framework/puzzle_levels.dart';
import 'grid_puzzle.dart';
import 'grid_puzzle_board.dart';
import 'nonogram_rules.dart';
import 'nonogram_session.dart';

class NonogramScreen extends StatelessWidget {
  const NonogramScreen({
    super.key,
    required this.initialSeed,
    required this.store,
    this.levelStore,
  });

  final int initialSeed;
  final NonogramStore store;
  final PuzzleLevelStore? levelStore;

  @override
  Widget build(BuildContext context) {
    final copy = AppLocalizations.of(context);
    return ChoiceTrainingScreen<NonogramRun, NonogramSession, NonogramConflict>(
      initialSeed: initialSeed,
      levelStore: levelStore,
      levelGameId: NonogramDeck.gameId,
      ruleLine: (copy) => copy.ruleNonogram,
      title: copy.nonogramTitle,
      introduction: copy.nonogramIntro,
      resultTitle: copy.nonogramResult,
      resultSummary: (copy, run) =>
          copy.gridSolvedCount(run.solvedCount, run.roundCount),
      tierDescription: (index) {
        final tier = NonogramTier.values[index];
        return copy.gridScope(tier.rounds, tier.size, tier.size);
      },
      practice: () => GridPuzzleRun(NonogramDeck.practice().puzzles),
      buildBoard: _board,
      actions: (
        active: store.activeNonogram,
        latest: store.latestNonogram,
        start: (seed, tier) =>
            store.startNonogram(seed: seed, tier: NonogramTier.values[tier]),
        save: (session, action, elapsed) =>
            store.saveNonogram(session, action, activeMs: elapsed),
        saveTime: store.saveNonogramTime,
        discard: store.discardNonogram,
      ),
    );
  }
}

final _look = GridLook<NonogramPuzzle>(
  cell: (context, p, cell, value) => switch (value) {
    NonogramPuzzle.filled => Container(
      margin: const EdgeInsets.all(2),
      decoration: BoxDecoration(
        color: Theme.of(context).colorScheme.onSurface,
        borderRadius: BorderRadius.circular(3),
      ),
    ),
    NonogramPuzzle.crossed => Icon(
      Icons.close_rounded,
      size: 16,
      color: Theme.of(context).colorScheme.outline,
    ),
    _ => const SizedBox.shrink(),
  },
  cellLabel: (copy, p, cell, value) =>
      copy.gridCellLabel(cell ~/ p.cols + 1, cell % p.cols + 1, switch (value) {
        NonogramPuzzle.filled => copy.nonogramFilled,
        NonogramPuzzle.crossed => copy.nonogramCrossed,
        _ => copy.gridEmpty,
      }),
  top: (p) => [
    for (var c = 0; c < p.cols; c++)
      p.colClue(c).isEmpty ? '0' : p.colClue(c).join('\n'),
  ],
  left: (p) => [
    for (var r = 0; r < p.rows; r++)
      p.rowClue(r).isEmpty ? '0' : p.rowClue(r).join(' '),
  ],
  lineDone: (p, cells, i, {required row}) => p.lineDone(cells, i, row: row),
  maxCell: 44,
);

List<Widget> _board(
  BuildContext context,
  NonogramRun run,
  ValueChanged<String>? act,
) {
  final copy = AppLocalizations.of(context);
  return [
    ...gridPuzzleBoard(context, run, act, _look, prompt: copy.nonogramPrompt),
    if (run.reviewing && run.correct) ...[
      const SizedBox(height: 12),
      _Reveal(art: run.puzzle.picture.art),
    ],
  ];
}

/// After a solve, the illustration the silhouette came from grows into view.
class _Reveal extends StatelessWidget {
  const _Reveal({required this.art});

  final String art;

  @override
  Widget build(BuildContext context) {
    final copy = AppLocalizations.of(context);
    final image = Semantics(
      image: true,
      label: copy.nonogramPicture,
      child: Image.asset(
        'assets/art/subjects/$art.webp',
        height: 140,
        fit: BoxFit.contain,
        errorBuilder: (_, _, _) => const SizedBox.shrink(),
      ),
    );
    if (Motion.still(context)) return Center(child: image);
    return Center(
      child: TweenAnimationBuilder<double>(
        tween: Tween(begin: .3, end: 1),
        duration: Motion.of(context, MotionToken.spatial),
        curve: MotionToken.spatial.curve,
        builder: (context, t, child) => Transform.scale(
          scale: t,
          child: Opacity(opacity: ((t - .3) / .7).clamp(0, 1), child: child),
        ),
        child: image,
      ),
    );
  }
}
