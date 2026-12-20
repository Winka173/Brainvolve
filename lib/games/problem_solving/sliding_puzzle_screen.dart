import 'package:flutter/material.dart';

import '../../l10n/generated/app_localizations.dart';
import '../framework/buffered_round_input.dart';
import '../framework/choice_training_screen.dart';
import '../framework/puzzle_levels.dart';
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
      ruleLine: (copy) => copy.ruleSlidingPuzzle,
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
      buildBoard: (context, run, act) => [
        BufferedRoundInput(
          key: ValueKey(run.round),
          run: run,
          send: act,
          builder: (context, submit) => _SlidingBoard(run, submit),
        ),
      ],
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

class _SlidingBoard extends StatelessWidget {
  const _SlidingBoard(this.run, this.submit);

  final SlidingPuzzleRun run;
  final ValueChanged<String> submit;

  @override
  Widget build(BuildContext context) {
    final copy = AppLocalizations.of(context);
    final colors = Theme.of(context).colorScheme;
    final n = run.puzzle.size;
    final board = run.board;
    VoidCallback? perform(String action) =>
        run.canApply(action) ? () => submit(action) : null;
    final rows = [
      for (var r = 0; r < n; r++)
        [
          for (var c = 0; c < n; c++)
            board[r * n + c] == 0
                ? copy.slidingPuzzleGap
                : '${board[r * n + c]}',
        ].join(' '),
    ].join(' · ');
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        ChoiceHeading(
          !run.reviewing
              ? copy.slidingPuzzlePrompt
              : run.correct
              ? copy.sokobanCorrect(run.moves)
              : copy.sokobanIncorrect,
        ),
        const SizedBox(height: 4),
        Semantics(
          liveRegion: true,
          child: Text(copy.slidingPuzzleStatus(rows, run.moves)),
        ),
        const SizedBox(height: 8),
        Center(
          child: SwipeMoves(
            // Swiping moves the tile next to the gap in that direction.
            onMove: (move) {
              final gap = board.indexOf(0);
              final r = gap ~/ n - move.dr, c = gap % n - move.dc;
              if (run.reviewing || r < 0 || c < 0 || r >= n || c >= n) return;
              perform(SlidingPuzzleRun.slideAction(r * n + c))?.call();
            },
            child: Column(
              children: [
                for (var r = 0; r < n; r++)
                  Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      for (var c = 0; c < n; c++)
                        Padding(
                          padding: const EdgeInsets.all(2),
                          child: SizedBox.square(
                            dimension: n == 3 ? 72 : 58,
                            child: board[r * n + c] == 0
                                ? DecoratedBox(
                                    decoration: BoxDecoration(
                                      border: Border.all(
                                        color: colors.outlineVariant,
                                      ),
                                      borderRadius: BorderRadius.circular(8),
                                    ),
                                  )
                                : FilledButton.tonal(
                                    style: FilledButton.styleFrom(
                                      padding: EdgeInsets.zero,
                                      shape: RoundedRectangleBorder(
                                        borderRadius: BorderRadius.circular(8),
                                      ),
                                    ),
                                    onPressed: run.reviewing
                                        ? null
                                        : perform(
                                            SlidingPuzzleRun.slideAction(
                                              r * n + c,
                                            ),
                                          ),
                                    child: Semantics(
                                      excludeSemantics: true,
                                      label: copy.slidingPuzzleTile(
                                        board[r * n + c],
                                        r + 1,
                                        c + 1,
                                      ),
                                      child: Text(
                                        '${board[r * n + c]}',
                                        style: Theme.of(
                                          context,
                                        ).textTheme.titleLarge,
                                      ),
                                    ),
                                  ),
                          ),
                        ),
                    ],
                  ),
              ],
            ),
          ),
        ),
        const SizedBox(height: 8),
        if (!run.reviewing) ...[
          Text(copy.slidingPuzzleHelp),
          if (run.exhausted) Text(copy.spatialGridLimit),
          TextButton(
            onPressed: perform(SlidingPuzzleRun.restartAction),
            child: Text(copy.sokobanRestart),
          ),
          OutlinedButton(
            onPressed: perform(SlidingPuzzleRun.giveUpAction),
            child: Text(copy.sokobanGiveUp),
          ),
        ],
      ],
    );
  }
}
