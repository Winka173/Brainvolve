import 'package:cognivia/games/math/arithmetic_path_rules.dart';
import 'package:cognivia/games/math/equation_builder_rules.dart';
import 'package:cognivia/games/math/exact_fraction.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test(
    '3,000 decks have a feasible orthogonal route with independent exact arithmetic',
    () {
      for (final tier in ArithmeticPathTier.values) {
        var observedFraction = false;
        for (var seed = 1; seed <= 1000; seed++) {
          final deck = ArithmeticPathDeck(seed: seed, tier: tier);
          final repeat = ArithmeticPathDeck(seed: seed, tier: tier);
          expect(deck.panels, hasLength(tier.rounds));
          for (final (index, panel) in deck.panels.indexed) {
            expect(panel.cells, hasLength(tier.size * tier.size));
            expect(panel.witness, repeat.panels[index].witness);
            expect(panel.total, repeat.panels[index].total);
            expect(panel.witness.toSet(), hasLength(tier.moves + 1));
            expect(panel.start + panel.goal, tier.size * tier.size - 1);
            expect(panel.cells[panel.start], isNull);
            var numerator = BigInt.from(panel.opening);
            var denominator = BigInt.one;
            final kinds = <EquationOperator>{};
            for (var step = 1; step < panel.witness.length; step++) {
              final from = panel.witness[step - 1];
              final to = panel.witness[step];
              final direction =
                  (from ~/ tier.size - to ~/ tier.size).abs() +
                  (from % tier.size - to % tier.size).abs();
              expect(direction, 1);
              final next = panel.cells[to]!;
              kinds.add(next.operation);
              final amount = BigInt.from(next.amount);
              switch (next.operation) {
                case EquationOperator.add:
                  numerator += amount * denominator;
                case EquationOperator.subtract:
                  numerator -= amount * denominator;
                case EquationOperator.multiply:
                  numerator *= amount;
                case EquationOperator.divide:
                  denominator *= amount;
              }
            }
            expect(
              kinds,
              EquationOperator.values.take(tier.operations).toSet(),
            );
            expect(
              panel.total.numerator * denominator,
              numerator * panel.total.denominator,
            );
            observedFraction =
                observedFraction || panel.total.denominator != BigInt.one;
          }
        }
        expect(observedFraction, tier == ArithmeticPathTier.advanced);
      }
    },
  );

  test(
    'rejects diagonal and repeated cells and restores the exact accumulator on undo',
    () {
      final run = ArithmeticPathRun(ArithmeticPathDeck.practice());
      expect(run.apply(ArithmeticPathRun.cellAction(5)), isFalse);
      expect(run.apply(ArithmeticPathRun.checkAction), isFalse);
      expect(run.apply(ArithmeticPathRun.cellAction(1)), isTrue);
      expect(run.value, ExactFraction(10));
      expect(run.apply(ArithmeticPathRun.cellAction(0)), isFalse);
      expect(run.apply(ArithmeticPathRun.undoAction), isTrue);
      expect(run.value, ExactFraction(8));
      for (final cell in run.panel.witness.skip(1)) {
        expect(run.apply(ArithmeticPathRun.cellAction(cell)), isTrue);
      }
      expect(run.apply(ArithmeticPathRun.checkAction), isTrue);
      expect(run.correct, isTrue);
      expect(run.points, 100);
      expect(run.apply(ArithmeticPathRun.undoAction), isFalse);
    },
  );
}
