import 'package:flutter/material.dart';

import '../../l10n/generated/app_localizations.dart';
import '../framework/choice_training_screen.dart';
import '../framework/play/play.dart';
import '../framework/puzzle_levels.dart';
import 'grid_puzzle.dart';
import 'grid_puzzle_board.dart';
import 'star_battle_rules.dart';
import 'star_battle_session.dart';

class StarBattleScreen extends StatelessWidget {
  const StarBattleScreen({
    super.key,
    required this.initialSeed,
    required this.store,
    this.levelStore,
  });

  final int initialSeed;
  final StarBattleStore store;
  final PuzzleLevelStore? levelStore;

  @override
  Widget build(BuildContext context) {
    final copy = AppLocalizations.of(context);
    return ChoiceTrainingScreen<
      StarBattleRun,
      StarBattleSession,
      StarBattleConflict
    >(
      initialSeed: initialSeed,
      levelStore: levelStore,
      levelGameId: StarBattleDeck.gameId,
      ruleLine: (copy) => copy.ruleStarBattle,
      title: copy.starBattleTitle,
      introduction: copy.starBattleIntro,
      resultTitle: copy.starBattleResult,
      resultSummary: (copy, run) =>
          copy.gridSolvedCount(run.solvedCount, run.roundCount),
      tierDescription: (index) {
        final tier = StarBattleTier.values[index];
        return copy.gridScope(tier.rounds, tier.size, tier.size);
      },
      practice: () => GridPuzzleRun(StarBattleDeck.practice().puzzles),
      playRound: (context, run, act) => gridPuzzleRound(
        context,
        run,
        act,
        starBattleLook,
        prompt: copy.starBattlePrompt,
      ),
      actions: (
        active: store.activeStarBattle,
        latest: store.latestStarBattle,
        start: (seed, tier) => store.startStarBattle(
          seed: seed,
          tier: StarBattleTier.values[tier],
        ),
        save: (session, action, elapsed) =>
            store.saveStarBattle(session, action, activeMs: elapsed),
        saveTime: store.saveStarBattleTime,
        discard: store.discardStarBattle,
      ),
    );
  }
}

/// One face per region. The borders say the same without colour.
const _regionFaces = [
  Color(0xffffc9b8),
  Color(0xffffe08a),
  Color(0xffbfe8b4),
  Color(0xffa9e0ff),
  Color(0xffd9c2ff),
  Color(0xfffbf6ea),
  Color(0xffa5ece6),
];

final starBattleLook = GridLook<StarBattlePuzzle>(
  cell: (tone, p, cell, value) => PlayCell(
    face: _regionFaces[p.region[cell] % _regionFaces.length],
    value: value,
    content: switch (value) {
      StarBattlePuzzle.star => (ink) => CellIcon(
        Icons.star_rounded,
        ink,
        size: .86,
      ),
      StarBattlePuzzle.dot => (ink) => CellIcon(Icons.circle, ink, size: .24),
      _ => null,
    },
  ),
  cellLabel: (copy, p, cell, value) => copy.gridCellLabel(
    cell ~/ p.cols + 1,
    cell % p.cols + 1,
    '${copy.starBattleRegion(p.region[cell] + 1)}, ${switch (value) {
      StarBattlePuzzle.star => copy.starBattleStar,
      StarBattlePuzzle.dot => copy.starBattleDot,
      _ => copy.gridEmpty,
    }}',
  ),
  overlay: (tone, p, pitch) =>
      CellBorders.on(tone, group: p.region, columns: p.size, pitch: pitch),
);
