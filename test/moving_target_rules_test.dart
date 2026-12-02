import 'dart:math' as math;

import 'package:cognivia/games/attention/moving_target_rules.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test(
    '3,000 decks preserve separation bounds, quotas and exact final identities',
    () {
      for (final tier in MovingTargetTier.values) {
        for (var seed = 1; seed <= 1000; seed++) {
          final deck = MovingTargetDeck(seed: seed, tier: tier);
          expect(deck.puzzles, hasLength(tier.rounds));
          for (final puzzle in deck.puzzles) {
            final occupants = List.generate(puzzle.slots, (index) => index);
            expect(puzzle.swaps, hasLength(tier.segments));
            expect(puzzle.marked, hasLength(tier.targets));
            for (final (index, segment) in puzzle.swaps.indexed) {
              expect(
                segment,
                hasLength(tier == MovingTargetTier.advanced ? 2 : 1),
              );
              final changed = <int>{};
              for (final swap in segment) {
                expect(changed.add(swap.first), isTrue);
                expect(changed.add(swap.second), isTrue);
                final step = puzzle.center(swap.first);
                final other = puzzle.center(swap.second);
                expect((step.x - other.x).abs() + (step.y - other.y).abs(), 1);
                final temporary = occupants[swap.first];
                occupants[swap.first] = occupants[swap.second];
                occupants[swap.second] = temporary;
              }
              if (segment.length == 2) {
                final first = _center(puzzle, segment[0]);
                final second = _center(puzzle, segment[1]);
                final distance = math.sqrt(_distanceSquared(first, second));
                expect(distance - 1, greaterThan(.55));
              }
              for (final (slot, piece) in occupants.indexed) {
                expect(puzzle.slotAfter(piece, index + 1), slot);
              }
              if (seed <= 80) _verifyFrames(puzzle, index);
            }
            final expected = puzzle.marked.map(occupants.indexOf).toSet();
            expect(puzzle.targetSlots, expected);
            expect(
              puzzle.marked.every((piece) => occupants[piece] != piece),
              isTrue,
            );
          }
        }
      }
    },
  );

  test(
    'step mode prevents skipping or premature scoring and keeps correct picks',
    () {
      final run = MovingTargetRun(
        MovingTargetDeck.practice(),
        MovingTargetMode.stepByStep,
      );
      expect(run.apply('~'), isFalse);
      expect(run.apply('!'), isTrue);
      expect(run.apply('~'), isFalse);
      for (var index = 0; index < 5; index++) {
        expect(run.apply('?'), isTrue);
      }
      expect(run.segment, 5);
      expect(run.apply('?'), isFalse);
      expect(run.apply('~'), isTrue);
      expect(run.apply('+'), isFalse);
      expect(run.puzzle.targetSlots, {2});
      expect(run.apply('2'), isTrue);
      expect(run.apply('0'), isFalse);
      expect(run.apply('+'), isTrue);
      expect(run.complete, isTrue);
      expect(run.points, 100);
    },
  );
}

MovingPoint _center(MovingTargetPuzzle puzzle, MovingSwap swap) {
  final a = puzzle.center(swap.first);
  final b = puzzle.center(swap.second);
  return (x: (a.x + b.x) / 2, y: (a.y + b.y) / 2);
}

double _distanceSquared(MovingPoint a, MovingPoint b) =>
    (a.x - b.x) * (a.x - b.x) + (a.y - b.y) * (a.y - b.y);

void _verifyFrames(MovingTargetPuzzle puzzle, int segment) {
  for (var frame = 0; frame <= 8; frame++) {
    final positions = [
      for (var identity = 0; identity < puzzle.slots; identity++)
        puzzle.position(identity, segment + frame / 8),
    ];
    var smallest = double.infinity;
    for (final (a, point) in positions.indexed) {
      expect(point.x, inInclusiveRange(.2, puzzle.tier.columns - .2));
      expect(point.y, inInclusiveRange(.2, puzzle.tier.rows - .2));
      for (var b = a + 1; b < positions.length; b++) {
        smallest = math.min(smallest, _distanceSquared(point, positions[b]));
      }
    }
    expect(smallest, greaterThan(.55 * .55));
  }
}
