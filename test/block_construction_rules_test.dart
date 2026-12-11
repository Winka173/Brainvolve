import 'package:cognivia/games/spatial/block_construction_rules.dart';
import 'package:flutter_test/flutter_test.dart';

typedef Voxel = (int, int, int);

/// Turns stack heights into voxels, rotating the base [turn] quarter turns.
Set<Voxel> voxels(BlockModel model, [int turn = 0]) {
  final side = model.side;
  final result = <Voxel>{};
  for (final (index, height) in model.heights.indexed) {
    var (row, column) = (index ~/ side, index % side);
    for (var step = 0; step < turn; step++) {
      (row, column) = (column, -row);
    }
    for (var level = 0; level < height; level++) {
      result.add((row, column, level));
    }
  }
  return result;
}

Set<Voxel> anchored(Set<Voxel> cells) {
  if (cells.isEmpty) return cells;
  final top = cells.map((cell) => cell.$1).reduce((a, b) => a < b ? a : b);
  final left = cells.map((cell) => cell.$2).reduce((a, b) => a < b ? a : b);
  return {for (final (r, c, z) in cells) (r - top, c - left, z)};
}

bool sameModel(BlockModel a, BlockModel b) {
  final target = anchored(voxels(b));
  for (var turn = 0; turn < 4; turn++) {
    final turned = anchored(voxels(a, turn));
    if (turned.length == target.length && turned.containsAll(target)) {
      return true;
    }
  }
  return false;
}

/// Marches each viewing ray through closed unit boxes in floating point.
bool readable(BlockModel model) {
  final side = model.side;
  final seen = <int>{};
  for (var turn = 0; turn < 4; turn++) {
    final shown = model.turned(turn);
    for (var row = 0; row < side; row++) {
      for (var column = 0; column < side; column++) {
        final height = shown[row * side + column];
        var blocked = false;
        for (var tick = 1; tick <= 200 * side && !blocked; tick++) {
          final s = tick / 200;
          final x = column + .5 + s, y = row + .5 + s, z = height + .9 * s;
          for (final (index, stack) in shown.indexed) {
            if (index == row * side + column || stack == 0) continue;
            final (r, c) = (index ~/ side, index % side);
            const e = 1e-9;
            if (x >= c - e && x <= c + 1 + e && y >= r - e && y <= r + 1 + e) {
              if (z <= stack + e) blocked = true;
            }
          }
        }
        if (!blocked) seen.add(_source(side, row, column, turn));
      }
    }
  }
  return seen.length == side * side;
}

int _source(int side, int row, int column, int turn) {
  final last = side - 1;
  final (r, c) = switch (turn % 4) {
    0 => (row, column),
    1 => (last - column, row),
    2 => (last - row, last - column),
    _ => (column, last - row),
  };
  return r * side + c;
}

bool connected(BlockModel model) {
  final side = model.side;
  final cells = {
    for (final (index, height) in model.heights.indexed)
      if (height > 0) index,
  };
  final stack = [cells.first];
  final seen = {cells.first};
  while (stack.isNotEmpty) {
    final cell = stack.removeLast();
    final (row, column) = (cell ~/ side, cell % side);
    for (final (r, c) in [
      (row - 1, column),
      (row + 1, column),
      (row, column - 1),
      (row, column + 1),
    ]) {
      final next = r * side + c;
      if (r >= 0 && r < side && c >= 0 && c < side && cells.contains(next)) {
        if (seen.add(next)) stack.add(next);
      }
    }
  }
  return seen.length == cells.length;
}

/// Builds [heights] bottom layer first through the player's actions.
void build(BlockConstructionRun run, List<int> heights) {
  for (var layer = 1; layer <= run.puzzle.layers; layer++) {
    if (run.layer != layer) {
      expect(run.apply(BlockConstructionRun.layerAction(layer)), isTrue);
    }
    for (final (index, height) in heights.indexed) {
      if (height >= layer) {
        expect(run.apply(BlockConstructionRun.cellAction(index)), isTrue);
      }
    }
  }
}

