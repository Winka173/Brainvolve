import 'package:flutter/material.dart';

import '../../l10n/generated/app_localizations.dart';
import '../framework/choice_training_screen.dart';
import '../framework/puzzle_levels.dart';
import 'futoshiki_screen.dart' show latinConflict, latinDigit, latinLabel;
import 'grid_puzzle.dart';
import 'grid_puzzle_board.dart';
import 'skyscrapers_rules.dart';
import 'skyscrapers_session.dart';

class SkyscrapersScreen extends StatelessWidget {
  const SkyscrapersScreen({
    super.key,
    required this.initialSeed,
    required this.store,
    this.levelStore,
  });

  final int initialSeed;
  final SkyscrapersStore store;
  final PuzzleLevelStore? levelStore;

  @override
  Widget build(BuildContext context) {
    final copy = AppLocalizations.of(context);
    return ChoiceTrainingScreen<
      SkyscrapersRun,
      SkyscrapersSession,
      SkyscrapersConflict
    >(
      initialSeed: initialSeed,
      levelStore: levelStore,
      levelGameId: SkyscrapersDeck.gameId,
      levelDifficulty: (seed, tier) =>
          -SkyscrapersDeck(seed: seed, tier: SkyscrapersTier.values[tier])
              .puzzles
              .fold<int>(0, (sum, p) => sum + p.givens.whereType<int>().length)
              .toDouble(),
      ruleLine: (copy) => copy.ruleSkyscrapers,
      title: copy.skyscrapersTitle,
      introduction: copy.skyscrapersIntro,
      resultTitle: copy.skyscrapersResult,
      resultSummary: (copy, run) =>
          copy.gridSolvedCount(run.solvedCount, run.roundCount),
      tierDescription: (index) {
        final tier = SkyscrapersTier.values[index];
        return copy.gridScope(tier.rounds, tier.size, tier.size);
      },
      practice: () => GridPuzzleRun(
        SkyscrapersDeck.practice().puzzles,
        input: GridInput.pad,
      ),
      buildBoard: (context, run, act) => gridPuzzleBoard(
        context,
        run,
        act,
        skyscrapersLook,
        prompt: copy.skyscrapersPrompt(run.puzzle.size),
      ),
      actions: (
        active: store.activeSkyscrapers,
        latest: store.latestSkyscrapers,
        start: (seed, tier) => store.startSkyscrapers(
          seed: seed,
          tier: SkyscrapersTier.values[tier],
        ),
        save: (session, action, elapsed) =>
            store.saveSkyscrapers(session, action, activeMs: elapsed),
        saveTime: store.saveSkyscrapersTime,
        discard: store.discardSkyscrapers,
      ),
    );
  }
}

String _clue(int v) => v == 0 ? '' : '$v';

final skyscrapersLook = GridLook<SkyscrapersPuzzle>(
  conflict: (copy, p, cells) => latinConflict(copy, p.size, cells),
  cell: (context, p, cell, value) =>
      latinDigit(context, value, given: p.givens[cell] != null),
  cellLabel: (copy, p, cell, value) =>
      latinLabel(copy, p.cols, cell, value, p.givens[cell] != null),
  top: (p) => p.clues.top.map(_clue).toList(),
  bottom: (p) => p.clues.bottom.map(_clue).toList(),
  left: (p) => p.clues.left.map(_clue).toList(),
  right: (p) => p.clues.right.map(_clue).toList(),
  maxCell: 50,
);
