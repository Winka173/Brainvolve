import 'package:cognivia/games/math/quick_addition_rules.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  int carries(int a, int b, int width) {
    var carry = 0;
    var count = 0;
    for (var place = 0; place < width; place++) {
      final digitTotal = (a % 10) + (b % 10) + carry;
      carry = digitTotal ~/ 10;
      count += carry;
      a ~/= 10;
      b ~/= 10;
    }
    return count;
  }

  test(
    'three tiers generate reproducible, distinct, solvable integer problems',
    () {
      for (final tier in AdditionTier.values) {
        for (var seed = 1; seed <= 1000; seed++) {
          final questions = AdditionDeck.generate(
            seed: seed,
            tier: tier,
          ).questions;
          expect(
            AdditionDeck.generate(seed: seed, tier: tier).questions,
            questions,
          );
          expect(questions.length, tier.rounds);
          final observed = <int, int>{};
          final seen = <(int, int)>{};
          for (final item in questions) {
            final (first, second) = (item.first, item.second);
            expect(first.toString().length, tier.digits);
            expect(second.toString().length, tier.digits);
            expect(first, greaterThan(0));
            expect(second, greaterThan(0));
            expect(first + second, item.answer);
            final count = carries(first, second, tier.digits);
            expect(item.carries, count);
            observed.update(
              count,
              (previous) => previous + 1,
              ifAbsent: () => 1,
            );
            expect(
              seen.add(first <= second ? (first, second) : (second, first)),
              isTrue,
            );
          }
          expect(observed, tier.carryDistribution);
        }
      }
    },
  );

  test(
    'round rejects ambiguous input without advancing and reports a distinct skip',
    () {
      final run = AdditionRun(
        AdditionDeck.generate(seed: 85, tier: AdditionTier.starter),
      );
      for (final invalid in [
        'na',
        '10.0',
        '-4',
        '1x',
        '',
        '44444',
        '1 2',
        '+6',
      ]) {
        expect(() => run.answer(invalid), throwsFormatException);
        expect(run.answered, 0);
      }
      final expected = run.question.answer;
      expect(run.answer('  $expected ').correct, isTrue);
      final skipped = run.skip();
      expect(skipped.response, isNull);
      expect(skipped.correct, isFalse);
      expect(run.answer('0').correct, isFalse);
      while (!run.complete) {
        run.answer(run.question.answer.toString());
      }
      expect(run.correct, 10);
      expect(run.skipped, 1);
      expect(run.points, 83);
      expect(run.skip, throwsStateError);
      expect(
        () => AdditionDeck.generate(seed: 0, tier: AdditionTier.starter),
        throwsRangeError,
      );
    },
  );
}
