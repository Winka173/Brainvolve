import 'package:cognivia/games/math/financial_math_rules.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test(
    '3,000 fictional decks preserve exact formulas and round at the final cent',
    () {
      for (final tier in FinancialMathTier.values) {
        for (var seed = 1; seed <= 1000; seed++) {
          final deck = FinancialMathDeck(seed: seed, tier: tier);
          final repeat = FinancialMathDeck(seed: seed, tier: tier);
          expect(deck.questions, hasLength(tier.rounds));
          expect(
            deck.questions.map((question) => question.runtimeType).toSet(),
            hasLength(tier.forms),
          );
          var midpoint = false;
          for (final (index, question) in deck.questions.indexed) {
            final (numerator, divisor) = switch (question) {
              DiscountQuestion(:final price, :final percent) => (
                price * 100 - price * percent,
                100,
              ),
              BudgetQuestion(:final budget, :final expenses) => (
                expenses.fold(budget, (remaining, cost) => remaining - cost),
                1,
              ),
              InterestQuestion(
                :final principal,
                :final annualPercent,
                :final months,
              ) =>
                (principal * annualPercent * months, 12 * 100),
              CheckoutQuestion(:final price, :final discount, :final fee) => (
                100 * (price + fee) - price * discount,
                100,
              ),
            };
            final exact = question.exactCents;
            expect(
              exact.numerator * BigInt.from(divisor),
              exact.denominator * BigInt.from(numerator),
            );
            expect(exact, repeat.questions[index].exactCents);
            expect(question.cents, (2 * numerator + divisor) ~/ (2 * divisor));
            expect(question.cents, greaterThanOrEqualTo(0));
            midpoint = midpoint || (2 * (numerator % divisor) == divisor);
          }
          if (tier == FinancialMathTier.advanced) expect(midpoint, isTrue);
        }
      }
    },
  );

  test(
    'a half-cent rounds up and a dangling or third fractional digit is not accepted',
    () {
      final run = FinancialMathRun(FinancialMathDeck.practice());
      expect(run.question.cents, 1000);
      expect(run.apply(FinancialMathRun.decimalAction), isTrue);
      expect(run.apply(FinancialMathRun.checkAction), isFalse);
      expect(run.apply(FinancialMathRun.eraseAction), isTrue);
      expect(run.apply(FinancialMathRun.eraseAction), isTrue);
      for (final action in ['1', '0', '.', '0', '0']) {
        expect(run.apply(action), isTrue);
      }
      expect(run.apply('1'), isFalse);
      expect(run.apply(FinancialMathRun.checkAction), isTrue);
      expect(run.enteredCents, 1000);
      expect(run.correct, isTrue);
      expect(run.apply(FinancialMathRun.advanceAction), isTrue);
      expect(run.draft, isEmpty);
      expect(run.question.cents, 3700);
    },
  );
}
