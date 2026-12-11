import 'package:cognivia/games/spatial/spatial_grid_rules.dart';
import 'package:flutter_test/flutter_test.dart';

/// Separate reading of each clue over (row, column) pairs.
bool satisfies(GridClue clue, List<(int, int)> at, int size) {
  final (r, c) = at[clue.a];
  final (r2, c2) = clue.b < 0 ? (0, 0) : at[clue.b];
  final edge = {0, size - 1};
  return switch (clue.kind) {
    GridClueKind.inRow => r == clue.value,
    GridClueKind.inColumn => c == clue.value,
    GridClueKind.corner => edge.contains(r) && edge.contains(c),
    GridClueKind.directlyLeft => r == r2 && c2 - c == 1,
    GridClueKind.directlyAbove => c == c2 && r2 - r == 1,
    GridClueKind.somewhereLeft => c < c2,
    GridClueKind.somewhereAbove => r < r2,
    GridClueKind.sharesSide => {
      (r - r2).abs(),
      (c - c2).abs(),
    }.containsAll({0, 1}),
  };
}

/// Enumerates every placement of distinct cells and keeps those meeting all clues.
List<List<int>> solutions(SpatialGridPuzzle puzzle) {
  final size = puzzle.size, objects = puzzle.shapes.length;
  final result = <List<int>>[];
  void extend(List<int> chosen) {
    if (chosen.length == objects) {
      final at = [for (final cell in chosen) (cell ~/ size, cell % size)];
      if (puzzle.clues.every((clue) => satisfies(clue, at, size))) {
        result.add([...chosen]);
      }
      return;
    }
    for (var cell = 0; cell < size * size; cell++) {
      if (!chosen.contains(cell)) extend([...chosen, cell]);
    }
  }

  extend([]);
  return result;
}

void main() {
  test(
    '3,000 seeded decks have exactly one arrangement and no spare clue',
    () {
      for (final tier in SpatialGridTier.values) {
        for (var seed = 1; seed <= 1000; seed++) {
          final deck = SpatialGridDeck(seed: seed * 3001, tier: tier);
          final repeat = SpatialGridDeck(seed: seed * 3001, tier: tier);
          expect(deck.puzzles, hasLength(tier.rounds));
          for (final (index, puzzle) in deck.puzzles.indexed) {
            expect(puzzle.solution, repeat.puzzles[index].solution);
            expect(puzzle.shapes.toSet(), hasLength(tier.objects));
            expect(puzzle.solution.toSet(), hasLength(tier.objects));
            expect(puzzle.clues, isNotEmpty);
            expect(
              SpatialGridPuzzle.count(tier.size, tier.objects, puzzle.clues),
              1,
            );
            for (final clue in puzzle.clues) {
              final fewer = [...puzzle.clues]..remove(clue);
              expect(
                SpatialGridPuzzle.count(tier.size, tier.objects, fewer),
                2,
                reason: 'redundant clue',
              );
            }
            expect(solutions(puzzle), [puzzle.solution]);
          }
        }
      }
    },
    timeout: const Timeout(Duration(minutes: 8)),
  );

  test('placing, moving and clearing objects follows the selection', () {
    final run = SpatialGridRun(SpatialGridDeck.practice());
    expect(run.canApply(SpatialGridRun.checkAction), isFalse);
    expect(run.apply(SpatialGridRun.cellAction(4)), isTrue);
    expect(run.cells, [4, -1]);
    expect(run.selected, 1);
    expect(run.apply(SpatialGridRun.cellAction(4)), isTrue);
    expect(run.cells, [-1, 4]);
    expect(run.selected, 0);
    expect(run.apply(SpatialGridRun.cellAction(0)), isTrue);
    expect(run.apply(SpatialGridRun.selectAction(1)), isTrue);
    expect(run.apply(SpatialGridRun.cellAction(1)), isTrue);
    expect(run.cells, [0, 1]);
    expect(run.apply(SpatialGridRun.cellAction(1)), isTrue);
    expect(run.cells, [0, -1]);
    expect(run.apply(SpatialGridRun.clearAction), isTrue);
    expect(run.cells, [-1, -1]);
    expect(run.apply(SpatialGridRun.cellAction(0)), isTrue);
    expect(run.apply(SpatialGridRun.cellAction(1)), isTrue);
    expect(run.apply(SpatialGridRun.checkAction), isTrue);
    expect(run.correct, isTrue);
    expect(run.points, 100);
  });

  test('the edit limit leaves only checking', () {
    final run = SpatialGridRun(
      SpatialGridDeck(seed: 61, tier: SpatialGridTier.standard),
    );
    for (var edit = 0; edit < SpatialGridRun.editLimit; edit++) {
      expect(run.apply(SpatialGridRun.cellAction(edit % 9)), isTrue);
    }
    expect(run.exhausted, isTrue);
    expect(run.canApply(SpatialGridRun.cellAction(0)), isFalse);
  });
}
