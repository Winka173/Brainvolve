import 'dart:collection';

import 'package:cognivia/games/spatial/three_d_rotation_rules.dart';
import 'package:flutter_test/flutter_test.dart';

CubePosition quarter(CubePosition cell, RotationAxis axis, bool positive) {
  final (x, y, z) = cell;
  return switch ((axis, positive)) {
    (RotationAxis.x, true) => (x, -z, y),
    (RotationAxis.x, false) => (x, z, -y),
    (RotationAxis.y, true) => (z, y, -x),
    (RotationAxis.y, false) => (-z, y, x),
    (RotationAxis.z, true) => (-y, x, z),
    (RotationAxis.z, false) => (y, -x, z),
  };
}

String positions(Iterable<CubePosition> cells) =>
    (cells.map((cell) => cell.toString()).toList()..sort()).join(';');

List<(List<CubePosition>, int)> reachable(List<CubePosition> cells, int axes) {
  final queue = Queue.of([(cells, 0)]);
  final visible = <(List<CubePosition>, int)>[];
  final seen = {positions(cells)};
  while (queue.isNotEmpty) {
    final (state, depth) = queue.removeFirst();
    visible.add((state, depth));
    for (final axis in RotationAxis.values.take(axes)) {
      for (final positive in [true, false]) {
        final next = state
            .map((cell) => quarter(cell, axis, positive))
            .toList();
        if (seen.add(positions(next))) queue.add((next, depth + 1));
      }
    }
  }
  return visible;
}

void main() {
  test(
    '3,000 seeded decks have connected cubes and reachable nontrivial targets',
    () {
      for (final tier in ThreeDRotationTier.values) {
        for (var seed = 1; seed <= 1000; seed++) {
          final deck = ThreeDRotationDeck(seed: seed, tier: tier);
          final repeated = ThreeDRotationDeck(seed: seed, tier: tier);
          final starts = <String>{};
          expect(deck.puzzles, hasLength(tier.rounds));
          for (final (index, puzzle) in deck.puzzles.indexed) {
            final cells = puzzle.cells;
            expect(starts.add(positions(cells)), isTrue);
            expect(cells.toSet(), hasLength(tier.cubes));
            expect(positions(cells), positions(repeated.puzzles[index].cells));
            expect(
              puzzle.target.distance(repeated.puzzles[index].target),
              closeTo(0, 1e-6),
            );
            final reached = <CubePosition>{cells.first};
            final frontier = Queue.of(reached);
            while (frontier.isNotEmpty) {
              final (x, y, z) = frontier.removeFirst();
              for (final other in cells) {
                if ((other.$1 - x).abs() +
                            (other.$2 - y).abs() +
                            (other.$3 - z).abs() ==
                        2 &&
                    reached.add(other)) {
                  frontier.add(other);
                }
              }
            }
            expect(reached, hasLength(tier.cubes));

            final target = positions(cells.map(puzzle.target.rotateCell));
            final oracle = reachable(cells, tier.axes);
            final matches = oracle.where(
              (state) => positions(state.$1) == target,
            );
            expect(matches.single.$2, greaterThanOrEqualTo(tier.minimumTurns));
            for (final axis in RotationAxis.values) {
              final turned = SpatialRotation.around(axis, 90);
              for (final cell in cells) {
                expect(turned.rotateCell(cell), quarter(cell, axis, true));
              }
            }
          }
        }
      }
      expect(
        () => ThreeDRotationDeck(seed: 0, tier: ThreeDRotationTier.starter),
        throwsArgumentError,
      );
    },
  );

  test(
    'whole-object symmetry and quaternion sign are accepted inside angular tolerance',
    () {
      const base = SpatialRotation.identity;
      final target = base.turn(RotationAxis.z, 90);
      final symmetric = ThreeDRotationPuzzle(ThreeDRotationTier.advanced, [
        (-1, 0, 0),
        (1, 0, 0),
      ], target);
      final alternative = base.turn(RotationAxis.z, -90);
      expect(target.distance(alternative), closeTo(180, 1e-6));
      expect(symmetric.matches(alternative), isTrue);
      expect(symmetric.equivalents, hasLength(8));

      final asymmetric = ThreeDRotationDeck.practice().puzzles.single;
      final actual = asymmetric.target;
      final alternateSign = SpatialRotation(
        -actual.w,
        -actual.x,
        -actual.y,
        -actual.z,
      );
      expect(actual.distance(alternateSign), closeTo(0, 1e-6));
      expect(asymmetric.matches(actual.turn(RotationAxis.x, 12)), isTrue);
      expect(asymmetric.matches(actual.turn(RotationAxis.x, 12.01)), isFalse);
      expect(asymmetric.matches(base), isFalse);
    },
  );

  test(
    'drag rotates available axes and grace, snap, reset and undo keep exact turns',
    () {
      final run = ThreeDRotationRun(ThreeDRotationDeck.practice());
      expect(run.apply(ThreeDRotationRun.dragAction(27, 1)), isFalse);
      expect(run.apply(ThreeDRotationRun.dragAction(0, 0)), isFalse);
      expect(run.apply(ThreeDRotationRun.dragAction(27, 0)), isTrue);
      expect(run.puzzle.error(run.orientation), closeTo(9, 1e-6));
      expect(run.apply(ThreeDRotationRun.snapAction), isTrue);
      expect(run.puzzle.error(run.orientation), closeTo(0, 1e-6));
      expect(run.apply(ThreeDRotationRun.resetAction), isTrue);
      expect(run.puzzle.matches(run.orientation), isFalse);
      expect(run.apply(ThreeDRotationRun.undoAction), isTrue);
      expect(run.puzzle.matches(run.orientation), isTrue);
      expect(run.apply(ThreeDRotationRun.undoAction), isTrue);
      expect(run.puzzle.error(run.orientation), closeTo(9, 1e-6));
      expect(run.apply(ThreeDRotationRun.checkAction), isTrue);
      expect(run.correct, isTrue);
      expect(run.points, 100);
      expect(run.apply(ThreeDRotationRun.undoAction), isFalse);
    },
  );
}
