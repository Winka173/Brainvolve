import 'package:cognivia/games/patterns/fractal_pattern_rules.dart';
import 'package:flutter_test/flutter_test.dart';

/// Computes step [n] cell by cell from base-k digits of the coordinates.
List<bool> step(FractalGrid filled, FractalGrid empty, int n) {
  final k = filled.size;
  var size = 1;
  for (var i = 0; i < n; i++) {
    size *= k;
  }
  return [
    for (var r = 0; r < size; r++)
      for (var c = 0; c < size; c++)
        () {
          var on = true;
          var scale = size ~/ k;
          var rr = r, cc = c;
          while (scale >= 1) {
            final motif = on ? filled : empty;
            on = motif.cells[(rr ~/ scale) * k + cc ~/ scale];
            rr %= scale;
            cc %= scale;
            scale ~/= k;
          }
          return on;
        }(),
  ];
}

void main() {
  test('3,000 seeded decks have exactly one correct next step', () {
    for (final tier in FractalPatternTier.values) {
      for (var seed = 1; seed <= 1000; seed++) {
        final deck = FractalPatternDeck(seed: seed * 307, tier: tier);
        final repeat = FractalPatternDeck(seed: seed * 307, tier: tier);
        expect(deck.puzzles, hasLength(tier.rounds));
        for (final (index, puzzle) in deck.puzzles.indexed) {
          expect(puzzle.filled.key, repeat.puzzles[index].filled.key);
          expect(puzzle.filled.size, tier.scale);
          final ones = puzzle.filled.cells.where((c) => c).length;
          expect(ones, inInclusiveRange(1, tier.scale * tier.scale - 1));
          if (!tier.emptyRule) {
            expect(puzzle.empty.cells.every((c) => !c), isTrue);
          } else {
            expect(puzzle.empty.key, isNot(puzzle.filled.key));
          }
          for (final (i, grid) in puzzle.shown.indexed) {
            expect(grid.cells, step(puzzle.filled, puzzle.empty, i + 1));
          }
          final expected = step(puzzle.filled, puzzle.empty, tier.ask);
          final matching = [
            for (final (i, choice) in puzzle.choices.indexed)
              if ('${choice.cells}' == '$expected') i,
          ];
          expect(matching, [puzzle.answerIndex]);
          expect(
            puzzle.choices.map((c) => c.key).toSet(),
            hasLength(tier.choices),
          );
        }
      }
    }
  });

  test('the practice answer replaces each filled cell by the motif', () {
    final run = FractalPatternRun(FractalPatternDeck.practice());
    final puzzle = run.puzzle;
    expect(puzzle.choices[0].cells, step(puzzle.filled, puzzle.empty, 2));
    expect(run.apply(FractalPatternRun.answerAction(0)), isTrue);
    expect(run.correct, isTrue);
  });
}
