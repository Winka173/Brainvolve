import 'package:cognivia/games/logic/logic_gates_rules.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('3,000 seeded decks require exactly the advertised gate budget', () {
    for (final tier in LogicGatesTier.values) {
      final minimum = _minimumGates(tier);
      final seen = <int>{};
      for (var seed = 1; seed <= 1000; seed++) {
        final deck = LogicGatesDeck(seed: seed, tier: tier);
        final targets = deck.puzzles.map((puzzle) => puzzle.targetMask);
        expect(targets.toSet(), hasLength(tier.rounds));
        expect(
          targets,
          everyElement(
            predicate<int>((mask) {
              final dependsOnAll = Iterable.generate(tier.inputs).every(
                (column) => Iterable.generate(1 << tier.inputs).any(
                  (row) =>
                      ((mask >> row) ^ (mask >> (row ^ (1 << column)))) & 1 ==
                      1,
                ),
              );
              return dependsOnAll && minimum[mask] == tier.budget;
            }),
          ),
        );
        seen.addAll(targets);
      }
      expect(seen, hasLength(greaterThanOrEqualTo(tier.rounds)));
    }
  });

  test('accepts both NAND wirings and evaluates partial matches', () {
    for (final order in ['01', '10']) {
      final run = LogicGatesRun(const LogicGatesDeck.practice());
      for (final action in 'a${order}n2?3+'.split('')) {
        expect(run.apply(action), isTrue, reason: action);
      }
      expect(run.complete, isTrue);
      expect(run.correct, isTrue);
      expect(run.points, 100);
    }
    final wrong = LogicGatesRun(const LogicGatesDeck.practice());
    for (final action in 'o01?2+'.split('')) {
      expect(wrong.apply(action), isTrue, reason: action);
    }
    expect(wrong.rowMatches, 2);
    expect(wrong.correct, isFalse);
    expect(wrong.points, 50);
  });

  test('wires only existing signals and undo clears a removed output', () {
    final run = LogicGatesRun(const LogicGatesDeck.practice());
    expect(run.apply('+'), isFalse);
    expect(run.apply('x'), isFalse);
    expect(run.apply('a'), isTrue);
    expect(run.apply('2'), isFalse);
    expect(run.apply('0'), isTrue);
    expect(run.first, 0);
    expect(run.apply('c'), isTrue);
    expect(run.gates, isEmpty);
    expect(run.first, isNull);
    for (final action in 'a01n2?3'.split('')) {
      expect(run.apply(action), isTrue, reason: action);
    }
    expect(run.canApply('n'), isFalse);
    expect(run.apply('u'), isTrue);
    expect(run.output, isNull);
    expect(run.canApply('+'), isFalse);
    expect(run.gates, hasLength(1));
  });
}

Map<int, int> _minimumGates(LogicGatesTier tier) {
  final rowCount = 1 << tier.inputs;
  final limit = (1 << rowCount) - 1;
  final initial = [
    for (var input = 0; input < tier.inputs; input++)
      Iterable.generate(rowCount).fold(
        0,
        (mask, index) => mask | (((index ~/ (1 << input)) % 2) << index),
      ),
  ];
  final minimum = {for (final input in initial) input: 0};
  var frontier = [initial];
  for (var steps = 1; steps <= tier.budget; steps++) {
    final next = <String, List<int>>{};
    for (final signals in frontier) {
      final candidates = {
        for (final first in signals) first ^ limit,
        for (final first in signals)
          for (final second in signals) ...[
            first & second,
            first | second,
            if (tier == LogicGatesTier.advanced) first ^ second,
          ],
      };
      for (final candidate in candidates.difference(signals.toSet())) {
        minimum.putIfAbsent(candidate, () => steps);
        if (steps < tier.budget) {
          final state = [...signals, candidate]..sort();
          next[state.join(',')] = state;
        }
      }
    }
    frontier = next.values.toList();
  }
  return minimum;
}
