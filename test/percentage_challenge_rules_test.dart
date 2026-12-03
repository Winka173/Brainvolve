import 'package:cognivia/games/math/percentage_challenge_rules.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('3,000 decks cover each tier, stay bounded, and round exactly', () {
    for (final tier in PercentageChallengeTier.values) {
      for (var seed = 1; seed <= 1000; seed++) {
        final deck = PercentageChallengeDeck(seed: seed, tier: tier);
        final copy = PercentageChallengeDeck(seed: seed, tier: tier);
        final seen = <(PercentageForm, int, int)>{};
        final forms = <PercentageForm, int>{};
        var ties = 0;
        expect(deck.questions.length, tier.rounds);
        for (final (index, question) in deck.questions.indexed) {
          final (form, amount, known) = (
            question.form,
            question.amount,
            question.known,
          );
          final duplicate = copy.questions[index];
          expect(
            (form, amount, known),
            (duplicate.form, duplicate.amount, duplicate.known),
          );
          expect(seen.add((form, amount, known)), isTrue);
          expect(amount, greaterThan(0));
          forms.update(form, (value) => value + 1, ifAbsent: () => 1);
          final (n, d) = _exact(form, amount, known);
          expect(d, greaterThan(0));
          expect(
            question.value.numerator * BigInt.from(d),
            question.value.denominator * BigInt.from(n),
          );
          expect(question.roundedHundredths, inInclusiveRange(0, 999999));
          final distance = 200 * n - 2 * d * question.roundedHundredths;
          expect(distance, inInclusiveRange(-d, d - 1));
          if (200 * n % (2 * d) == d) ties++;
        }
        expect(
          forms.keys,
          unorderedEquals(switch (tier) {
            PercentageChallengeTier.starter => const [PercentageForm.portion],
            PercentageChallengeTier.standard => PercentageForm.values.take(4),
            PercentageChallengeTier.advanced => PercentageForm.values,
          }),
        );
        expect(forms.values, everyElement(greaterThanOrEqualTo(2)));
        if (tier == PercentageChallengeTier.advanced) {
          expect(ties, greaterThan(0));
        }
      }
    }
  });

  test(
    'rounds midpoint up and accepts exact integers and decimal equivalents',
    () {
      final run = PercentageChallengeRun(
        const PercentageChallengeDeck.practice(),
      );
      expect(run.apply(PercentageChallengeRun.decimalAction), isTrue);
      expect(run.draft, '0.');
      expect(run.canApply(PercentageChallengeRun.checkAction), isFalse);
      expect(run.apply(PercentageChallengeRun.eraseAction), isTrue);
      expect(run.apply(PercentageChallengeRun.eraseAction), isTrue);
      expect(run.apply('1'), isTrue);
      expect(run.apply('8'), isTrue);
      expect(run.apply(PercentageChallengeRun.checkAction), isTrue);
      expect(run.correct, isTrue);
      expect(run.apply(PercentageChallengeRun.advanceAction), isTrue);
      for (final action in ['3', '.', '1', '3']) {
        expect(run.apply(action), isTrue);
      }
      expect(run.question.value.toString(), '25/8');
      expect(run.question.roundedHundredths, 313);
      expect(run.apply('.'), isFalse);
      expect(run.apply('0'), isFalse);
      expect(run.apply(PercentageChallengeRun.checkAction), isTrue);
      expect(run.correct, isTrue);
      expect(PercentageChallengeRun.format(313, ','), '3,13');
      expect(PercentageChallengeRun.format(9000, ','), '90');
    },
  );
}

(int, int) _exact(PercentageForm form, int amount, int known) {
  final change = amount * known;
  return switch (form) {
    PercentageForm.portion => (change, 100),
    PercentageForm.increase => (100 * amount + change, 100),
    PercentageForm.decrease => (100 * amount - change, 100),
    PercentageForm.rate => (known * 100, amount),
    PercentageForm.beforeIncrease => (100 * amount, 100 + known),
    PercentageForm.beforeDecrease => (100 * amount, 100 - known),
  };
}
