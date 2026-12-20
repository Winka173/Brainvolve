import 'dart:collection';

import 'package:cognivia/games/problem_solving/water_sort_rules.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  List<List<int>>? pour(List<List<int>> tubes, int capacity, int from, int to) {
    final a = tubes[from];
    final b = tubes[to];
    if (from == to ||
        a.isEmpty ||
        b.length == capacity ||
        (b.isNotEmpty && a.last != b.last)) {
      return null;
    }
    final top = a.last;
    var count = 0;
    for (final unit in a.reversed) {
      if (unit != top || b.length + count == capacity) break;
      count++;
    }
    final result = tubes.map((tube) => tube.toList()).toList();
    result[from].removeRange(a.length - count, a.length);
    result[to].addAll(List.filled(count, top));
    return result;
  }

  bool solved(List<List<int>> tubes, int capacity) => tubes.every(
    (tube) =>
        tube.isEmpty || (tube.length == capacity && tube.toSet().length == 1),
  );
  String key(List<List<int>> tubes) =>
      (tubes.map((tube) => tube.join()).toList()..sort()).join('|');

  test(
    '3,000 generated puzzles conserve units and have valid independent solution paths',
    () {
      for (final tier in WaterTier.values) {
        final boards = <String>{};
        for (var seed = 1; seed <= 1000; seed++) {
          final puzzle = WaterPuzzle.generate(seed: seed, tier: tier);
          final replay = WaterPuzzle.generate(seed: seed, tier: tier);
          expect(puzzle.start.tubes, replay.start.tubes);
          expect(puzzle.solution, replay.solution);
          expect(puzzle.start.solved, isFalse);
          expect(puzzle.start.tubes.length, tier.colors + 2);
          final colorCounts = <int, int>{};
          for (final tube in puzzle.start.tubes) {
            expect(tube.length, lessThanOrEqualTo(tier.capacity));
            for (final color in tube) {
              colorCounts.update(
                color,
                (count) => count + 1,
                ifAbsent: () => 1,
              );
            }
          }
          expect(colorCounts, {
            for (var i = 0; i < tier.colors; i++) i: tier.capacity,
          });
          var tubes = puzzle.start.tubes;
          for (final move in puzzle.solution) {
            final next = pour(tubes, tier.capacity, move.from, move.to);
            expect(next, isNotNull);
            tubes = next!;
          }
          expect(solved(tubes, tier.capacity), isTrue);
          boards.add(key(puzzle.start.tubes));
        }
        expect(boards.length, greaterThan(8));
      }
    },
  );

  test(
    'an independent breadth-first search finds reachable solutions for starter boards',
    () {
      for (var seed = 1; seed <= 20; seed++) {
        final puzzle = WaterPuzzle.generate(
          seed: seed,
          tier: WaterTier.starter,
        );
        final capacity = puzzle.tier.capacity;
        final visited = {key(puzzle.start.tubes)};
        final queue = Queue.of([(puzzle.start.tubes, 0)]);
        int? shortest;
        while (queue.isNotEmpty) {
          final (tubes, moves) = queue.removeFirst();
          if (solved(tubes, capacity)) {
            shortest = moves;
            break;
          }
          for (var from = 0; from < tubes.length; from++) {
            for (var to = 0; to < tubes.length; to++) {
              final next = pour(tubes, capacity, from, to);
              if (next != null && visited.add(key(next))) {
                queue.add((next, moves + 1));
              }
            }
          }
        }
        expect(shortest, isNotNull);
        expect(shortest, inInclusiveRange(3, puzzle.solution.length));
      }
    },
  );

  test(
    'illegal pours are inert, undo restores contents and never refunds effort',
    () {
      final puzzle = WaterPuzzle.generate(seed: 2, tier: WaterTier.standard);
      final run = WaterRun(puzzle);
      expect(run.pour((from: 0, to: 0)), isFalse);
      expect(run.moves, 0);
      final first = puzzle.solution.first;
      expect(run.pour(first), isTrue);
      expect(run.undo(), isTrue);
      expect(run.moves, 1);
      expect(run.board.tubes, puzzle.start.tubes);
      for (final move in puzzle.solution) {
        expect(run.pour(move), isTrue);
      }
      expect(run.board.solved, isTrue);
      expect(run.pour(first), isFalse);
      expect(run.points, 98);
    },
  );

  test('progress counts finished colours and reaches 1 when solved', () {
    for (final tier in WaterTier.values) {
      for (var seed = 1; seed <= 200; seed++) {
        final puzzle = WaterPuzzle.generate(seed: seed, tier: tier);
        final run = WaterRun(puzzle);
        expect(run.board.progress, lessThan(1.0), reason: '$tier $seed');
        for (final move in puzzle.solution) {
          run.pour(move);
          final board = run.board;
          // Independent count: colours whose every unit sits in one full tube.
          final colours = {for (final t in board.tubes) ...t};
          final finished = colours.where(
            (c) => board.tubes.any(
              (t) => t.length == board.capacity && t.every((x) => x == c),
            ),
          );
          expect(board.progress, finished.length / colours.length);
        }
        expect(run.board.progress, 1.0);
      }
    }
  });
}
