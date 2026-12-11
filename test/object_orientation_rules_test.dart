import 'dart:math' as math;

import 'package:cognivia/games/spatial/object_orientation_rules.dart';
import 'package:flutter_test/flutter_test.dart';

/// Rotates the map vector into the traveller's frame and reads its angle.
RelativeDirection oracle(ObjectOrientationPuzzle puzzle, Landmark landmark) {
  var x = (landmark.column - puzzle.column).toDouble();
  var y = (puzzle.row - landmark.row).toDouble();
  final quarterTurns =
      (puzzle.facing.index ~/ 2 +
          puzzle.turns.fold<int>(
            0,
            (sum, turn) =>
                sum +
                switch (turn) {
                  ObjectOrientationTurn.left => 3,
                  ObjectOrientationTurn.right => 1,
                  ObjectOrientationTurn.around => 2,
                },
          )) %
      4;
  for (var turn = 0; turn < quarterTurns; turn++) {
    (x, y) = (-y, x);
  }
  final degrees = (math.atan2(x, y) * 180 / math.pi + 360) % 360;
  expect(degrees % 45, closeTo(0, 1e-9));
  return RelativeDirection.values[(degrees / 45).round() % 8];
}

void main() {
  test('3,000 seeded decks have exact, distinct landmark directions', () {
    final answers = <ObjectOrientationTier, Map<RelativeDirection, int>>{};
    for (final tier in ObjectOrientationTier.values) {
      final counts = answers[tier] = {};
      for (var seed = 1; seed <= 1000; seed++) {
        final deck = ObjectOrientationDeck(seed: seed * 4513, tier: tier);
        final repeat = ObjectOrientationDeck(seed: seed * 4513, tier: tier);
        expect(deck.puzzles, hasLength(tier.rounds));
        RelativeDirection? last;
        for (final (index, puzzle) in deck.puzzles.indexed) {
          final again = repeat.puzzles[index];
          expect(
            (puzzle.row, puzzle.column, puzzle.facing, '${puzzle.turns}'),
            (again.row, again.column, again.facing, '${again.turns}'),
          );
          expect(puzzle.facing.index.isEven, isTrue);
          expect(puzzle.turns, hasLength(tier.turns));
          expect(puzzle.options, hasLength(tier.directions));
          expect(puzzle.options.toSet(), hasLength(tier.directions));
          expect(puzzle.landmarks, hasLength(tier.landmarks));
          final cells = {(puzzle.row, puzzle.column)};
          final seen = <RelativeDirection>{};
          for (final landmark in puzzle.landmarks) {
            expect(cells.add((landmark.row, landmark.column)), isTrue);
            expect(landmark.row, inInclusiveRange(0, 6));
            expect(landmark.column, inInclusiveRange(0, 6));
            final direction = oracle(puzzle, landmark);
            expect(puzzle.options, contains(direction));
            expect(seen.add(direction), isTrue);
          }
          expect(
            puzzle.landmarks.map((item) => item.shape).toSet(),
            hasLength(tier.landmarks),
          );
          final answer = oracle(puzzle, puzzle.goal);
          expect(puzzle.answer, answer);
          expect(puzzle.options[puzzle.answerIndex], answer);
          expect(answer, isNot(last));
          last = answer;
          counts[answer] = (counts[answer] ?? 0) + 1;
        }
      }
    }
    for (final tier in ObjectOrientationTier.values) {
      final counts = answers[tier]!;
      expect(counts, hasLength(tier.directions));
      final total = counts.values.fold(0, (a, b) => a + b);
      for (final count in counts.values) {
        expect(count, greaterThan(total / tier.directions / 2));
      }
    }
  });

  test('turns change the frame exactly', () {
    final puzzle = ObjectOrientationPuzzle(
      row: 3,
      column: 3,
      facing: Heading.north,
      turns: const [ObjectOrientationTurn.left, ObjectOrientationTurn.around],
      landmarks: const [Landmark(LandmarkShape.star, 1, 5)],
      target: 0,
      directions: 8,
    );
    expect(puzzle.finalFacing, Heading.east);
    expect(puzzle.answer, RelativeDirection.aheadLeft);
    expect(oracle(puzzle, puzzle.goal), RelativeDirection.aheadLeft);
    expect(
      () => puzzle.bearing(const Landmark(LandmarkShape.circle, 2, 5)),
      throwsStateError,
    );
  });

  test('the practice map asks for a left turn of attention', () {
    final run = ObjectOrientationRun(ObjectOrientationDeck.practice());
    expect(run.puzzle.answer, RelativeDirection.left);
    expect(run.puzzle.options, [
      RelativeDirection.ahead,
      RelativeDirection.right,
      RelativeDirection.behind,
      RelativeDirection.left,
    ]);
    expect(run.apply(ObjectOrientationRun.answerAction(3)), isTrue);
    expect(run.correct, isTrue);
    expect(run.points, 100);
  });
}
