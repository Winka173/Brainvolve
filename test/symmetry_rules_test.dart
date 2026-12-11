import 'package:cognivia/games/patterns/symmetry_rules.dart';
import 'package:flutter_test/flutter_test.dart';

/// Reflects with explicit formulas and checks the whole grid is symmetric.
bool symmetric(Set<Cell> cells, MirrorAxis axis, int n) => cells.every(
  (c) => cells.contains(switch (axis) {
    MirrorAxis.vertical => (c.$1, n - 1 - c.$2),
    MirrorAxis.horizontal => (n - 1 - c.$1, c.$2),
    MirrorAxis.diagonal => (c.$2, c.$1),
  }),
);

void main() {
  test(
    '3,000 seeded decks have exactly one option that completes the mirror',
    () {
      for (final tier in SymmetryTier.values) {
        final axes = <MirrorAxis>{};
        for (var seed = 1; seed <= 1000; seed++) {
          final deck = SymmetryDeck(seed: seed * 317, tier: tier);
          final repeat = SymmetryDeck(seed: seed * 317, tier: tier);
          expect(deck.puzzles, hasLength(tier.rounds));
          for (final (index, puzzle) in deck.puzzles.indexed) {
            expect(puzzle.shown, repeat.puzzles[index].shown);
            axes.add(puzzle.axis);
            expect(puzzle.choices, hasLength(tier.choices));
            expect(puzzle.shown, isNotEmpty);
            for (final cell in puzzle.shown) {
              expect(given(puzzle.axis, cell, tier.size), isTrue);
            }
            final completing = [
              for (final (i, choice) in puzzle.choices.indexed)
                if (choice.every((c) => !given(puzzle.axis, c, tier.size)) &&
                    symmetric(
                      {...puzzle.shown, ...choice},
                      puzzle.axis,
                      tier.size,
                    ))
                  i,
            ];
            expect(completing, [puzzle.answerIndex]);
            final keys = puzzle.choices
                .map((c) => (c.map((x) => '$x').toList()..sort()).join())
                .toSet();
            expect(keys, hasLength(tier.choices));
          }
        }
        expect(axes, tier.axes.toSet());
      }
    },
  );

  test('the practice figure mirrors across the vertical line', () {
    final run = SymmetryRun(SymmetryDeck.practice());
    final puzzle = run.puzzle;
    expect(
      symmetric(
        {...puzzle.shown, ...puzzle.choices[0]},
        MirrorAxis.vertical,
        4,
      ),
      isTrue,
    );
    expect(
      symmetric(
        {...puzzle.shown, ...puzzle.choices[1]},
        MirrorAxis.vertical,
        4,
      ),
      isFalse,
    );
    expect(run.apply(SymmetryRun.answerAction(0)), isTrue);
    expect(run.correct, isTrue);
  });
}
