import 'package:flutter/material.dart';

import '../../l10n/generated/app_localizations.dart';
import '../framework/choice_training_screen.dart';
import '../framework/play/play.dart';
import '../framework/puzzle_levels.dart';
import 'machine_round.dart';
import 'sliding_puzzle_rules.dart';
import 'sliding_puzzle_session.dart';
import 'sokoban_screen.dart' show SwipeMoves;

class SlidingPuzzleScreen extends StatelessWidget {
  const SlidingPuzzleScreen({
    super.key,
    required this.initialSeed,
    required this.store,
    this.levelStore,
  });

  final int initialSeed;
  final SlidingPuzzleStore store;
  final PuzzleLevelStore? levelStore;

  @override
  Widget build(BuildContext context) {
    final copy = AppLocalizations.of(context);
    return ChoiceTrainingScreen<
      SlidingPuzzleRun,
      SlidingPuzzleSession,
      SlidingPuzzleConflict
    >(
      initialSeed: initialSeed,
      levelStore: levelStore,
      levelGameId: SlidingPuzzleDeck.gameId,
      levelDifficulty: (seed, tier) => SlidingPuzzleDeck(
        seed: seed,
        tier: SlidingPuzzleTier.values[tier],
      ).puzzles.fold<int>(0, (sum, p) => sum + p.scrambleMoves).toDouble(),
      title: copy.slidingPuzzleTitle,
      introduction: copy.slidingPuzzleIntro,
      resultTitle: copy.slidingPuzzleResult,
      resultSummary: (copy, run) =>
          copy.sokobanSummary(run.totalCorrect, run.roundCount),
      tierDescription: (index) {
        final tier = SlidingPuzzleTier.values[index];
        return copy.slidingPuzzleScope(tier.rounds, tier.size, tier.scramble);
      },
      practice: () => SlidingPuzzleRun(SlidingPuzzleDeck.practice()),
      playRound: _play,
      actions: (
        active: store.activeSlidingPuzzle,
        latest: store.latestSlidingPuzzle,
        start: (seed, tier) => store.startSlidingPuzzle(
          seed: seed,
          tier: SlidingPuzzleTier.values[tier],
        ),
        save: (session, action, elapsed) =>
            store.saveSlidingPuzzle(session, action, activeMs: elapsed),
        saveTime: store.saveSlidingPuzzleTime,
        discard: store.discardSlidingPuzzle,
      ),
    );
  }
}

PlayRound _play(
  BuildContext context,
  SlidingPuzzleRun run,
  ValueChanged<String>? act,
) {
  final copy = AppLocalizations.of(context);
  final n = run.puzzle.size;
  final board = run.board;
  return machineRound(
    context,
    run: run,
    act: act,
    prompt: copy.slidingPuzzlePrompt,
    solved: copy.sokobanCorrect(run.moves),
    failed: copy.sokobanIncorrect,
    help: copy.slidingPuzzleHelp,
    exhausted: run.exhausted,
    undo: (copy.sokobanRestart, SlidingPuzzleRun.restartAction),
    quiet: [(copy.sokobanGiveUp, SlidingPuzzleRun.giveUpAction)],
    minBoard: n * 56 + 60,
    board: (send, press) => PlayScene(
      most: 460,
      label: copy.slidingPuzzleStatus(
        [
          for (var r = 0; r < n; r++)
            [
              for (var c = 0; c < n; c++)
                board[r * n + c] == 0
                    ? copy.slidingPuzzleGap
                    : '${board[r * n + c]}',
            ].join(' '),
        ].join(' · '),
        run.moves,
      ),
      // A swipe moves the tile next to the gap in that direction.
      wrap: (size, scene) => SwipeMoves(
        onMove: (move) {
          final gap = board.indexOf(0);
          final r = gap ~/ n - move.dr, c = gap % n - move.dc;
          if (run.reviewing || r < 0 || c < 0 || r >= n || c >= n) return;
          press(SlidingPuzzleRun.slideAction(r * n + c))?.call();
        },
        child: scene,
      ),
      layers: (size) {
        final unit = size.width / n;
        return [
          for (var tile = 1; tile < n * n; tile++)
            () {
              final i = board.indexOf(tile);
              return SceneMove(
                key: ValueKey('tile-$tile'),
                rect: Rect.fromLTWH(
                  (i % n) * unit,
                  (i ~/ n) * unit,
                  unit,
                  unit,
                ).deflate(4),
                child: PlayPiece(
                  quick: true,
                  // A tile in its place has settled.
                  face: tile == i + 1
                      ? PlayTheme.of(context).face(run.round)
                      : PlayTone.plain,
                  look: run.correct ? PieceLook.right : PieceLook.idle,
                  wave: run.correct ? i * 40 : 0,
                  label: copy.slidingPuzzleTile(tile, i ~/ n + 1, i % n + 1),
                  onTap: press(SlidingPuzzleRun.slideAction(i)),
                  content: (look, ink) => CellText('$tile', ink, size: .56),
                ),
              );
            }(),
        ];
      },
    ),
  );
}
