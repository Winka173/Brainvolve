import 'package:cognivia/games/framework/game_definition.dart';
import 'package:cognivia/games/logic/grid_puzzle.dart';
import 'package:cognivia/games/logic/takuzu_rules.dart';
import 'package:cognivia/games/logic/takuzu_screen.dart';
import 'package:cognivia/games/logic/takuzu_session.dart';
import 'package:flutter_test/flutter_test.dart';

import 'support/grid_game_checks.dart';

bool _lineOk(List<int> line) {
  final n = line.length;
  if (line.where((v) => v == 1).length != n ~/ 2) return false;
  for (var i = 2; i < n; i++) {
    if (line[i] == line[i - 1] && line[i] == line[i - 2]) return false;
  }
  return true;
}

/// Independent oracle: choose whole rows from the list of valid rows, keep
/// those matching the givens and distinct, then test the columns.
int _solutions(List<int?> givens, int n) {
  final rows = <List<int>>[];
  for (var m = 0; m < 1 << n; m++) {
    final line = [for (var i = 0; i < n; i++) ((m >> i) & 1) + 1];
    if (_lineOk(line)) rows.add(line);
  }
  var count = 0;
  final chosen = <List<int>>[];
  void go(int r) {
    if (count > 1) return;
    if (r == n) {
      final cols = [
        for (var c = 0; c < n; c++) [for (final row in chosen) row[c]],
      ];
      if (cols.every(_lineOk) &&
          cols.map((c) => c.join()).toSet().length == n) {
        count++;
      }
      return;
    }
    for (final row in rows) {
      if (chosen.any((c) => c.join() == row.join())) continue;
      var ok = true;
      for (var c = 0; c < n && ok; c++) {
        final g = givens[r * n + c];
        ok = g == null || g == row[c];
      }
      if (ok) {
        chosen.add(row);
        // Prune: partial columns may not exceed half of either digit or
        // hold three equal digits in a row.
        var fine = true;
        for (var c = 0; c < n && fine; c++) {
          final col = [for (final x in chosen) x[c]];
          fine =
              col.where((v) => v == 1).length <= n ~/ 2 &&
              col.where((v) => v == 2).length <= n ~/ 2;
          for (var i = 2; i < col.length && fine; i++) {
            fine = !(col[i] == col[i - 1] && col[i] == col[i - 2]);
          }
        }
        if (fine) go(r + 1);
        chosen.removeLast();
      }
    }
  }

  go(0);
  return count;
}

void main() {
  test('solutions follow the rules and are unique (independent search)', () {
    for (final tier in TakuzuTier.values) {
      final seeds = switch (tier) {
        TakuzuTier.starter => 300,
        TakuzuTier.standard => 60,
        TakuzuTier.advanced => 6,
      };
      for (var seed = 1; seed <= seeds; seed++) {
        for (final p in TakuzuDeck(seed: seed, tier: tier).puzzles) {
          final n = p.size;
          for (var i = 0; i < n; i++) {
            expect(_lineOk(p.solution.sublist(i * n, i * n + n)), isTrue);
            expect(
              _lineOk([for (var r = 0; r < n; r++) p.solution[r * n + i]]),
              isTrue,
            );
          }
          for (var i = 0; i < n * n; i++) {
            final g = p.givens[i];
            expect(g == null || g == p.solution[i], isTrue);
          }
          expect(_solutions(p.givens, n), 1, reason: '$tier $seed');
        }
      }
    }
  });

  test('snapshots restore and history scores', () async {
    await checkGridStorage<TakuzuSession>((
      start: (s) => s.startTakuzu(seed: 33, tier: TakuzuTier.starter),
      save: (s, session, a, ms) => s.saveTakuzu(session, a, activeMs: ms),
      active: (s) => s.activeTakuzu(),
      replay: (session) => session.replay(),
      row: (session) => session.toRow(),
      completed: (session) => session.completedMs,
    ), GameDefinition.takuzu);
  });

  testWidgets('Vietnamese practice at 200% and 320 px solves the grid', (
    tester,
  ) async {
    final practice = GridPuzzleRun(TakuzuDeck.practice().puzzles);
    final p = practice.puzzle;
    await checkGridPractice(
      tester,
      TakuzuScreen(initialSeed: 61, store: memoryStore()),
      practice,
      (copy, cell, value) => copy.gridCellLabel(
        cell ~/ p.cols + 1,
        cell % p.cols + 1,
        value == 0 ? copy.gridEmpty : (value == 1 ? '0' : '1'),
      ),
    );
  });
}
