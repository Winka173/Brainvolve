import 'dart:collection';

import 'package:cognivia/games/problem_solving/sokoban_rules.dart';
import 'package:flutter_test/flutter_test.dart';

/// Independent breadth-first search over single steps; returns the moves.
List<Move>? solveSteps(SokobanLevel level) {
  String key(int player, Set<int> boxes) =>
      '$player|${(boxes.toList()..sort()).join(',')}';
  final start = (level.player, level.boxes);
  final parent = <String, (String, Move)?>{
    key(level.player, level.boxes): null,
  };
  final queue = Queue.of([start]);
  while (queue.isNotEmpty) {
    final (player, boxes) = queue.removeFirst();
    final here = key(player, boxes);
    if (boxes.every(level.goals.contains)) {
      final moves = <Move>[];
      var at = here;
      while (parent[at] != null) {
        final (prev, move) = parent[at]!;
        moves.add(move);
        at = prev;
      }
      return moves.reversed.toList();
    }
    for (final move in Move.values) {
      final ahead = level.step(player, move);
      if (level.walls.contains(ahead)) continue;
      var next = boxes;
      if (boxes.contains(ahead)) {
        final beyond = level.step(ahead, move);
        if (level.walls.contains(beyond) || boxes.contains(beyond)) continue;
        next = {...boxes}
          ..remove(ahead)
          ..add(beyond);
      }
      final k = key(ahead, next);
      if (!parent.containsKey(k)) {
        parent[k] = (here, move);
        queue.add((ahead, next));
      }
    }
  }
  return null;
}

void main() {
  test('1,600 seeded decks are solvable and need enough pushes', () {
    for (final tier in SokobanTier.values) {
      final count = switch (tier) {
        SokobanTier.starter => 1000,
        SokobanTier.standard => 500,
        SokobanTier.advanced => 100,
      };
      for (var seed = 1; seed <= count; seed++) {
        final deck = SokobanDeck(seed: seed * 241, tier: tier);
        final repeat = seed <= 50
            ? SokobanDeck(seed: seed * 241, tier: tier)
            : deck;
        expect(deck.levels, hasLength(tier.rounds));
        for (final (index, level) in deck.levels.indexed) {
          expect(level.boxes, repeat.levels[index].boxes);
          expect(level.boxes, hasLength(tier.boxes));
          expect(level.goals, hasLength(tier.boxes));
          expect(level.boxes.intersection(level.goals), isEmpty);
          expect(level.walls.contains(level.player), isFalse);
          final pushes = level.solvePushes();
          expect(pushes, greaterThanOrEqualTo(tier.minPushes));
          if (seed <= (tier == SokobanTier.advanced ? 10 : 50)) {
            final moves = solveSteps(level);
            expect(moves, isNotNull);
            expect(moves!.length, greaterThanOrEqualTo(pushes!));
          }
        }
      }
    }
  });

  test('replaying an independent solution solves every advanced level', () {
    final deck = SokobanDeck(seed: 61, tier: SokobanTier.advanced);
    final run = SokobanRun(deck);
    for (var round = 0; round < deck.levels.length; round++) {
      if (round > 0) expect(run.apply(SokobanRun.advanceAction), isTrue);
      if (round == 0) {
        expect(run.apply(SokobanRun.giveUpAction), isTrue);
        expect(run.correct, isFalse);
        continue;
      }
      final moves = solveSteps(run.level)!;
      for (final move in moves) {
        expect(run.apply(SokobanRun.moveAction(move)), isTrue);
      }
      expect(run.reviewing, isTrue);
      expect(run.correct, isTrue);
      expect(run.moves, moves.length);
    }
    expect(run.points, 75);
  });

  test('walls stop moves, boxes are pushed, and undo restores', () {
    final run = SokobanRun(SokobanDeck.practice());
    expect(run.canApply(SokobanRun.moveAction(Move.up)), isFalse);
    expect(run.apply(SokobanRun.moveAction(Move.down)), isTrue);
    expect(run.apply(SokobanRun.undoAction), isTrue);
    expect(run.player, 6);
    expect(run.apply(SokobanRun.moveAction(Move.right)), isTrue);
    expect(run.boxes, {8});
    expect(run.correct, isTrue);
  });
}
