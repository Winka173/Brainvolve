import 'package:cognivia/games/framework/game_definition.dart';
import 'package:cognivia/games/logic/grid_puzzle.dart';
import 'package:cognivia/games/logic/star_battle_rules.dart';
import 'package:cognivia/games/logic/star_battle_screen.dart';
import 'package:cognivia/games/logic/star_battle_session.dart';
import 'package:flutter_test/flutter_test.dart';

import 'support/grid_game_checks.dart';

/// Independent oracle: every column permutation, filtered by the rules.
int _solutions(StarBattlePuzzle p) {
  final n = p.size;
  List<List<int>> perms(List<int> items) => items.length <= 1
      ? [items]
      : [
          for (final x in items)
            for (final rest in perms([...items]..remove(x))) [x, ...rest],
        ];
  var count = 0;
  for (final cols in perms(List.generate(n, (i) => i))) {
    var ok = true;
    for (var r = 1; r < n && ok; r++) {
      ok = (cols[r] - cols[r - 1]).abs() > 1;
    }
    if (!ok) continue;
    final regions = {for (var r = 0; r < n; r++) p.region[r * n + cols[r]]};
    if (regions.length == n) count++;
  }
  return count;
}

void main() {
  test('regions are connected and allow exactly one star layout', () {
    for (final tier in StarBattleTier.values) {
      final seeds = tier == StarBattleTier.advanced ? 60 : 300;
      for (var seed = 1; seed <= seeds; seed++) {
        for (final p in StarBattleDeck(seed: seed, tier: tier).puzzles) {
          final n = p.size;
          expect(p.region.toSet(), hasLength(n));
          for (var k = 0; k < n; k++) {
            final cells = [
              for (var i = 0; i < n * n; i++)
                if (p.region[i] == k) i,
            ];
            final seen = {cells.first};
            final queue = [cells.first];
            while (queue.isNotEmpty) {
              final c = queue.removeLast();
              for (final x in [
                c - n,
                c + n,
                if (c % n > 0) c - 1,
                if (c % n < n - 1) c + 1,
              ]) {
                if (x >= 0 && x < n * n && p.region[x] == k && seen.add(x)) {
                  queue.add(x);
                }
              }
            }
            expect(seen, hasLength(cells.length));
          }
          expect(_solutions(p), 1, reason: '$tier $seed');
        }
      }
    }
  });

  test('snapshots restore and history scores', () async {
    await checkGridStorage<StarBattleSession>((
      start: (s) => s.startStarBattle(seed: 33, tier: StarBattleTier.starter),
      save: (s, session, a, ms) => s.saveStarBattle(session, a, activeMs: ms),
      active: (s) => s.activeStarBattle(),
      replay: (session) => session.replay(),
      row: (session) => session.toRow(),
      completed: (session) => session.completedMs,
    ), GameDefinition.starBattle);
  });

  testWidgets('Vietnamese practice at 200% and 320 px places the stars', (
    tester,
  ) async {
    final practice = GridPuzzleRun(StarBattleDeck.practice().puzzles);
    final p = practice.puzzle;
    await checkGridPractice(
      tester,
      StarBattleScreen(initialSeed: 61, store: memoryStore()),
      practice,
      (copy, cell, value) => starBattleLook.cellLabel(copy, p, cell, value),
    );
  });
}
