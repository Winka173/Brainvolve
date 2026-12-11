import 'dart:math' as math;

import 'package:cognivia/games/spatial/shadow_match_rules.dart';
import 'package:flutter_test/flutter_test.dart';

Set<ShadowCell> trace(ShadowMatchPuzzle puzzle) {
  final height = puzzle.object.heights;
  final side = puzzle.object.side;
  final frame = puzzle.frame;
  final east = puzzle.light.east / 2;
  final south = puzzle.light.south / 2;
  final shadow = <ShadowCell>{};
  for (var row = frame.minRow - 1; row <= frame.minRow + frame.rows; row++) {
    for (
      var column = frame.minColumn - 1;
      column <= frame.minColumn + frame.columns;
      column++
    ) {
      final y = row / 2 + .25;
      final x = column / 2 + .25;
      for (final (index, h) in height.indexed) {
        if (h == 0) continue;
        final (r, c) = (index ~/ side, index % side);
        final vertical = intercept(y, r, south);
        final horizontal = intercept(x, c, east);
        if (vertical == null || horizontal == null) continue;
        final from = math.max(0, math.max(vertical.$1, horizontal.$1));
        final to = math.min(h, math.min(vertical.$2, horizontal.$2));
        if (from <= to + 1e-10) {
          shadow.add((row, column));
          break;
        }
      }
    }
  }
  return shadow;
}

(double, double)? intercept(double point, int base, double shift) {
  if (shift == 0) {
    return point >= base && point <= base + 1
        ? (double.negativeInfinity, double.infinity)
        : null;
  }
  final one = (point - base) / shift;
  final two = (point - base - 1) / shift;
  return (math.min(one, two), math.max(one, two));
}

void main() {
  test(
    '3,000 seeded decks have unique physical shadows that agree with a ray oracle',
    () {
      for (final tier in ShadowMatchTier.values) {
        final lights = <(int, int)>{};
        for (var seed = 1; seed <= 1000; seed++) {
          final deck = ShadowMatchDeck(seed: seed, tier: tier);
          final repeat = ShadowMatchDeck(seed: seed, tier: tier);
          expect(deck.puzzles, hasLength(tier.rounds));
          for (final (index, puzzle) in deck.puzzles.indexed) {
            final oracle = trace(puzzle);
            final frame = puzzle.frame;
            lights.add((puzzle.light.east, puzzle.light.south));
            expect(puzzle.correct.shade, oracle);
            expect(puzzle.choices, hasLength(tier.choices));
            expect(
              puzzle.choices.map((item) => item.signature).toSet(),
              hasLength(tier.choices),
            );
            expect(
              puzzle.choices.map((item) => item.signature),
              repeat.puzzles[index].choices.map((item) => item.signature),
            );
            expect(puzzle.choices[puzzle.answerIndex].shade, oracle);
            for (final candidate in puzzle.choices) {
              final decoded = {
                for (final (r, start, end) in frame.strips(candidate))
                  for (var c = start; c <= end; c++)
                    (r + frame.minRow - 1, c + frame.minColumn - 1),
              };
              expect(decoded, candidate.shade);
            }
          }
        }
        expect(lights, hasLength(tier.lights));
      }
    },
  );

  test('one stack casts an exact half-tile raster in both signs', () {
    expect(CastShadow.project(1, [1], const ShadowLight(-1, 0)).shade, {
      (0, -1),
      (0, 0),
      (0, 1),
      (1, -1),
      (1, 0),
      (1, 1),
    });
    expect(CastShadow.project(1, [1], const ShadowLight(0, 1)).shade, {
      (0, 0),
      (0, 1),
      (1, 0),
      (1, 1),
      (2, 0),
      (2, 1),
    });
  });
}
