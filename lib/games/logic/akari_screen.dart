import 'package:flutter/material.dart';

import '../../l10n/generated/app_localizations.dart';
import '../framework/choice_training_screen.dart';
import '../framework/play/play.dart';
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
      playRound: (context, run, act) => gridPuzzleRound(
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
  cell: (tone, p, cell, value) {
    if (p.walls[cell] case final wall?) {
      return PlayCell.given(
        face: const Color(0xff33405c),
        ink: PlayTone.onVerdict,
        content: wall < 0 ? null : (ink) => CellText('$wall', ink),
      );
    }
    return PlayCell(
      face: p.lit(run.cells, cell) ? PlayTone.pop : PlayTone.plain,
      value: value,
      content: switch (value) {
        AkariPuzzle.bulb => (ink) => CellIcon(
          Icons.lightbulb_rounded,
          ink,
          size: .74,
        ),
        AkariPuzzle.dot => (ink) => CellIcon(Icons.circle, ink, size: .24),
        _ => null,
      },
    );
  },
  cellLabel: akariLabel,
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
