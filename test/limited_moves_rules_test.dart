import 'package:cognivia/games/problem_solving/limited_moves_rules.dart';
import 'package:flutter_test/flutter_test.dart';

/// Lights as a bitmask after pressing [presses] on a dark board, computed
/// with neighbour offsets rather than the rules' helper.
int pressMask(int presses, int n) {
  var lit = 0;
  for (var p = 0; p < n * n; p++) {
    if (presses >> p & 1 == 0) continue;
    final r = p ~/ n, c = p % n;
    for (final (dr, dc) in const [(0, 0), (-1, 0), (1, 0), (0, -1), (0, 1)]) {
      final rr = r + dr, cc = c + dc;
      if (rr >= 0 && cc >= 0 && rr < n && cc < n) lit ^= 1 << (rr * n + cc);
    }
  }
  return lit;
}

int bits(int v) {
  var count = 0;
  for (; v > 0; v >>= 1) {
    count += v & 1;
  }
  return count;
}

/// Brute-force fewest presses, practical up to 4 by 4.
int brute(List<bool> lit, int n) {
  var target = 0;
  for (final (i, on) in lit.indexed) {
    if (on) target |= 1 << i;
  }
  var best = 1 << 30;
  for (var m = 0; m < 1 << (n * n); m++) {
    if (pressMask(m, n) == target && bits(m) < best) best = bits(m);
  }
  return best;
}

void main() {
  test('3,000 seeded decks fit their budgets exactly', () {
    for (final tier in LimitedMovesTier.values) {
      for (var seed = 1; seed <= 1000; seed++) {
        final deck = LimitedMovesDeck(seed: seed * 191, tier: tier);
        final repeat = LimitedMovesDeck(seed: seed * 191, tier: tier);
        expect(deck.boards, hasLength(tier.rounds));
        for (final (index, b) in deck.boards.indexed) {
          expect(b.lit, repeat.boards[index].lit);
          expect(b.lit.contains(true), isTrue);
          final best = fewestPresses(b.lit, b.size)!;
          // Pressing the solver's cells must switch everything off.
          final after = [...b.lit];
          for (final p in best) {
            for (final f in flips(p, b.size)) {
              after[f] = !after[f];
            }
          }
          expect(after.contains(true), isFalse);
          expect(b.budget, best.length + tier.slack);
          if (b.size <= 4 && seed <= 50) {
            expect(brute(b.lit, b.size), best.length);
          }
        }
      }
    }
  });

  test('pressing the fewest cells solves within budget', () {
    final deck = LimitedMovesDeck(seed: 61, tier: LimitedMovesTier.advanced);
    final run = LimitedMovesRun(deck);
    for (var round = 0; round < deck.boards.length; round++) {
      if (round > 0) expect(run.apply(LimitedMovesRun.advanceAction), isTrue);
      if (round == 0) {
        // Spend the whole budget on one cell and run out.
        for (var i = 0; i < run.board.budget; i++) {
          expect(run.apply(LimitedMovesRun.pressAction(0)), isTrue);
        }
        expect(run.canApply(LimitedMovesRun.pressAction(1)), isFalse);
        expect(run.apply(LimitedMovesRun.giveUpAction), isTrue);
        continue;
      }
      final best = fewestPresses(run.lit, run.board.size)!;
      for (final p in best) {
        expect(run.apply(LimitedMovesRun.pressAction(p)), isTrue);
      }
      expect(run.correct, isTrue);
      expect(run.moves, lessThanOrEqualTo(run.board.budget));
    }
    expect(run.points, 75);
  });

  test('the practice cross clears with the centre press', () {
    final run = LimitedMovesRun(LimitedMovesDeck.practice());
    expect(run.apply(LimitedMovesRun.pressAction(4)), isTrue);
    expect(run.correct, isTrue);
  });
}
