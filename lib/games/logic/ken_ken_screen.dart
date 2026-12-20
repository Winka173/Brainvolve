import 'package:flutter/material.dart';

import '../../l10n/generated/app_localizations.dart';
import '../framework/choice_training_screen.dart';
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
      buildBoard: (context, run, act) => gridPuzzleBoard(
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
  cell: (context, p, cell, value) {
    final cage = p.cages[p.cageOf[cell]];
    return Stack(
      children: [
        if (cage.cells.first == cell)
          Positioned(
            left: 3,
            top: 1,
            child: Text(
              cageText(cage),
              style: const TextStyle(fontSize: 10, fontWeight: FontWeight.w800),
            ),
          ),
        Center(
          child: Text(
            value == 0 ? '' : '$value',
            style: TextStyle(
              fontSize: 20,
              fontWeight: FontWeight.w700,
              color: Theme.of(context).colorScheme.primary,
            ),
          ),
        ),
      ],
    );
  },
  cellLabel: (copy, p, cell, value) {
    final cage = p.cages[p.cageOf[cell]];
    return '${latinLabel(copy, p.cols, cell, value, false)}. ${_cageWords(copy, cage)}';
  },
  overlay: (p, cell) => _CagePainter(p, cell),
  maxCell: 54,
);

/// Thick lines where neighbouring cells belong to different cages.
class _CagePainter extends CustomPainter {
  _CagePainter(this.puzzle, this.cell);

  final KenKenPuzzle puzzle;
  final double cell;

  @override
  void paint(Canvas canvas, Size size) {
    final n = puzzle.size;
    final paint = Paint()
      ..color = const Color(0xff4338ca)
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
      if (c < n - 1 && puzzle.cageOf[i] != puzzle.cageOf[i + 1]) {
        canvas.drawLine(
          Offset((c + 1) * cell, r * cell),
          Offset((c + 1) * cell, (r + 1) * cell),
          paint,
        );
      }
      if (r < n - 1 && puzzle.cageOf[i] != puzzle.cageOf[i + n]) {
        canvas.drawLine(
          Offset(c * cell, (r + 1) * cell),
          Offset((c + 1) * cell, (r + 1) * cell),
          paint,
        );
      }
    }
  }

  @override
  bool shouldRepaint(_CagePainter old) =>
      old.puzzle != puzzle || old.cell != cell;
}
