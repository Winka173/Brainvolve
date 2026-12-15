import 'package:flutter/material.dart';

import '../../l10n/generated/app_localizations.dart';
import '../framework/choice_training_screen.dart';
import 'grid_puzzle.dart';
import 'grid_puzzle_board.dart';
import 'takuzu_rules.dart';
import 'takuzu_session.dart';

class TakuzuScreen extends StatelessWidget {
  const TakuzuScreen({
    super.key,
    required this.initialSeed,
    required this.store,
  });

  final int initialSeed;
  final TakuzuStore store;

  @override
  Widget build(BuildContext context) {
    final copy = AppLocalizations.of(context);
    return ChoiceTrainingScreen<TakuzuRun, TakuzuSession, TakuzuConflict>(
      initialSeed: initialSeed,
      title: copy.takuzuTitle,
      introduction: copy.takuzuIntro,
      resultTitle: copy.takuzuResult,
      resultSummary: (copy, run) =>
          copy.gridSolvedCount(run.solvedCount, run.roundCount),
      tierDescription: (index) {
        final tier = TakuzuTier.values[index];
        return copy.gridScope(tier.rounds, tier.size, tier.size);
      },
      practice: () => GridPuzzleRun(TakuzuDeck.practice().puzzles),
      buildBoard: (context, run, act) =>
          gridPuzzleBoard(context, run, act, _look, prompt: copy.takuzuPrompt),
      actions: (
        active: store.activeTakuzu,
        latest: store.latestTakuzu,
        start: (seed, tier) =>
            store.startTakuzu(seed: seed, tier: TakuzuTier.values[tier]),
        save: (session, action, elapsed) =>
            store.saveTakuzu(session, action, activeMs: elapsed),
        saveTime: store.saveTakuzuTime,
        discard: store.discardTakuzu,
      ),
    );
  }
}

final _look = GridLook<TakuzuPuzzle>(
  conflict: (copy, p, cells) {
    final n = p.size;
    for (var line = 0; line < n; line++) {
      for (final row in [true, false]) {
        int at(int i) => row ? cells[line * n + i] : cells[i * n + line];
        var zeros = 0, ones = 0;
        for (var i = 0; i < n; i++) {
          final v = at(i);
          if (v == 1) zeros++;
          if (v == 2) ones++;
          if (i >= 2 && v != 0 && v == at(i - 1) && v == at(i - 2)) {
            return copy.gridConflictThree;
          }
        }
        if (zeros > n ~/ 2 || ones > n ~/ 2) return copy.gridConflictBalance;
      }
    }
    return null;
  },
  cell: (context, p, cell, value) => value == 0
      ? const SizedBox.shrink()
      : Center(
          child: Container(
            width: 26,
            height: 26,
            decoration: BoxDecoration(
              color: value == 1
                  ? const Color(0xfffacc15)
                  : const Color(0xff6366f1),
              shape: BoxShape.circle,
            ),
            alignment: Alignment.center,
            child: Text(
              value == 1 ? '0' : '1',
              style: TextStyle(
                fontWeight: FontWeight.w900,
                color: value == 1 ? const Color(0xff1f2937) : Colors.white,
              ),
            ),
          ),
        ),
  cellLabel: (copy, p, cell, value) {
    final state = value == 0 ? copy.gridEmpty : (value == 1 ? '0' : '1');
    return copy.gridCellLabel(
      cell ~/ p.cols + 1,
      cell % p.cols + 1,
      p.givens[cell] != null ? copy.gridGiven(state) : state,
    );
  },
  maxCell: 50,
);
