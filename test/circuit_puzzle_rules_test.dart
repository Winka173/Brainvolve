import 'package:cognivia/games/problem_solving/circuit_puzzle_rules.dart';
import 'package:flutter_test/flutter_test.dart';

/// Evaluates the circuit with integers instead of the run's booleans.
List<int> simulate(Circuit c, int mask) {
  final values = <int>[];
  int read(Wire w) => w.gate ? values[w.index] : (mask >> w.index) & 1;
  for (final g in c.gates) {
    final a = read(g.inputs.first);
    values.add(switch (g.kind) {
      GateKind.not => 1 - a,
      GateKind.and => a * read(g.inputs[1]),
      GateKind.or => a | read(g.inputs[1]),
      GateKind.xor => a ^ read(g.inputs[1]),
    });
  }
  return [for (final l in c.lamps) read(l)];
}

bool fits(Circuit c, int mask) {
  final lit = simulate(c, mask);
  return [
    for (var i = 0; i < lit.length; i++) (lit[i] == 1) == c.targets[i],
  ].every((ok) => ok);
}

void main() {
  test('3,000 seeded decks have a setting that lights every lamp right', () {
    for (final tier in CircuitPuzzleTier.values) {
      for (var seed = 1; seed <= 1000; seed++) {
        final deck = CircuitPuzzleDeck(seed: seed * 223, tier: tier);
        final repeat = CircuitPuzzleDeck(seed: seed * 223, tier: tier);
        expect(deck.circuits, hasLength(tier.rounds));
        for (final (index, c) in deck.circuits.indexed) {
          expect(c.targets, repeat.circuits[index].targets);
          expect(c.gates, hasLength(tier.gates));
          expect(c.lamps, hasLength(tier.lamps));
          for (final (g, gate) in c.gates.indexed) {
            for (final w in gate.inputs) {
              if (w.gate) expect(w.index, lessThan(g));
            }
          }
          final total = 1 << tier.switches;
          final good = [
            for (var m = 0; m < total; m++)
              if (fits(c, m)) m,
          ];
          expect(good, isNotEmpty);
          expect(good.contains(0), isFalse);
          if (tier != CircuitPuzzleTier.starter) {
            expect(good.contains(total - 1), isFalse);
            expect(good.length * 2, lessThanOrEqualTo(total));
          }
          for (var m = 0; m < total; m++) {
            final on = [
              for (var i = 0; i < tier.switches; i++) m >> i & 1 == 1,
            ];
            expect(c.meets(on), fits(c, m));
          }
        }
      }
    }
  });

  test('flipping switches to a solution is graded right', () {
    final deck = CircuitPuzzleDeck(seed: 61, tier: CircuitPuzzleTier.advanced);
    final run = CircuitPuzzleRun(deck);
    for (var round = 0; round < deck.circuits.length; round++) {
      if (round > 0) {
        expect(run.apply(CircuitPuzzleRun.advanceAction), isTrue);
      }
      final total = 1 << run.circuit.switches;
      final mask = round == 0
          ? [
              for (var m = 0; m < total; m++)
                if (!fits(run.circuit, m)) m,
            ].last
          : [
              for (var m = 0; m < total; m++)
                if (fits(run.circuit, m)) m,
            ].first;
      for (var s = 0; s < run.circuit.switches; s++) {
        if (mask >> s & 1 == 1) {
          expect(run.apply(CircuitPuzzleRun.switchAction(s)), isTrue);
        }
      }
      expect(run.apply(CircuitPuzzleRun.checkAction), isTrue);
      expect(run.correct, round != 0);
    }
    expect(run.points, 83);
  });

  test('the practice AND gate needs both switches', () {
    final run = CircuitPuzzleRun(CircuitPuzzleDeck.practice());
    run.apply(CircuitPuzzleRun.switchAction(0));
    expect(run.lit, [false]);
    run.apply(CircuitPuzzleRun.switchAction(1));
    expect(run.lit, [true]);
    expect(run.apply(CircuitPuzzleRun.checkAction), isTrue);
    expect(run.correct, isTrue);
  });
}
