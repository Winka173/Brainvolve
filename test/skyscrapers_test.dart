import 'package:cognivia/games/framework/game_definition.dart';
import 'package:cognivia/games/logic/grid_puzzle.dart';
import 'package:cognivia/games/logic/skyscrapers_rules.dart';
import 'package:cognivia/games/logic/skyscrapers_screen.dart';
import 'package:cognivia/games/logic/skyscrapers_session.dart';
import 'package:flutter_test/flutter_test.dart';

import 'support/grid_game_checks.dart';

int _seen(List<int> line) {
  var top = 0, n = 0;
  for (final h in line) {
    if (h > top) {
      top = h;
      n++;
    }
  }
  return n;
}

/// Independent oracle: enumerate row permutations, keep Latin squares that
/// match the givens and every edge clue.
int _solutions(SkyscrapersPuzzle p) {
  final n = p.size;
  List<List<int>> perms(List<int> items) => items.length <= 1
      ? [items]
      : [
          for (final x in items)
            for (final rest in perms([...items]..remove(x))) [x, ...rest],
        ];
  final all = perms(List.generate(n, (i) => i + 1));
  final rows = [
    for (var r = 0; r < n; r++)
      [
        for (final perm in all)
          if ((p.clues.left[r] == 0 || _seen(perm) == p.clues.left[r]) &&
              (p.clues.right[r] == 0 ||
                  _seen(perm.reversed.toList()) == p.clues.right[r]) &&
              [
                for (var c = 0; c < n; c++)
                  p.givens[r * n + c] == null || p.givens[r * n + c] == perm[c],
              ].every((x) => x))
            perm,
      ],
  ];
  var count = 0;
  final chosen = <List<int>>[];
  void go(int r) {
    if (count > 1) return;
    if (r == n) {
      for (var c = 0; c < n; c++) {
        final col = [for (final row in chosen) row[c]];
        if (p.clues.top[c] != 0 && _seen(col) != p.clues.top[c]) return;
        if (p.clues.bottom[c] != 0 &&
            _seen(col.reversed.toList()) != p.clues.bottom[c]) {
          return;
        }
      }
      count++;
      return;
    }
    for (final row in rows[r]) {
      var ok = true;
      for (var c = 0; c < n && ok; c++) {
        ok = chosen.every((x) => x[c] != row[c]);
      }
      if (!ok) continue;
      chosen.add(row);
      go(r + 1);
      chosen.removeLast();
    }
  }

  go(0);
  return count;
}

void main() {
  test('edge clues match the solution and allow exactly one answer', () {
    for (final tier in SkyscrapersTier.values) {
      for (var seed = 1; seed <= 100; seed++) {
        for (final p in SkyscrapersDeck(seed: seed, tier: tier).puzzles) {
          final n = p.size;
          List<int> row(int r) => p.solution.sublist(r * n, r * n + n);
          List<int> col(int c) => [
            for (var r = 0; r < n; r++) p.solution[r * n + c],
          ];
          for (var i = 0; i < n; i++) {
            for (final (clue, line) in [
              (p.clues.left[i], row(i)),
              (p.clues.right[i], row(i).reversed.toList()),
              (p.clues.top[i], col(i)),
              (p.clues.bottom[i], col(i).reversed.toList()),
            ]) {
              expect(clue == 0 || clue == _seen(line), isTrue);
            }
          }
          expect(_solutions(p), 1, reason: '$tier $seed');
        }
      }
    }
  });

  test('snapshots restore and history scores', () async {
    await checkGridStorage<SkyscrapersSession>((
      start: (s) => s.startSkyscrapers(seed: 33, tier: SkyscrapersTier.starter),
      save: (s, session, a, ms) => s.saveSkyscrapers(session, a, activeMs: ms),
      active: (s) => s.activeSkyscrapers(),
      replay: (session) => session.replay(),
      row: (session) => session.toRow(),
      completed: (session) => session.completedMs,
    ), GameDefinition.skyscrapers);
  });

  testWidgets('Vietnamese practice at 200% and 320 px solves with the keys', (
    tester,
  ) async {
    final practice = GridPuzzleRun(
      SkyscrapersDeck.practice().puzzles,
      input: GridInput.pad,
    );
    final p = practice.puzzle;
    await checkGridPractice(
      tester,
      SkyscrapersScreen(initialSeed: 61, store: memoryStore()),
      practice,
      (copy, cell, value) => skyscrapersLook.cellLabel(copy, p, cell, value),
      valueKey: (v) => '$v',
    );
  });
}
