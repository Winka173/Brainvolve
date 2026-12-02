import 'package:cognivia/games/math/missing_number_rules.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('3,000 decks have one missing operand in the declared signed range', () {
    const expectedForms = [4, 7, 10];
    for (final (tierIndex, tier) in MissingNumberTier.values.indexed) {
      for (var seed = 1; seed <= 1000; seed++) {
        final deck = MissingNumberDeck(seed: seed, tier: tier);
        final replicate = MissingNumberDeck(seed: seed, tier: tier);
        final forms = <MissingForm>{};
        var negatives = 0;
        expect(deck.questions.length, tier.rounds);
        for (final (index, question) in deck.questions.indexed) {
          final copy = replicate.questions[index];
          expect(
            (question.form, question.known, question.factor, question.result),
            (copy.form, copy.known, copy.factor, copy.result),
          );
          forms.add(question.form);
          final solutions = <int>[];
          for (
            var x = tier.signed ? -tier.maximum : 0;
            x <= tier.maximum;
            x++
          ) {
            if (_solves(question, x)) solutions.add(x);
          }
          expect(solutions, [question.answer]);
          if (question.answer < 0) negatives++;
          expect('?'.allMatches(question.expression('?')).length, 1);
        }
        expect(forms.length, expectedForms[tierIndex]);
        expect(negatives, tier.signed ? 6 : 0);
      }
    }
  });

  test('signed input, deletion and exact inverse results', () {
    final run = MissingNumberRun(const MissingNumberDeck.practice());
    const check = MissingNumberRun.checkAction;
    const advance = MissingNumberRun.advanceAction;
    const negative = MissingNumberRun.negativeAction;
    const erase = MissingNumberRun.eraseAction;
    expect(run.apply(check), isFalse);
    expect(run.apply(negative), isTrue);
    expect(run.draft, '−');
    expect(run.apply(erase), isTrue);
    expect(run.draft, '');
    expect(run.apply('0'), isTrue);
    expect(run.apply('7'), isFalse);
    expect(run.apply(erase), isTrue);
    expect(run.apply('7'), isTrue);
    expect(run.apply(check), isTrue);
    expect(run.correct, isTrue);
    expect(run.apply(advance), isTrue);
    expect(run.apply('6'), isTrue);
    expect(run.apply(check), isTrue);
    expect(run.correct, isTrue);
    expect(run.apply(advance), isTrue);
    expect(run.apply(negative), isTrue);
    expect(run.apply('2'), isTrue);
    expect(run.draft, '−2');
    expect(run.apply(check), isTrue);
    expect(run.complete, isTrue);
    expect(run.apply(advance), isFalse);
    expect(run.points, 100);
    expect(run.question.solved(), '(6 + (−2)) × 3');
  });
}

bool _solves(MissingNumberQuestion question, int x) {
  final a = question.known;
  final b = question.factor;
  final result = question.result;
  return switch (question.form) {
    MissingForm.firstAdd || MissingForm.secondAdd => a + x == result,
    MissingForm.firstSubtract => x - a == result,
    MissingForm.secondSubtract => a - x == result,
    MissingForm.multiply => a * x == result,
    MissingForm.dividend => a != 0 && x == result * a,
    MissingForm.divisor => x != 0 && a == result * x,
    MissingForm.groupedMultiply => (a + x) * b == result,
    MissingForm.groupedDivide => b != 0 && a + x == result * b,
    MissingForm.groupedSubtract => (a - x) * b == result,
  };
}
