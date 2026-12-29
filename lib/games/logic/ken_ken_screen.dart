import 'package:flutter/material.dart';

import '../../l10n/generated/app_localizations.dart';
import '../framework/choice_training_screen.dart';
import '../framework/play/play.dart';
import '../framework/puzzle_levels.dart';
import 'futoshiki_screen.dart' show latinConflict, latinLabel;
import 'grid_puzzle.dart';
import 'grid_puzzle_board.dart';
import 'ken_ken_rules.dart';
import 'ken_ken_session.dart';

class KenKenScreen extends StatelessWidget {
  const KenKenScreen({
    super.key,
    required this.initialSeed,
    required this.store,
    this.levelStore,
  });

  final int initialSeed;
  final KenKenStore store;
  final PuzzleLevelStore? levelStore;

  @override
  Widget build(BuildContext context) {
    final copy = AppLocalizations.of(context);
    return ChoiceTrainingScreen<KenKenRun, KenKenSession, KenKenConflict>(
      initialSeed: initialSeed,
      levelStore: levelStore,
      levelGameId: KenKenDeck.gameId,
      levelDifficulty: (seed, tier) =>
          KenKenDeck(
            seed: seed,
            tier: KenKenTier.values[tier],
          ).puzzles.fold<double>(
            0,
            (sum, p) => sum + p.size * p.size / p.cages.length,
          ),
      ruleLine: (copy) => copy.ruleKenKen,
      title: copy.kenKenTitle,
      introduction: copy.kenKenIntro,
      resultTitle: copy.kenKenResult,
      resultSummary: (copy, run) =>
          copy.gridSolvedCount(run.solvedCount, run.roundCount),
      tierDescription: (index) {
        final tier = KenKenTier.values[index];
        return copy.gridScope(tier.rounds, tier.size, tier.size);
      },
      practice: () =>
          GridPuzzleRun(KenKenDeck.practice().puzzles, input: GridInput.pad),
      playRound: (context, run, act) => gridPuzzleRound(
        context,
        run,
        act,
        kenKenLook,
        prompt: copy.latinPrompt(run.puzzle.size),
      ),
      actions: (
        active: store.activeKenKen,
        latest: store.latestKenKen,
        start: (seed, tier) =>
            store.startKenKen(seed: seed, tier: KenKenTier.values[tier]),
        save: (session, action, elapsed) =>
            store.saveKenKen(session, action, activeMs: elapsed),
        saveTime: store.saveKenKenTime,
        discard: store.discardKenKen,
      ),
    );
  }
}

String cageText(KenKenCage cage) => switch (cage.op) {
  CageOp.equals => '${cage.target}',
  CageOp.add => '${cage.target}+',
  CageOp.subtract => '${cage.target}\u2212',
  CageOp.multiply => '${cage.target}\u00d7',
  CageOp.divide => '${cage.target}\u00f7',
};

String _cageWords(AppLocalizations copy, KenKenCage cage) => switch (cage.op) {
  CageOp.equals => copy.kenKenEquals(cage.target),
  CageOp.add => copy.kenKenAdd(cage.target, cage.cells.length),
  CageOp.subtract => copy.kenKenSubtract(cage.target),
  CageOp.multiply => copy.kenKenMultiply(cage.target, cage.cells.length),
  CageOp.divide => copy.kenKenDivide(cage.target),
};

final kenKenLook = GridLook<KenKenPuzzle>(
  conflict: (copy, p, cells) => latinConflict(copy, p.size, cells),
  cell: (tone, p, cell, value) {
    final cage = p.cages[p.cageOf[cell]];
    final first = cage.cells.first == cell;
    return PlayCell(
      value: value,
      content: (ink) => LayoutBuilder(
        builder: (context, box) => Stack(
          children: [
            if (first)
              Positioned(
                left: box.maxWidth * .08,
                top: 0,
                width: box.maxWidth * .8,
                height: box.maxHeight * .36,
                child: Align(
                  alignment: Alignment.centerLeft,
                  child: FittedBox(
                    child: Text(
                      cageText(cage),
                      textScaler: TextScaler.noScaling,
                      style: playText(context, 15, color: ink, height: 1),
                    ),
                  ),
                ),
              ),
            if (value != 0)
              Positioned.fill(
                top: box.maxHeight * .24,
                child: CellText('$value', ink, size: .78),
              ),
          ],
        ),
      ),
    );
  },
  cellLabel: (copy, p, cell, value) {
    final cage = p.cages[p.cageOf[cell]];
    return '${latinLabel(copy, p.cols, cell, value, false)}. ${_cageWords(copy, cage)}';
  },
  overlay: (tone, p, pitch) =>
      CellBorders.on(tone, group: p.cageOf, columns: p.size, pitch: pitch),
);
