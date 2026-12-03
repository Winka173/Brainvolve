import 'package:cognivia/games/math/equation_builder_rules.dart'
    show EquationOperator;
import 'package:cognivia/games/math/estimation_rules.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('3,000 decks have one nearest estimate with exact division', () {
    for (final tier in EstimationTier.values) {
      var midpoints = 0;
      for (var seed = 1; seed <= 1000; seed++) {
        final deck = EstimationDeck(seed: seed, tier: tier);
        final copy = EstimationDeck(seed: seed, tier: tier);
        final observed = <EquationOperator>{};
        expect(deck.questions.length, tier.rounds);
        for (final (index, question) in deck.questions.indexed) {
          final (a, b) = (question.left, question.right);
          final duplicate = copy.questions[index];
          expect(
            (a, b, question.operation),
            (duplicate.left, duplicate.right, duplicate.operation),
          );
          expect(question.options, duplicate.options);
          expect(question.options.length, tier.choices);
          expect(question.options.toSet().length, tier.choices);
          expect(
            question.options.every(
              (item) => item > 0 && item % question.unit == 0,
            ),
            isTrue,
          );
          observed.add(question.operation);
          final op = question.operation;
          final n = switch (op) {
            EquationOperator.add => a + b,
            EquationOperator.subtract => a - b,
            EquationOperator.multiply => a * b,
            EquationOperator.divide => a,
          };
          final d = op == EquationOperator.divide ? b : 1;
          expect(d, greaterThan(0));
          final distances = question.options
              .map((item) => (item * d - n).abs())
              .toList();
          final best = ([...distances]..sort()).first;
          expect(distances.where((value) => value == best).length, 1);
          expect(question.answerIndex, distances.indexOf(best));
          expect(best * 2, lessThanOrEqualTo(d * question.unit));
          expect(
            question.exact.numerator * BigInt.from(d),
            question.exact.denominator * BigInt.from(n),
          );
          if (best * 2 == d * question.unit) midpoints++;
        }
        expect(observed.length, tier.operations);
      }
      expect(midpoints, greaterThan(0));
    }
  });

  test('requires an actual option, then retains its graded selection', () {
    final run = EstimationRun(EstimationDeck.practice());
    expect(run.question.exact.toString(), '712');
    expect(run.question.options[run.question.answerIndex], 700);
    expect(run.apply('02'), isFalse);
    expect(run.apply('2'), isTrue);
    expect(run.correct, isTrue);
    expect(run.apply('1'), isFalse);
    expect(run.apply(EstimationRun.advanceAction), isTrue);
    expect(run.question.exact.toString(), '4183');
    expect(run.question.options[run.question.answerIndex], 4200);
    expect(run.apply('0'), isTrue);
    expect(run.correct, isFalse);
    expect(run.complete, isTrue);
    expect(run.points, 50);
    expect(run.apply(EstimationRun.advanceAction), isFalse);
  });
}
