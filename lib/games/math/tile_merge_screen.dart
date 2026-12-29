import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../../l10n/generated/app_localizations.dart';
import '../framework/buffered_round_input.dart';
import '../framework/choice_training_screen.dart';
import '../framework/play/play.dart';
import '../problem_solving/sokoban_rules.dart' show Move;
import '../problem_solving/sokoban_screen.dart' show SwipeMoves;
import 'tile_merge_rules.dart';
import 'tile_merge_session.dart';

class TileMergeScreen extends StatelessWidget {
  const TileMergeScreen({
    super.key,
    required this.initialSeed,
    required this.store,
  });

  final int initialSeed;
  final TileMergeStore store;

  @override
  Widget build(BuildContext context) {
    final copy = AppLocalizations.of(context);
    return ChoiceTrainingScreen<
      TileMergeRun,
      TileMergeSession,
      TileMergeConflict
    >(
      initialSeed: initialSeed,
      title: copy.tileMergeTitle,
      introduction: copy.tileMergeIntro,
      resultTitle: copy.tileMergeResult,
      resultSummary: (copy, run) => copy.tileMergeSummary(run.best, run.moves),
      tierDescription: (index) {
        final tier = TileMergeTier.values[index];
        return copy.tileMergeScope(tier.target, tier.moveLimit);
      },
      practice: () => TileMergeRun(TileMergeDeck.practice()),
      playRound: _play,
      actions: (
        active: store.activeTileMerge,
        latest: store.latestTileMerge,
        start: (seed, tier) =>
            store.startTileMerge(seed: seed, tier: TileMergeTier.values[tier]),
        save: (session, action, elapsed) =>
            store.saveTileMerge(session, action, activeMs: elapsed),
        saveTime: store.saveTileMergeTime,
        discard: store.discardTileMerge,
      ),
    );
  }
}

/// The faces climb from pale to strong; the number says the same.
Color _face(int value) => switch (value) {
  2 => PlayTone.plain,
  4 => const Color(0xffffeaa8),
  8 => PlayTone.pop,
  16 => const Color(0xffffb85c),
  32 => PlayTone.lit,
  64 => const Color(0xffff9680),
  128 => const Color(0xffffa9cf),
  256 => const Color(0xffd9b8ff),
  512 => const Color(0xff9ad8ff),
  _ => const Color(0xffa5ece6),
};

PlayRound _play(
  BuildContext context,
  TileMergeRun run,
  ValueChanged<String>? act,
) {
  final copy = AppLocalizations.of(context);
  final playing = PlayAsk(copy.tileMergeStatus(run.best, run.movesLeft));
  final reached = PlayAsk(copy.tileMergeReached(run.deck.tier.target));
  final ended = PlayAsk(copy.tileMergeEnded(run.best));
  return PlayRound(
    ask: !run.reviewing
        ? playing
        : run.correct
        ? reached
        : ended,
    asks: [playing, reached, ended],
    minBoard: 330,
    auto: false,
    // One long game: the line fills with the moves, not the rounds.
    progress: run.moves / run.deck.tier.moveLimit,
    figure: '${run.best}/${run.deck.tier.target}',
    figureLabel: playing.title,
    board: BufferedRoundInput(
      run: run,
      send: act,
      builder: (context, queue) {
        const letters = {
          Move.left: 'l',
          Move.up: 'u',
          Move.down: 'd',
          Move.right: 'r',
        };
        void send(String action) {
          if (!run.reviewing) queue(action);
        }

        final keys = {
          LogicalKeyboardKey.arrowUp: 'u',
          LogicalKeyboardKey.arrowDown: 'd',
          LogicalKeyboardKey.arrowLeft: 'l',
          LogicalKeyboardKey.arrowRight: 'r',
        };
        return Column(
          children: [
            Expanded(
              child: SwipeMoves(
                onMove: (move) => send(letters[move]!),
                child: Semantics(
                  container: true,
                  excludeSemantics: true,
                  label: copy.tileMergeBoard(
                    [
                      for (var r = 0; r < 4; r++)
                        run.board
                            .sublist(r * 4, r * 4 + 4)
                            .map((v) => v == 0 ? '-' : '$v')
                            .join(' '),
                    ].join(', '),
                  ),
                  child: PlayCells(
                    rows: 4,
                    columns: 4,
                    most: 104,
                    autofocus: true,
                    solved: run.correct,
                    onKey: (key) {
                      final action = keys[key];
                      if (action == null || run.reviewing) return false;
                      send(action);
                      return true;
                    },
                    label: (_) => '',
                    onTap: null,
                    cell: (i) {
                      final value = run.board[i];
                      if (value == 0) return const PlayCell.bare();
                      return PlayCell(
                        face: _face(value),
                        // Pops in when it is new and when two became one.
                        value: '$value-${i == run.lastSpawn}',
                        content: (ink) => Padding(
                          padding: const EdgeInsets.symmetric(horizontal: 5),
                          child: CellText('$value', ink, size: .5),
                        ),
                      );
                    },
                  ),
                ),
              ),
            ),
            const SizedBox(height: 14),
            SizedBox(
              height: 60,
              child: PlayPad(
                most: 380,
                face: PlayTone.plain,
                rows: [
                  [
                    for (final (action, icon, label) in [
                      ('l', Icons.arrow_back_rounded, copy.tileMergeLeft),
                      ('u', Icons.arrow_upward_rounded, copy.tileMergeUp),
                      ('d', Icons.arrow_downward_rounded, copy.tileMergeDown),
                      ('r', Icons.arrow_forward_rounded, copy.tileMergeRight),
                    ])
                      PadKey(
                        icon: icon,
                        label: label,
                        onTap: !run.reviewing && run.canApply(action)
                            ? () => send(action)
                            : null,
                      ),
                  ],
                ],
              ),
            ),
          ],
        );
      },
    ),
  );
}