void main() {
  test(
    '3,000 seeded decks contain distinct, connected, fully readable models',
    () {
      var fallbacks = 0;
      for (final tier in BlockConstructionTier.values) {
        for (var seed = 1; seed <= 1000; seed++) {
          final deck = BlockConstructionDeck(seed: seed * 7919, tier: tier);
          final repeat = BlockConstructionDeck(seed: seed * 7919, tier: tier);
          expect(deck.puzzles, hasLength(tier.rounds));
          fallbacks += deck.fallbacks;
          for (final (index, puzzle) in deck.puzzles.indexed) {
            final model = puzzle.target;
            expect(model.heights, repeat.puzzles[index].target.heights);
            expect(model.side, tier.side);
            expect(model.height, lessThanOrEqualTo(tier.layers));
            expect(model.heights.every((height) => height >= 0), isTrue);
            expect(connected(model), isTrue);
            expect(readable(model), isTrue, reason: '$seed ${model.heights}');
            expect(model.height, tier.layers);
            for (final other in deck.puzzles.take(index)) {
              expect(sameModel(model, other.target), isFalse);
            }
          }
        }
      }
      expect(fallbacks, 0);
    },
    timeout: const Timeout(Duration(minutes: 5)),
  );

  test('fallback models are distinct, connected and readable', () {
    for (final tier in BlockConstructionTier.values) {
      final models = [
        for (final heights in BlockConstructionDeck.fallback[tier]!)
          BlockModel(tier.side, heights),
      ];
      for (final (index, model) in models.indexed) {
        expect(model.height, lessThanOrEqualTo(tier.layers));
        expect(connected(model), isTrue);
        expect(readable(model), isTrue);
        expect(model.readable, isTrue);
        for (final other in models.take(index)) {
          expect(sameModel(model, other), isFalse);
        }
      }
    }
  });

  test('readability agrees with the floating-point ray oracle', () {
    var hidden = 0;
    for (var seed = 1; seed <= 4000; seed++) {
      final heights = [
        for (var i = 0; i < 16; i++) (seed * 37 + i * i * 11) % 5,
      ];
      final model = BlockModel(4, heights);
      expect(model.readable, readable(model), reason: '$heights');
      if (!readable(model)) hidden++;
    }
    expect(hidden, greaterThan(0));
    final pit = BlockModel(3, const [4, 4, 4, 4, 0, 4, 4, 4, 4]);
    expect(pit.readable, isFalse);
  });

  test('every quarter turn and placement of the target is accepted', () {
    final deck = BlockConstructionDeck(
      seed: 61,
      tier: BlockConstructionTier.advanced,
    );
    for (final (index, puzzle) in deck.puzzles.indexed) {
      final target = puzzle.target;
      final side = target.side;
      var accepted = 0;
      for (var turn = 0; turn < 4; turn++) {
        final turned = BlockModel(side, target.turned(turn));
        for (var down = 1 - side; down < side; down++) {
          for (var across = 1 - side; across < side; across++) {
            final placed = List.filled(side * side, 0);
            var fits = true;
            for (final (cell, height) in turned.heights.indexed) {
              if (height == 0) continue;
              final r = cell ~/ side + down, c = cell % side + across;
              if (r < 0 || r >= side || c < 0 || c >= side) {
                fits = false;
                break;
              }
              placed[r * side + c] = height;
            }
            if (!fits) continue;
            final candidate = BlockModel(side, placed);
            expect(target.congruent(candidate), isTrue);
            expect(sameModel(candidate, target), isTrue);
            expect(target.difference(candidate), (missing: 0, extra: 0));
            accepted++;
          }
        }
      }
      expect(accepted, greaterThanOrEqualTo(4), reason: '$index');
      final mirrored = BlockModel(side, [
        for (var cell = 0; cell < side * side; cell++)
          target.heights[(cell ~/ side) * side + side - 1 - cell % side],
      ]);
      expect(target.congruent(mirrored), sameModel(target, mirrored));
    }
  });

  test('a mirrored chiral model and a changed stack are rejected', () {
    final target = BlockModel(3, const [3, 1, 0, 1, 0, 0, 2, 0, 0]);
    final mirrored = BlockModel(3, const [0, 1, 3, 0, 0, 1, 0, 0, 2]);
    expect(sameModel(target, mirrored), isFalse);
    expect(target.congruent(mirrored), isFalse);
    final changed = BlockModel(3, const [3, 1, 0, 1, 0, 0, 1, 0, 0]);
    expect(target.congruent(changed), isFalse);
    expect(target.difference(changed), (missing: 1, extra: 0));
    final shifted = BlockModel(3, const [0, 3, 1, 0, 1, 0, 0, 2, 0]);
    expect(target.congruent(shifted), isTrue);
  });

  test(
    'layers require support, undo and clear restore builds, edits are bounded',
    () {
      final deck = BlockConstructionDeck(
        seed: 61,
        tier: BlockConstructionTier.standard,
      );
      final run = BlockConstructionRun(deck);
      final first = BlockConstructionRun.cellAction(0);
      expect(run.apply(BlockConstructionRun.layerAction(2)), isTrue);
      expect(run.cell(0), BlockCellState.unsupported);
      expect(run.canApply(first), isFalse);
      expect(run.apply(BlockConstructionRun.layerAction(1)), isTrue);
      expect(run.apply(first), isTrue);
      expect(run.apply(BlockConstructionRun.layerAction(2)), isTrue);
      expect(run.apply(first), isTrue);
      expect(run.built.heights.first, 2);
      expect(run.apply(BlockConstructionRun.layerAction(1)), isTrue);
      expect(run.cell(0), BlockCellState.covered);
      expect(run.canApply(first), isFalse);
      expect(run.apply(BlockConstructionRun.clearAction), isTrue);
      expect(run.built.blocks, 0);
      expect(run.apply(BlockConstructionRun.undoAction), isTrue);
      expect(run.built.heights.first, 2);
      expect(run.canApply(BlockConstructionRun.layerAction(4)), isFalse);
      expect(run.canApply(BlockConstructionRun.cellAction(16)), isFalse);
      while (!run.exhausted) {
        expect(run.apply(BlockConstructionRun.turnAction), isTrue);
      }
      expect(run.edits, BlockConstructionRun.editLimit);
      expect(run.canApply(BlockConstructionRun.turnAction), isFalse);
      expect(run.canApply(first), isFalse);
      expect(run.apply(BlockConstructionRun.checkAction), isTrue);
      expect(run.correct, isFalse);
      expect(run.apply(BlockConstructionRun.advanceAction), isTrue);
      expect(run.edits, 0);
      expect(run.built.blocks, 0);
    },
  );

  test('rebuilding every model from a turned view scores 100', () {
    for (final tier in BlockConstructionTier.values) {
      final deck = BlockConstructionDeck(seed: 404, tier: tier);
      final run = BlockConstructionRun(deck);
      for (var round = 0; round < tier.rounds; round++) {
        if (round > 0) run.apply(BlockConstructionRun.advanceAction);
        run.apply(BlockConstructionRun.turnAction);
        build(run, run.puzzle.target.turned(round % 4));
        expect(run.apply(BlockConstructionRun.checkAction), isTrue);
        expect(run.correct, isTrue);
        expect(run.edits, lessThan(BlockConstructionRun.editLimit));
      }
      expect(run.complete, isTrue);
      expect(run.points, 100);
    }
  });
}
