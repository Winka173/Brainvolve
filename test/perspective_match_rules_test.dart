import 'package:cognivia/games/spatial/perspective_match_rules.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test(
    '3,000 decks agree with an independent ray oracle and have distinct choices',
    () {
      for (final tier in PerspectiveMatchTier.values) {
        final views = <ProjectionView>{};
        for (var seed = 1; seed <= 1000; seed++) {
          final deck = PerspectiveMatchDeck(seed: seed, tier: tier);
          final repeat = PerspectiveMatchDeck(seed: seed, tier: tier);
          expect(deck.puzzles, hasLength(tier.rounds));
          for (final (index, puzzle) in deck.puzzles.indexed) {
            final height = puzzle.object.heights;
            final side = puzzle.object.side;
            final extent = puzzle.solution.size;
            final oracle = <int>{};
            for (var r = 0; r < extent; r++) {
              for (var c = 0; c < extent; c++) {
                if (c >= side) continue;
                final elevation = extent - r;
                final blocked = switch (puzzle.view) {
                  ProjectionView.front => Iterable.generate(
                    side,
                    (depth) => height[depth * side + c],
                  ).any((h) => h >= elevation),
                  ProjectionView.back => Iterable.generate(
                    side,
                    (depth) => height[depth * side + side - 1 - c],
                  ).any((h) => h >= elevation),
                  ProjectionView.right =>
                    height
                        .skip((side - 1 - c) * side)
                        .take(side)
                        .any((h) => h >= elevation),
                  ProjectionView.left =>
                    height.skip(c * side).take(side).any((h) => h >= elevation),
                  ProjectionView.top => r < side && height[r * side + c] > 0,
                };
                if (blocked) oracle.add(r * extent + c);
              }
            }
            expect(puzzle.solution.visible, oracle);
            expect(
              puzzle.options.map((option) => option.signature).toSet(),
              hasLength(tier.choices),
            );
            expect(puzzle.options[puzzle.answerIndex].visible, oracle);
            for (final option in puzzle.options) {
              for (final tile in option.visible) {
                final (row, column) = (tile ~/ extent, tile % extent);
                expect(column, lessThan(side));
                if (puzzle.view == ProjectionView.top) {
                  expect(row, lessThan(side));
                } else if (row + 1 < extent) {
                  expect(option.visible, contains(tile + extent));
                }
              }
            }
            expect(
              puzzle.options.map((option) => option.signature),
              repeat.puzzles[index].options.map((option) => option.signature),
            );
            expect(
              puzzle.options.every(
                (option) => option.visible.isNotEmpty && option.size == extent,
              ),
              isTrue,
            );
            views.add(puzzle.view);
          }
        }
        expect(views, ProjectionView.values.take(tier.views).toSet());
      }
    },
  );

  test(
    'inspection rotates the model without changing what counts as the expected view',
    () {
      final run = PerspectiveMatchRun(PerspectiveMatchDeck.practice());
      final expected = run.puzzle.solution.signature;
      expect(run.apply(PerspectiveMatchRun.rotateAction), isTrue);
      expect(run.turn, 1);
      expect(run.apply(PerspectiveMatchRun.inspectAction), isTrue);
      expect(run.heights, isTrue);
      expect(run.puzzle.solution.signature, expected);
      expect(run.apply('${run.puzzle.answerIndex}'), isTrue);
      expect(run.correct, isTrue);
      expect(run.apply(PerspectiveMatchRun.inspectAction), isFalse);
      expect(run.apply('-'), isTrue);
      expect(run.heights, isFalse);
      expect(run.turn, 0);
    },
  );
}
