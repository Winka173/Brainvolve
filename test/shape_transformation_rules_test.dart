import 'package:cognivia/games/spatial/shape_transformation_rules.dart';
import 'package:flutter_test/flutter_test.dart';

/// Applies each step with a 2x2 matrix on (x, y) = (column, row), y pointing down.
Set<(int, int)> oracle(Set<(int, int)> cells, List<ShapeOperator> steps) {
  var points = {for (final (r, c) in cells) (c, r)};
  for (final step in steps) {
    final (a, b, c, d) = switch (step) {
      ShapeOperator.turnRight => (0, -1, 1, 0),
      ShapeOperator.turnLeft => (0, 1, -1, 0),
      ShapeOperator.halfTurn => (-1, 0, 0, -1),
      ShapeOperator.flipAcross => (-1, 0, 0, 1),
      ShapeOperator.flipDown => (1, 0, 0, -1),
    };
    points = {for (final (x, y) in points) (a * x + b * y, c * x + d * y)};
  }
  final left = points.map((p) => p.$1).reduce((a, b) => a < b ? a : b);
  final top = points.map((p) => p.$2).reduce((a, b) => a < b ? a : b);
  return {for (final (x, y) in points) (y - top, x - left)};
}

bool connected(Set<(int, int)> cells) {
  final seen = {cells.first};
  final stack = [cells.first];
  while (stack.isNotEmpty) {
    final (r, c) = stack.removeLast();
    for (final next in [(r - 1, c), (r + 1, c), (r, c - 1), (r, c + 1)]) {
      if (cells.contains(next) && seen.add(next)) stack.add(next);
    }
  }
  return seen.length == cells.length;
}

void main() {
  test('3,000 seeded decks have one exact result among distinct options', () {
    final answers = <int, int>{};
    for (final tier in ShapeTransformationTier.values) {
      for (var seed = 1; seed <= 1000; seed++) {
        final deck = ShapeTransformationDeck(seed: seed * 2711, tier: tier);
        final repeat = ShapeTransformationDeck(seed: seed * 2711, tier: tier);
        expect(deck.puzzles, hasLength(tier.rounds));
        for (final (index, puzzle) in deck.puzzles.indexed) {
          expect(
            puzzle.source.signature,
            repeat.puzzles[index].source.signature,
          );
          final source = puzzle.source.cells;
          expect(source, hasLength(tier.cells));
          expect(connected(source), isTrue);
          expect(puzzle.source.rows, lessThanOrEqualTo(4));
          expect(puzzle.source.columns, lessThanOrEqualTo(4));
          expect(puzzle.operators, hasLength(tier.operators));
          expect(puzzle.choices, hasLength(tier.choices));
          final images = {
            for (var flip = 0; flip < 2; flip++)
              for (var turns = 0; turns < 4; turns++)
                oracle(source, [
                  if (flip == 1) ShapeOperator.flipAcross,
                  ...List.filled(turns, ShapeOperator.turnRight),
                ]).toString(),
          };
          expect(images, hasLength(8), reason: 'symmetric source');
          final result = oracle(source, puzzle.operators);
          final matches = [
            for (final (option, shape) in puzzle.choices.indexed)
              if (shape.cells.length == result.length &&
                  shape.cells.containsAll(result))
                option,
          ];
          expect(matches, [puzzle.answerIndex]);
          expect(
            puzzle.choices.map((shape) => shape.signature).toSet(),
            hasLength(tier.choices),
          );
          for (final shape in puzzle.choices) {
            expect(images, contains(oracle(shape.cells, const []).toString()));
          }
          answers[puzzle.answerIndex] = (answers[puzzle.answerIndex] ?? 0) + 1;
        }
      }
    }
    expect(answers.keys.toSet(), {0, 1, 2, 3});
  });

  test('the practice L turns clockwise into a bar with its foot down left', () {
    final run = ShapeTransformationRun(ShapeTransformationDeck.practice());
    final puzzle = run.puzzle;
    expect(puzzle.result.cells, {(0, 0), (0, 1), (0, 2), (1, 0)});
    expect(
      puzzle.choices.map((shape) => shape.signature).toSet(),
      hasLength(3),
    );
    expect(run.apply(ShapeTransformationRun.answerAction(0)), isTrue);
    expect(run.correct, isTrue);
  });
}
