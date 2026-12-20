import 'package:flutter/material.dart';

import '../../l10n/generated/app_localizations.dart';
import '../framework/choice_training_screen.dart';
import '../framework/puzzle_levels.dart';
import 'akari_rules.dart';
import 'akari_session.dart';
import 'grid_puzzle.dart';
import 'grid_puzzle_board.dart';

class AkariScreen extends StatelessWidget {
  const AkariScreen({
    super.key,
    required this.initialSeed,
    required this.store,
    this.levelStore,
  });

  final int initialSeed;
  final AkariStore store;
  final PuzzleLevelStore? levelStore;

  @override
  Widget build(BuildContext context) {
    final copy = AppLocalizations.of(context);
    return ChoiceTrainingScreen<AkariRun, AkariSession, AkariConflict>(
      initialSeed: initialSeed,
      levelStore: levelStore,
      levelGameId: AkariDeck.gameId,
      levelDifficulty: (seed, tier) => AkariDeck(
        seed: seed,
        tier: AkariTier.values[tier],
      ).puzzles.fold<int>(0, (sum, p) => sum + p.solution.length).toDouble(),
      ruleLine: (copy) => copy.ruleAkari,
      title: copy.akariTitle,
      introduction: copy.akariIntro,
      resultTitle: copy.akariResult,
      resultSummary: (copy, run) =>
          copy.gridSolvedCount(run.solvedCount, run.roundCount),
      tierDescription: (index) {
        final tier = AkariTier.values[index];
        return copy.gridScope(tier.rounds, tier.size, tier.size);
      },
      practice: () => GridPuzzleRun(AkariDeck.practice().puzzles),
      buildBoard: (context, run, act) => gridPuzzleBoard(
        context,
        run,
        act,
        _lookFor(run),
        prompt: copy.akariPrompt,
      ),
      actions: (
        active: store.activeAkari,
        latest: store.latestAkari,
        start: (seed, tier) =>
            store.startAkari(seed: seed, tier: AkariTier.values[tier]),
        save: (session, action, elapsed) =>
            store.saveAkari(session, action, activeMs: elapsed),
        saveTime: store.saveAkariTime,
        discard: store.discardAkari,
      ),
    );
  }
}

/// The look depends on the bulbs placed, so lit cells can glow.
GridLook<AkariPuzzle> _lookFor(AkariRun run) => GridLook<AkariPuzzle>(
  cell: (context, p, cell, value) {
    final wall = p.walls[cell];
    if (wall != null) {
      return Container(
        color: const Color(0xff1f2937),
        alignment: Alignment.center,
        child: Text(
          wall < 0 ? '' : '$wall',
          style: const TextStyle(
            color: Colors.white,
            fontWeight: FontWeight.w900,
            fontSize: 18,
          ),
        ),
      );
    }
    final lit = p.lit(run.cells, cell);
    return AnimatedContainer(
      duration: const Duration(milliseconds: 220),
      color: lit ? const Color(0x66fde047) : Colors.transparent,
      alignment: Alignment.center,
      child: switch (value) {
        AkariPuzzle.bulb => const Icon(
          Icons.lightbulb_rounded,
          color: Color(0xffca8a04),
        ),
        AkariPuzzle.dot => Icon(
          Icons.circle,
          size: 7,
          color: Theme.of(context).colorScheme.outline,
        ),
        _ => null,
      },
    );
  },
  cellLabel: akariLabel,
  maxCell: 50,
);

String akariLabel(AppLocalizations copy, AkariPuzzle p, int cell, int value) {
  final wall = p.walls[cell];
  final state = wall != null
      ? (wall < 0 ? copy.akariWall : copy.akariWallNumber(wall))
      : switch (value) {
          AkariPuzzle.bulb => copy.akariBulb,
          AkariPuzzle.dot => copy.akariDot,
          _ => copy.gridEmpty,
        };
  return copy.gridCellLabel(cell ~/ p.cols + 1, cell % p.cols + 1, state);
}
