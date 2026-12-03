import 'package:cognivia/games/math/equation_builder_rules.dart'
    show EquationOperator;
import 'package:cognivia/games/math/mental_arithmetic_rules.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test(
    '3,000 decks keep each full chain exact, varied, and within its entry range',
    () {
      for (final tier in MentalArithmeticTier.values) {
        for (var seed = 1; seed <= 1000; seed++) {
          final deck = MentalArithmeticDeck(seed: seed, tier: tier);
          final duplicate = MentalArithmeticDeck(seed: seed, tier: tier);
          var negative = 0;
          expect(deck.chains.length, tier.rounds);
          for (final (index, chain) in deck.chains.indexed) {
            expect(chain.opening.abs(), inInclusiveRange(1, tier.maxOpening));
            expect(chain.opening, duplicate.chains[index].opening);
            expect(chain.steps, duplicate.chains[index].steps);
            expect(chain.steps.length, tier.steps);
            final values = <int>[];
            var total = chain.opening;
            for (final step in chain.steps) {
              final operand = step.operand;
              expect(operand, greaterThan(0));
              switch (step.operation) {
                case EquationOperator.add:
                  total += operand;
                case EquationOperator.subtract:
                  total -= operand;
                case EquationOperator.multiply:
                  total = List.filled(
                    operand,
                    total,
                  ).fold(0, (sum, value) => sum + value);
                case EquationOperator.divide:
                  expect(total.remainder(operand), 0);
                  total = (total / operand).toInt();
              }
              expect(total.abs(), lessThanOrEqualTo(9999));
              values.add(total);
            }
            expect(chain.totals, values);
            expect(chain.answer, total);
            final operations = chain.steps
                .map((step) => step.operation)
                .toSet();
            expect(
              operations.contains(EquationOperator.divide),
              tier != MentalArithmeticTier.starter,
            );
            expect(
              operations.length,
              tier == MentalArithmeticTier.starter ? 3 : 4,
            );
            if (total < 0) negative++;
          }
          expect(negative, tier == MentalArithmeticTier.advanced ? 5 : 0);
        }
      }
    },
  );

  test(
    'opening, cues, entry and review are separate and signed answers are exact',
    () {
      final run = MentalArithmeticRun(MentalArithmeticDeck.practice());
      const next = MentalArithmeticRun.nextCueAction;
      const check = MentalArithmeticRun.checkAction;
      expect(run.phase, MentalArithmeticPhase.ready);
      expect(run.apply('7'), isFalse);
      for (var index = 0; index < 3; index++) {
        expect(run.apply(next), isTrue);
        expect(run.phase, MentalArithmeticPhase.cue);
        expect(run.index, index);
        expect(run.apply(check), isFalse);
      }
      expect(run.apply(next), isTrue);
      expect(run.phase, MentalArithmeticPhase.answer);
      expect(run.apply(next), isFalse);
      for (final action in ['1', '8', check]) {
        expect(run.apply(action), isTrue);
      }
      expect(run.correct, isTrue);
      expect(run.apply(MentalArithmeticRun.advanceAction), isTrue);
      for (var index = 0; index < 4; index++) {
        expect(run.apply(next), isTrue);
      }
      for (final action in [
        MentalArithmeticRun.negativeAction,
        '1',
        '3',
        check,
      ]) {
        expect(run.apply(action), isTrue);
      }
      expect(run.submitted, -13);
      expect(run.complete, isTrue);
      expect(run.points, 100);
      expect(run.apply(check), isFalse);
    },
  );
}
