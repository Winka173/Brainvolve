import 'dart:collection';

import 'package:cognivia/games/logic/river_crossing_rules.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('3,000 decks have distinct, reversible boards and a proven optimum', () {
    final unique = <String, int>{};
    for (final tier in RiverCrossingTier.values) {
      for (var seed = 1; seed <= 1000; seed++) {
        final deck = RiverCrossingDeck(seed: seed, tier: tier);
        expect(deck.puzzles, hasLength(tier.rounds));
        expect(
          deck.puzzles.map((puzzle) => puzzle.incompatible.join()).toSet(),
          hasLength(tier.rounds),
        );
        for (final puzzle in deck.puzzles) {
          final key = '${tier.name} ${puzzle.incompatible.join()}';
          final optimum = unique.putIfAbsent(key, () {
            final oracle = _independent(puzzle);
            expect(oracle, puzzle.shortest());
            return oracle!;
          });
          expect(optimum, tier.minimum);
        }
      }
    }
    expect(
      unique.keys.where((key) => key.startsWith('advanced')),
      hasLength(greaterThan(30)),
    );
  });

  test('rejects unsafe or oversized loads, and undo preserves effort', () {
    final run = RiverCrossingRun(RiverCrossingDeck.practice());
    expect(run.puzzle.cross(run.position, 3), isNull);
    expect(run.apply('0'), isTrue);
    expect(run.apply('2'), isFalse);
    expect(run.unsafePair, (1, 2));
    expect(run.apply('+'), isFalse);
    expect(run.position, RiverPuzzle.start);
    expect(run.effort, 0);
    for (final action in '01+u1++0+1+2++1+'.split('')) {
      expect(run.apply(action), isTrue, reason: action);
    }
    expect(run.complete, isTrue);
    expect(run.effort, 8);
    expect(run.points, 88);
    expect(run.canApply('u'), isFalse);
  });
}

int? _independent(RiverPuzzle puzzle) {
  final count = puzzle.tier.passengers;
  final all = Set<int>.from(Iterable.generate(count));
  final frontier = Queue<(Set<int>, bool, int)>()..add(({}, false, 0));
  final visited = <String>{};
  int? minimum;
  while (frontier.isNotEmpty) {
    final (arrival, atArrival, steps) = frontier.removeFirst();
    final key = '$atArrival/${arrival.toList()..sort()}';
    if (!visited.add(key)) continue;
    if (arrival.length == count && atArrival) minimum ??= steps;
    final departure = atArrival ? arrival : all.difference(arrival);
    final loads = [
      <int>{},
      for (final first in departure) {first},
      if (puzzle.tier.seats > 1)
        for (final first in departure)
          for (final second in departure.where((item) => item > first))
            {first, second},
    ];
    for (final load in loads) {
      final abandoned = departure.difference(load);
      if (puzzle.incompatible.any(
        (pair) => abandoned.containsAll([pair.$1, pair.$2]),
      )) {
        continue;
      }
      final next = atArrival ? arrival.difference(load) : arrival.union(load);
      final toMask = load.fold(0, (mask, passenger) => mask + (1 << passenger));
      final fromMask = arrival.fold(
        0,
        (mask, passenger) => mask + (1 << passenger),
      );
      final from = (arrival: fromMask, ferryAtArrival: atArrival);
      final actual = puzzle.cross(from, toMask);
      expect(actual, isNotNull);
      expect(puzzle.cross(actual!, toMask), from);
      frontier.add((next, !atArrival, steps + 1));
    }
  }
  return minimum;
}
