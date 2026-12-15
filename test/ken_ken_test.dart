import 'package:cognivia/games/framework/game_definition.dart';
import 'package:cognivia/games/logic/grid_puzzle.dart';
import 'package:cognivia/games/logic/ken_ken_rules.dart';
import 'package:cognivia/games/logic/ken_ken_screen.dart';
import 'package:cognivia/games/logic/ken_ken_session.dart';
import 'package:flutter_test/flutter_test.dart';

import 'support/grid_game_checks.dart';

/// Independent oracle: row permutations forming a Latin square, then every
/// cage checked with its arithmetic written out separately.
int _solutions(KenKenPuzzle p) {
  final n = p.size;
  List<List<int>> perms(List<int> items) => items.length <= 1
      ? [items]
      : [
          for (final x in items)
            for (final rest in perms([...items]..remove(x))) [x, ...rest],
        ];
  final all = perms(List.generate(n, (i) => i + 1));
  bool cageOk(KenKenCage cage, List<int> g) {
    final v = [for (final c in cage.cells) g[c]];
    if (v.contains(0)) return true;
    var sum = 0, product = 1;
    for (final x in v) {
      sum += x;
      product *= x;
    }
    return switch (cage.op) {
      CageOp.equals => v[0] == cage.target,
      CageOp.add => sum == cage.target,
      CageOp.multiply => product == cage.target,
      CageOp.subtract => (v[0] - v[1]).abs() == cage.target,
      CageOp.divide => v[0] == v[1] * cage.target || v[1] == v[0] * cage.target,
    };
  }

  final g = List.filled(n * n, 0);
  var count = 0;
  void go(int r) {
    if (count > 1) return;
    if (r == n) {
      count++;
      return;
    }
    for (final row in all) {
      var ok = true;
      for (var c = 0; c < n && ok; c++) {
        for (var k = 0; k < r && ok; k++) {
          ok = g[k * n + c] != row[c];
        }
      }
      if (!ok) continue;
      for (var c = 0; c < n; c++) {
        g[r * n + c] = row[c];
      }
      if (p.cages.every((cage) => cageOk(cage, g))) go(r + 1);
      for (var c = 0; c < n; c++) {
        g[r * n + c] = 0;
      }
    }
  }

  go(0);
  return count;
}

void main() {
  test('cages tile the grid, match the solution and allow one answer', () {
    for (final tier in KenKenTier.values) {
      final seeds = tier == KenKenTier.advanced ? 10 : 150;
      for (var seed = 1; seed <= seeds; seed++) {
        for (final p in KenKenDeck(seed: seed, tier: tier).puzzles) {
          final covered = [for (final c in p.cages) ...c.cells]..sort();
          expect(covered, List.generate(p.size * p.size, (i) => i));
          for (final cage in p.cages) {
            expect(cage.cells.length, lessThanOrEqualTo(tier.maxCage));
            expect(
              cageHolds(cage, [for (final c in cage.cells) p.solution[c]]),
              isTrue,
            );
          }
          expect(_solutions(p), 1, reason: '$tier $seed');
        }
      }
    }
  });

  test('snapshots restore and history scores', () async {
    await checkGridStorage<KenKenSession>((
      start: (s) => s.startKenKen(seed: 33, tier: KenKenTier.starter),
      save: (s, session, a, ms) => s.saveKenKen(session, a, activeMs: ms),
      active: (s) => s.activeKenKen(),
      replay: (session) => session.replay(),
      row: (session) => session.toRow(),
      completed: (session) => session.completedMs,
    ), GameDefinition.kenKen);
  });

  testWidgets('Vietnamese practice at 200% and 320 px solves with the keys', (
    tester,
  ) async {
    final practice = GridPuzzleRun(
      KenKenDeck.practice().puzzles,
      input: GridInput.pad,
    );
    final p = practice.puzzle;
    await checkGridPractice(
      tester,
      KenKenScreen(initialSeed: 61, store: memoryStore()),
      practice,
      (copy, cell, value) => kenKenLook.cellLabel(copy, p, cell, value),
      valueKey: (v) => '$v',
    );
  });
}
