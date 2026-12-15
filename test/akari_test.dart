import 'package:cognivia/games/framework/game_definition.dart';
import 'package:cognivia/games/logic/akari_rules.dart';
import 'package:cognivia/games/logic/akari_screen.dart';
import 'package:cognivia/games/logic/akari_session.dart';
import 'package:cognivia/games/logic/grid_puzzle.dart';
import 'package:flutter_test/flutter_test.dart';

import 'support/grid_game_checks.dart';

/// Independent check that a bulb set obeys every Light Up rule.
bool _valid(AkariPuzzle p, Set<int> bulbs) {
  final n = p.size;
  List<int> rays(int cell) {
    final out = <int>[];
    for (final (dr, dc) in const [(0, 1), (0, -1), (1, 0), (-1, 0)]) {
      var r = cell ~/ n + dr, c = cell % n + dc;
      while (r >= 0 &&
          c >= 0 &&
          r < n &&
          c < n &&
          !p.walls.containsKey(r * n + c)) {
        out.add(r * n + c);
        r += dr;
        c += dc;
      }
    }
    return out;
  }

  for (final b in bulbs) {
    if (rays(b).any(bulbs.contains)) return false;
  }
  for (var i = 0; i < n * n; i++) {
    if (p.walls.containsKey(i)) continue;
    if (!bulbs.contains(i) && !rays(i).any(bulbs.contains)) return false;
  }
  for (final MapEntry(key: w, value: k) in p.walls.entries) {
    if (k < 0) continue;
    final r = w ~/ n, c = w % n;
    final near = [
      if (r > 0) w - n,
      if (r < n - 1) w + n,
      if (c > 0) w - 1,
      if (c < n - 1) w + 1,
    ].where(bulbs.contains).length;
    if (near != k) return false;
  }
  return true;
}

/// Independent oracle: every subset of white cells (small boards only).
int _bruteSolutions(AkariPuzzle p) {
  final white = [
    for (var i = 0; i < p.size * p.size; i++)
      if (!p.walls.containsKey(i)) i,
  ];
  var count = 0;
  void go(int k, Set<int> bulbs) {
    if (count > 1) return;
    if (k == white.length) {
      if (_valid(p, bulbs)) count++;
      return;
    }
    go(k + 1, {...bulbs, white[k]});
    go(k + 1, bulbs);
  }

  go(0, {});
  return count;
}

void main() {
  test('solutions obey the rules; small boards are unique by brute force', () {
    for (final tier in AkariTier.values) {
      for (var seed = 1; seed <= 200; seed++) {
        for (final p in AkariDeck(seed: seed, tier: tier).puzzles) {
          final bulbs = {
            for (var i = 0; i < p.solution.length; i++)
              if (p.solution[i] == AkariPuzzle.bulb) i,
          };
          expect(_valid(p, bulbs), isTrue, reason: '$tier $seed');
          expect(akariSolutions(p.size, p.walls), 1);
        }
      }
    }
    for (var seed = 1; seed <= 15; seed++) {
      for (final p in AkariDeck(seed: seed, tier: AkariTier.starter).puzzles) {
        expect(_bruteSolutions(p), 1, reason: 'brute $seed');
      }
    }
  });

  test('snapshots restore and history scores', () async {
    await checkGridStorage<AkariSession>((
      start: (s) => s.startAkari(seed: 33, tier: AkariTier.starter),
      save: (s, session, a, ms) => s.saveAkari(session, a, activeMs: ms),
      active: (s) => s.activeAkari(),
      replay: (session) => session.replay(),
      row: (session) => session.toRow(),
      completed: (session) => session.completedMs,
    ), GameDefinition.akari);
  });

  testWidgets('Vietnamese practice at 200% and 320 px places the bulbs', (
    tester,
  ) async {
    final practice = GridPuzzleRun(AkariDeck.practice().puzzles);
    final p = practice.puzzle;
    await checkGridPractice(
      tester,
      AkariScreen(initialSeed: 61, store: memoryStore()),
      practice,
      (copy, cell, value) => akariLabel(copy, p, cell, value),
    );
  });
}
