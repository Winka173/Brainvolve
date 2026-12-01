import 'package:cognivia/games/patterns/pattern_matrix_rules.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  bool fits(PatternOperator rule, int first, int second, int third) =>
      switch (rule) {
        PatternOperator.same => first == second && second == third,
        PatternOperator.forward =>
          second == (first + 1) % 3 && third == (second + 1) % 3,
        PatternOperator.backward =>
          second == (first + 2) % 3 && third == (second + 2) % 3,
        PatternOperator.add => third == (first + second) % 3,
        PatternOperator.subtract => third == (first + 3 - second) % 3,
      };

  bool consistent(
    PatternPuzzle puzzle,
    PatternTile answer, {
    required bool columns,
  }) {
    final tiles = [...puzzle.clues, answer];
    for (var feature = 0; feature < puzzle.tier.attributes; feature++) {
      final possible = puzzle.tier.operators.any(
        (rule) => Iterable.generate(3).every((line) {
          int value(int index) =>
              tiles[columns ? line + index * 3 : line * 3 + index].valueAt(
                feature,
              );
          return fits(rule, value(0), value(1), value(2));
        }),
      );
      if (!possible) return false;
    }
    return true;
  }

  test(
    '3,000 seeded matrices have exactly one completion even across both axes',
    () {
      for (final tier in PatternTier.values) {
        final distinct = <String>{};
        for (var seed = 1; seed <= 1000; seed++) {
          final puzzle = PatternPuzzle.generate(seed: seed, tier: tier);
          final repeated = PatternPuzzle.generate(seed: seed, tier: tier);
          expect(puzzle.clues, repeated.clues);
          expect(puzzle.options, repeated.options);
          expect(puzzle.options.toSet(), hasLength(4));
          if (tier == PatternTier.advanced) {
            expect(
              puzzle.operators,
              anyElement(isIn([PatternOperator.add, PatternOperator.subtract])),
            );
          }
          final candidates = <PatternTile>[
            for (var symbol = 0; symbol < 3; symbol++)
              for (var count = 0; count < 3; count++)
                for (
                  var mark = 0;
                  mark < (tier.attributes == 3 ? 3 : 1);
                  mark++
                )
                  PatternTile(symbol: symbol, count: count, mark: mark),
          ];
          final possible = candidates.where(
            (answer) =>
                consistent(puzzle, answer, columns: false) ||
                consistent(puzzle, answer, columns: true),
          );
          expect(possible, [puzzle.options[puzzle.answerIndex]]);
          distinct.add(puzzle.clues.toString());
        }
        expect(distinct.length, greaterThan(30));
      }
    },
  );

  test(
    'one selection is scored per step and out-of-range values do not advance',
    () {
      final run = PatternRun(seed: 15, tier: PatternTier.starter);
      expect(() => run.submit(4), throwsRangeError);
      expect(run.answered, 0);
      expect(run.submit((run.puzzle.answerIndex + 1) % 4).correct, isFalse);
      while (!run.complete) {
        expect(run.submit(run.puzzle.answerIndex).correct, isTrue);
      }
      expect(run.points, 83);
      expect(() => run.submit(0), throwsStateError);
    },
  );
}
