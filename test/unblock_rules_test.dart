import 'dart:collection';

import 'package:cognivia/games/problem_solving/unblock_rules.dart';
import 'package:flutter_test/flutter_test.dart';

/// Independent breadth-first search over whole-board strings; returns the
/// slides as (block, direction) pairs.
List<(int, int)>? solve(List<Block> start) {
  String draw(List<Block> blocks) {
    final grid = List.filled(36, '.');
    for (final (i, b) in blocks.indexed) {
      for (var k = 0; k < b.length; k++) {
        grid[b.across ? b.row * 6 + b.column + k : (b.row + k) * 6 + b.column] =
            String.fromCharCode(65 + i);
      }
    }
    return grid.join();
  }

  bool free(List<Block> blocks, int i, int by) {
    final b = blocks[i];
    final lead = by > 0 ? b.length : -1;
    final r = b.across ? b.row : b.row + lead;
    final c = b.across ? b.column + lead : b.column;
    if (r < 0 || c < 0 || r >= 6 || c >= 6) return false;
    return draw(blocks)[r * 6 + c] == '.';
  }

  final parent = <String, (String, List<Block>, (int, int))?>{
    draw(start): null,
  };
  final states = <String, List<Block>>{draw(start): start};
  final queue = Queue.of([start]);
  while (queue.isNotEmpty) {
    final blocks = queue.removeFirst();
    final key = draw(blocks);
    if (blocks.first.column + blocks.first.length == 6) {
      final moves = <(int, int)>[];
      var at = key;
      while (parent[at] != null) {
        final (prev, _, move) = parent[at]!;
        moves.add(move);
        at = prev;
      }
      return moves.reversed.toList();
    }
    for (var i = 0; i < blocks.length; i++) {
      for (final by in const [-1, 1]) {
        if (!free(blocks, i, by)) continue;
        final moved = [...blocks]..[i] = blocks[i].shifted(by);
        final k = draw(moved);
        if (!states.containsKey(k)) {
          states[k] = moved;
          parent[k] = (key, blocks, (i, by));
          queue.add(moved);
        }
      }
    }
  }
  return null;
}

void main() {
  test('1,600 seeded decks are solvable with the stated fewest slides', () {
    for (final tier in UnblockTier.values) {
      final count = switch (tier) {
        UnblockTier.starter => 1000,
        UnblockTier.standard => 500,
        UnblockTier.advanced => 100,
      };
      for (var seed = 1; seed <= count; seed++) {
        final deck = UnblockDeck(seed: seed * 239, tier: tier);
        expect(deck.puzzles, hasLength(tier.rounds));
        for (final puzzle in deck.puzzles) {
          final blocks = puzzle.blocks;
          expect(blocks, hasLength(tier.blockers + 1));
          expect(blocks.first.row, exitRow);
          expect(blocks.first.across, isTrue);
          final cells = [for (final b in blocks) ...b.cells];
          expect(cells.toSet(), hasLength(cells.length));
          expect(cells.every((c) => c >= 0 && c < 36), isTrue);
          for (final b in blocks.skip(1)) {
            expect(b.across && b.row == exitRow, isFalse);
          }
          final steps = shortestSteps(blocks);
          expect(steps, greaterThanOrEqualTo(tier.minSteps));
          if (seed <= 20) expect(solve(blocks)!.length, steps);
        }
      }
    }
  });

  test('playing an independent solution frees every target', () {
    final deck = UnblockDeck(seed: 61, tier: UnblockTier.advanced);
    final run = UnblockRun(deck);
    for (var round = 0; round < deck.puzzles.length; round++) {
      if (round > 0) expect(run.apply(UnblockRun.advanceAction), isTrue);
      if (round == 0) {
        expect(run.apply(UnblockRun.giveUpAction), isTrue);
        continue;
      }
      final moves = solve(run.blocks)!;
      for (final (block, by) in moves) {
        if (run.selected != block) {
          expect(run.apply(UnblockRun.selectAction(block)), isTrue);
        }
        expect(
          run.apply(by > 0 ? UnblockRun.forwardAction : UnblockRun.backAction),
          isTrue,
        );
      }
      expect(run.correct, isTrue);
      expect(run.moves, moves.length);
    }
    expect(run.points, 75);
  });

  test('blocks cannot slide through each other and undo restores', () {
    final run = UnblockRun(UnblockDeck.practice());
    expect(run.apply(UnblockRun.forwardAction), isTrue);
    expect(run.canApply(UnblockRun.forwardAction), isFalse);
    expect(run.apply(UnblockRun.undoAction), isTrue);
    expect(run.blocks.first.column, 0);
    expect(run.apply(UnblockRun.selectAction(1)), isTrue);
    expect(run.apply(UnblockRun.backAction), isTrue);
    expect(run.apply(UnblockRun.selectAction(0)), isTrue);
    for (var i = 0; i < 4; i++) {
      expect(run.apply(UnblockRun.forwardAction), isTrue);
    }
    expect(run.correct, isTrue);
  });
}
