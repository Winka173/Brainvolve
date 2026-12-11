import 'dart:collection';

import 'package:cognivia/games/problem_solving/sliding_puzzle_rules.dart';
import 'package:flutter_test/flutter_test.dart';

/// Breadth-first optimal solution on a 3 by 3 board, as cells to tap.
List<int> optimal(List<int> start) {
  final goal = solvedBoard(3).join(',');
  final parent = <String, (String, int)?>{start.join(','): null};
  final queue = Queue.of([start]);
  while (queue.isNotEmpty) {
    final board = queue.removeFirst();
    final key = board.join(',');
    if (key == goal) {
      final taps = <int>[];
      var at = key;
      while (parent[at] != null) {
        final (prev, cell) = parent[at]!;
        taps.add(cell);
        at = prev;
      }
      return taps.reversed.toList();
    }
    final gap = board.indexOf(0);
    for (final cell in [
      gap - 3,
      gap + 3,
      if (gap % 3 > 0) gap - 1,
      if (gap % 3 < 2) gap + 1,
    ]) {
      if (cell < 0 || cell >= 9) continue;
      final next = [...board]
        ..[gap] = board[cell]
        ..[cell] = 0;
      final k = next.join(',');
      if (!parent.containsKey(k)) {
        parent[k] = (key, cell);
        queue.add(next);
      }
    }
  }
  throw StateError('unsolvable');
}

/// Parity of the permutation by cycle counting, independent of inversions.
bool evenPermutation(List<int> board) {
  final seen = List.filled(board.length, false);
  var transpositions = 0;
  for (var i = 0; i < board.length; i++) {
    var length = 0;
    for (
      var j = i;
      !seen[j];
      j = (board[j] + board.length - 1) % board.length
    ) {
      seen[j] = true;
      length++;
    }
    if (length > 0) transpositions += length - 1;
  }
  return transpositions.isEven;
}

void main() {
  test('3,000 seeded decks pass the parity check and stay within bound', () {
    for (final tier in SlidingPuzzleTier.values) {
      for (var seed = 1; seed <= 1000; seed++) {
        final deck = SlidingPuzzleDeck(seed: seed * 211, tier: tier);
        final repeat = SlidingPuzzleDeck(seed: seed * 211, tier: tier);
        expect(deck.puzzles, hasLength(tier.rounds));
        for (final (index, p) in deck.puzzles.indexed) {
          expect(p.start, repeat.puzzles[index].start);
          expect(p.start.toSet(), {
            for (var i = 0; i < tier.size * tier.size; i++) i,
          });
          expect(isSolved(p.start), isFalse);
          expect(solvable(p.start, tier.size), isTrue);
          // A board is reachable when the tile permutation's parity matches
          // the gap's distance from home.
          final gap = p.start.indexOf(0);
          final distance =
              (tier.size - 1 - gap ~/ tier.size) +
              (tier.size - 1 - gap % tier.size);
          expect(evenPermutation(p.start), distance.isEven);
          expect(
            manhattan(p.start, tier.size),
            lessThanOrEqualTo(tier.scramble),
          );
          if (tier.size == 3 && seed <= 100) {
            expect(optimal(p.start).length, lessThanOrEqualTo(tier.scramble));
          }
        }
      }
    }
  });

  test('playing an optimal solution solves each 3 by 3 board', () {
    final deck = SlidingPuzzleDeck(seed: 61, tier: SlidingPuzzleTier.standard);
    final run = SlidingPuzzleRun(deck);
    for (var round = 0; round < deck.puzzles.length; round++) {
      if (round > 0) expect(run.apply(SlidingPuzzleRun.advanceAction), isTrue);
      if (round == 0) {
        expect(run.apply(SlidingPuzzleRun.giveUpAction), isTrue);
        continue;
      }
      final taps = optimal(run.board);
      for (final cell in taps) {
        expect(run.apply(SlidingPuzzleRun.slideAction(cell)), isTrue);
      }
      expect(run.correct, isTrue);
      expect(run.moves, taps.length);
    }
    expect(run.points, 67);
  });

  test('only tiles beside the gap slide', () {
    final run = SlidingPuzzleRun(SlidingPuzzleDeck.practice());
    expect(run.canApply(SlidingPuzzleRun.slideAction(0)), isFalse);
    expect(run.apply(SlidingPuzzleRun.slideAction(8)), isTrue);
    expect(run.correct, isTrue);
  });
}
