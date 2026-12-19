import 'package:flutter/material.dart';

import '../../l10n/generated/app_localizations.dart';
import '../framework/choice_training_screen.dart';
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
      buildBoard: (context, run, act) => gridPuzzleBoard(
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

const _regionColours = [
  Color(0x55fca5a5),
  Color(0x55fcd34d),
  Color(0x5586efac),
  Color(0x5593c5fd),
  Color(0x55c4b5fd),
  Color(0x55f9a8d4),
  Color(0x555eead4),
];

final starBattleLook = GridLook<StarBattlePuzzle>(
  cell: (context, p, cell, value) => Container(
    color: _regionColours[p.region[cell] % _regionColours.length],
    alignment: Alignment.center,
    child: switch (value) {
      StarBattlePuzzle.star => const Icon(
        Icons.star_rounded,
        color: Color(0xffd97706),
      ),
      StarBattlePuzzle.dot => Icon(
        Icons.circle,
        size: 7,
        color: Theme.of(context).colorScheme.outline,
      ),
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
  overlay: (p, cell) => _RegionPainter(p, cell),
  maxCell: 50,
);

class _RegionPainter extends CustomPainter {
  _RegionPainter(this.puzzle, this.cell);

  final StarBattlePuzzle puzzle;
  final double cell;

  @override
  void paint(Canvas canvas, Size size) {
    final n = puzzle.size;
    final paint = Paint()
      ..color = const Color(0xff374151)
      ..strokeWidth = 3
      ..strokeCap = StrokeCap.round;
    canvas.drawRect(
      Offset.zero & size,
      Paint()
        ..color = paint.color
        ..style = PaintingStyle.stroke
        ..strokeWidth = 3,
    );
    for (var i = 0; i < n * n; i++) {
      final r = i ~/ n, c = i % n;
      if (c < n - 1 && puzzle.region[i] != puzzle.region[i + 1]) {
        canvas.drawLine(
          Offset((c + 1) * cell, r * cell),
          Offset((c + 1) * cell, (r + 1) * cell),
          paint,
        );
      }
      if (r < n - 1 && puzzle.region[i] != puzzle.region[i + n]) {
        canvas.drawLine(
          Offset(c * cell, (r + 1) * cell),
          Offset((c + 1) * cell, (r + 1) * cell),
          paint,
        );
      }
    }
  }

  @override
  bool shouldRepaint(_RegionPainter old) =>
      old.puzzle != puzzle || old.cell != cell;
}
