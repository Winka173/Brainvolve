import 'package:cognivia/games/framework/game_definition.dart';
import 'package:cognivia/games/logic/grid_puzzle.dart';
import 'package:cognivia/games/logic/logic_mines_rules.dart';
import 'package:cognivia/games/logic/logic_mines_screen.dart';
import 'package:cognivia/games/logic/logic_mines_session.dart';
import 'package:flutter_test/flutter_test.dart';

import 'support/grid_game_checks.dart';

/// Independent oracle: brute force over every mine layout of the blank
/// cells with the right count, keeping those that match all numbers.
int _bruteLayouts(LogicMinesPuzzle p) {
  final blank = p.blank.toList();
  var count = 0;
  void go(int i, Set<int> mines) {
    if (count > 1) return;
    if (mines.length > p.mineCells.length) return;
    if (i == blank.length) {
      if (mines.length != p.mineCells.length) return;
      for (var c = 0; c < p.size * p.size; c++) {
        if (p.blank.contains(c)) continue;
        if (p.neighbours(c).where(mines.contains).length != p.number(c)) {
          return;
        }
      }
      count++;
      return;
    }
    go(i + 1, {...mines, blank[i]});
    go(i + 1, mines);
  }

  go(0, {});
  return count;
}

void main() {
  test('every puzzle has exactly one mine layout (brute force)', () {
    for (final tier in LogicMinesTier.values) {
      for (
        var seed = 1;
        seed <= (tier == LogicMinesTier.advanced ? 60 : 200);
        seed++
      ) {
        final deck = LogicMinesDeck(seed: seed, tier: tier);
        expect(deck.puzzles, hasLength(tier.rounds));
        for (final p in deck.puzzles) {
          expect(p.mineCells, hasLength(tier.mines));
          expect(p.blank.length, tier.mines + tier.hiddenSafe);
          expect(p.blank.containsAll(p.mineCells), isTrue);
          expect(_bruteLayouts(p), 1, reason: '$tier $seed');
        }
      }
    }
  });

  test('only flags must match; unmarked and safe count as safe', () {
    final run = GridPuzzleRun(LogicMinesDeck.practice().puzzles);
    for (final a in solveActions(run)) {
      run.apply(a);
    }
    expect(
      run.cells.where((v) => v == LogicMinesPuzzle.flag).length,
      run.puzzle.mineCells.length,
    );
    run.apply(GridPuzzleRun.checkAction);
    expect(run.correct, isTrue);
  });

  test('snapshots restore and history scores', () async {
    await checkGridStorage<LogicMinesSession>((
      start: (s) => s.startLogicMines(seed: 33, tier: LogicMinesTier.starter),
      save: (s, session, a, ms) => s.saveLogicMines(session, a, activeMs: ms),
      active: (s) => s.activeLogicMines(),
      replay: (session) => session.replay(),
      row: (session) => session.toRow(),
      completed: (session) => session.completedMs,
    ), GameDefinition.logicMines);
  });

  testWidgets('Vietnamese practice at 200% and 320 px flags the mines', (
    tester,
  ) async {
    final practice = GridPuzzleRun(LogicMinesDeck.practice().puzzles);
    final p = practice.puzzle;
    await checkGridPractice(
      tester,
      LogicMinesScreen(initialSeed: 61, store: memoryStore()),
      practice,
      (copy, cell, value) => copy.gridCellLabel(
        cell ~/ p.cols + 1,
        cell % p.cols + 1,
        value == LogicMinesPuzzle.flag ? copy.logicMinesFlag : copy.gridEmpty,
      ),
    );
  });
}
