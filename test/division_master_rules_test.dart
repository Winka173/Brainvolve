import 'package:cognivia/games/math/division_master_rules.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test(
    '3,000 decks have unique positive divisors and exact Euclidean pairs',
    () {
      for (final tier in DivisionMasterTier.values) {
        final variants = <String>{};
        for (var seed = 1; seed <= 1000; seed++) {
          final deck = DivisionMasterDeck(seed: seed, tier: tier);
          final copy = DivisionMasterDeck(seed: seed, tier: tier);
          final expressions = <(int, int)>{};
          var zeroQuotients = 0;
          var nonzeroRemainders = 0;
          expect(deck.questions.length, tier.rounds);
          for (final (index, question) in deck.questions.indexed) {
            final dividend = question.dividend;
            final divisor = question.divisor;
            final other = copy.questions[index];
            expect(question.requestsRemainder, tier.requestsRemainders);
            expect(dividend, greaterThan(0));
            expect(
              divisor,
              inInclusiveRange(tier.minimumDivisor, tier.maximumDivisor),
            );
            expect((dividend, divisor), (other.dividend, other.divisor));
            expect(expressions.add((dividend, divisor)), isTrue);
            final quotient = List.generate(
              tier.maximumQuotient + 1,
              (value) => value,
            ).lastWhere((value) => value * divisor <= dividend);
            final remainder = dividend - quotient * divisor;
            expect(question.quotient, quotient);
            expect(question.remainder, remainder);
            expect(remainder, inInclusiveRange(0, divisor - 1));
            if (quotient == 0) zeroQuotients++;
            if (remainder != 0) nonzeroRemainders++;
          }
          expect(zeroQuotients, tier == DivisionMasterTier.advanced ? 1 : 0);
          expect(nonzeroRemainders, tier.nonzeroRemainders);
          variants.add(expressions.join('/'));
        }
        expect(variants.length, greaterThan(900));
      }
    },
  );

  test(
    'quotient and remainder drafts, numeric bounds, zero and exact scoring',
    () {
      final run = DivisionMasterRun(const DivisionMasterDeck.practice());
      const remainder = DivisionMasterRun.remainderAction;
      const quotient = DivisionMasterRun.quotientAction;
      const erase = DivisionMasterRun.eraseAction;
      const check = DivisionMasterRun.checkAction;
      const skip = DivisionMasterRun.skipAction;
      const next = DivisionMasterRun.advanceAction;
      expect(run.apply(next), isFalse);
      expect(run.apply(remainder), isFalse);
      expect(run.apply(check), isFalse);
      expect(run.apply('6'), isTrue);
      expect(run.apply(check), isTrue);
      expect(run.correct, isTrue);
      expect(run.apply(next), isTrue);
      expect(run.apply('0'), isTrue);
      expect(run.apply('1'), isFalse);
      expect(run.apply(erase), isTrue);
      expect(run.apply('6'), isTrue);
      expect(run.apply(check), isFalse);
      expect(run.apply(remainder), isTrue);
      expect(run.apply('7'), isTrue);
      expect(run.apply('9'), isTrue);
      expect(run.apply('5'), isFalse);
      expect(run.apply(quotient), isTrue);
      expect(run.quotientDraft, '6');
      expect(run.remainderDraft, '79');
      expect(run.apply(check), isTrue);
      expect(run.correct, isFalse);
      expect(run.apply(next), isTrue);
      expect(run.apply('0'), isTrue);
      expect(run.apply(remainder), isTrue);
      expect(run.apply('4'), isTrue);
      expect(run.apply(check), isTrue);
      expect(run.apply(skip), isFalse);
      expect(run.complete, isTrue);
      expect(
        (run.wins, run.quotientsRight, run.remaindersRight, run.points),
        (2, 3, 1, 67),
      );
    },
  );
}
