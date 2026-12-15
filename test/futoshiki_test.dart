import 'package:cognivia/games/framework/game_definition.dart';
import 'package:cognivia/games/logic/futoshiki_rules.dart';
import 'package:cognivia/games/logic/futoshiki_screen.dart';
import 'package:cognivia/games/logic/futoshiki_session.dart';
import 'package:cognivia/games/logic/grid_puzzle.dart';
import 'package:flutter_test/flutter_test.dart';

import 'support/grid_game_checks.dart';

/// Independent oracle: plain row-major search with every rule checked on
/// the cells filled so far.
int _solutions(FutoshikiPuzzle p) {
  final n = p.size;
  final g = [for (final v in p.givens) v ?? 0];
  var count = 0;
  bool ok() {
    for (var r = 0; r < n; r++) {
      for (var a = 0; a < n; a++) {
        for (var b = a + 1; b < n; b++) {
          final x = g[r * n + a], y = g[r * n + b];
          if (x != 0 && x == y) return false;
          final u = g[a * n + r], v = g[b * n + r];
          if (u != 0 && u == v) return false;
        }
      }
    }
    for (final s in p.signs) {
      if (g[s.small] != 0 && g[s.big] != 0 && g[s.small] >= g[s.big]) {
        return false;
      }
    }
    return true;
  }

  void go(int i) {
    if (count > 1) return;
    if (i == g.length) {
      count++;
      return;
    }
    if (p.givens[i] != null) {
      go(i + 1);
      return;
    }
    for (var v = 1; v <= n; v++) {
      g[i] = v;
      if (ok()) go(i + 1);
    }
    g[i] = 0;
  }

  if (ok()) go(0);
  return count;
}

void main() {
  test('puzzles are Latin squares whose clues allow one solution', () {
    for (final tier in FutoshikiTier.values) {
      final seeds = tier == FutoshikiTier.advanced ? 8 : 150;
      for (var seed = 1; seed <= seeds; seed++) {
        for (final p in FutoshikiDeck(seed: seed, tier: tier).puzzles) {
          final n = p.size;
          for (var i = 0; i < n; i++) {
            expect(p.solution.sublist(i * n, i * n + n).toSet(), hasLength(n));
            expect({
              for (var r = 0; r < n; r++) p.solution[r * n + i],
            }, hasLength(n));
          }
          for (final s in p.signs) {
            expect(p.solution[s.small], lessThan(p.solution[s.big]));
            final d = (s.small - s.big).abs();
            expect(d == 1 || d == n, isTrue);
          }
          expect(_solutions(p), 1, reason: '$tier $seed');
        }
      }
    }
  });

  test('snapshots restore and history scores', () async {
    await checkGridStorage<FutoshikiSession>((
      start: (s) => s.startFutoshiki(seed: 33, tier: FutoshikiTier.starter),
      save: (s, session, a, ms) => s.saveFutoshiki(session, a, activeMs: ms),
      active: (s) => s.activeFutoshiki(),
      replay: (session) => session.replay(),
      row: (session) => session.toRow(),
      completed: (session) => session.completedMs,
    ), GameDefinition.futoshiki);
  });

  testWidgets('Vietnamese practice at 200% and 320 px solves with the keys', (
    tester,
  ) async {
    final practice = GridPuzzleRun(
      FutoshikiDeck.practice().puzzles,
      input: GridInput.pad,
    );
    final p = practice.puzzle;
    await checkGridPractice(
      tester,
      FutoshikiScreen(initialSeed: 61, store: memoryStore()),
      practice,
      (copy, cell, value) => futoshikiLook.cellLabel(copy, p, cell, value),
      valueKey: (v) => '$v',
    );
  });
}
