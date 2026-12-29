import 'package:flutter/material.dart';

import '../../core/design/motion.dart';
import '../../l10n/generated/app_localizations.dart';
import '../framework/choice_training_screen.dart';
import '../framework/play/play.dart';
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
      playRound: _play,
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
  cell: (tone, p, cell, value) => switch (value) {
    NonogramPuzzle.filled => const PlayCell(face: PlayTone.lit, value: 1),
    NonogramPuzzle.crossed => PlayCell.given(
      value: 2,
      content: (ink) =>
          CellIcon(Icons.close_rounded, ink.withValues(alpha: .7), size: .55),
    ),
    _ => const PlayCell(),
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
);

PlayRound _play(
  BuildContext context,
  NonogramRun run,
  ValueChanged<String>? act,
) => gridPuzzleRound(
  context,
  run,
  act,
  _look,
  prompt: AppLocalizations.of(context).nonogramPrompt,
  solved: run.reviewing && run.correct
      ? _Reveal(art: run.puzzle.picture.art)
      : null,
);

/// After a solve, the illustration the silhouette came from grows over it.
class _Reveal extends StatelessWidget {
  const _Reveal({required this.art});

  final String art;

  @override
  Widget build(BuildContext context) {
    final copy = AppLocalizations.of(context);
    final image = CuePiece(
      aspect: 1,
      most: 240,
      child: Semantics(
        image: true,
        label: copy.nonogramPicture,
        child: Image.asset(
          'assets/art/subjects/$art.webp',
          fit: BoxFit.contain,
          errorBuilder: (_, _, _) => const SizedBox.shrink(),
        ),
      ),
    );
    if (Motion.still(context)) return image;
    // The grid has its own moment first.
    return TweenAnimationBuilder<double>(
      tween: Tween(begin: 0, end: 1),
      duration: const Duration(milliseconds: 1300),
      builder: (context, t, child) {
        final p = seg(t * 1300, 900, 1300, Curves.easeOutBack);
        return p == 0
            ? const SizedBox()
            : Transform.scale(scale: .3 + .7 * p, child: child);
      },
      child: image,
    );
  }
}
