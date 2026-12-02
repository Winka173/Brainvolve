import 'package:cognivia/games/math/equation_builder_rules.dart'
    show EquationOperator;
import 'package:cognivia/games/math/math_sprint_rules.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test(
    '3,000 decks use balanced mixed operations without repeating problems',
    () {
      for (final tier in MathSprintTier.values) {
        for (var seed = 1; seed <= 1000; seed++) {
          final deck = MathSprintDeck(seed: seed, tier: tier);
          final duplicate = MathSprintDeck(seed: seed, tier: tier);
          expect(deck.blocks.length, tier.blocks);
          for (final (index, block) in deck.blocks.indexed) {
            final operationCounts = <EquationOperator, int>{};
            final problems = <(EquationOperator, int, int)>{};
            expect(block.length, tier.cues);
            for (final (position, cue) in block.indexed) {
              final other = duplicate.blocks[index][position];
              expect(
                (cue.operation, cue.left, cue.right, cue.windowMs),
                (other.operation, other.left, other.right, other.windowMs),
              );
              final commutative =
                  cue.operation == EquationOperator.add ||
                  cue.operation == EquationOperator.multiply;
              final swap = commutative && cue.left < cue.right;
              expect(
                problems.add((
                  cue.operation,
                  swap ? cue.right : cue.left,
                  swap ? cue.left : cue.right,
                )),
                isTrue,
              );
              operationCounts.update(
                cue.operation,
                (count) => count + 1,
                ifAbsent: () => 1,
              );
              switch (cue.operation) {
                case EquationOperator.add:
                  expect(cue.answer - cue.right, cue.left);
                case EquationOperator.subtract:
                  expect(cue.answer + cue.right, cue.left);
                case EquationOperator.multiply:
                  expect(
                    cue.answer,
                    List.filled(cue.left, cue.right).reduce((a, b) => a + b),
                  );
                case EquationOperator.divide:
                  expect(cue.right, greaterThan(0));
                  expect(cue.answer * cue.right, cue.left);
              }
              expect(cue.answer, inInclusiveRange(0, 324));
              expect(cue.windowMs, tier.windowMs);
            }
            expect(operationCounts.keys.toSet(), tier.operations.toSet());
            expect(
              operationCounts.values,
              everyElement(tier.cues ~/ tier.operations.length),
            );
          }
        }
      }
    },
  );

  test(
    'a continuous timed block advances automatically after answer or timeout',
    () {
      final run = MathSprintRun(
        const MathSprintDeck.practice(),
        MathSprintMode.timed,
      );
      const show = MathSprintRun.showAction;
      const expire = MathSprintRun.expireAction;
      const submit = MathSprintRun.submitAction;
      expect(run.applyAt('1', 0), isFalse);
      expect(run.applyAt(show, 50), isTrue);
      expect(run.applyAt(expire, 6249), isFalse);
      expect(run.applyAt('1', 90), isTrue);
      expect(run.applyAt('1', 6249), isTrue);
      expect(run.applyAt(submit, 6249), isTrue);
      expect(run.index, 1);
      expect(run.applyAt('0', 6300), isTrue);
      expect(run.applyAt('9', 6400), isFalse);
      expect(run.applyAt(submit, 6400), isTrue);
      expect(run.index, 2);
      expect(run.applyAt('7', 12599), isTrue);
      expect(run.applyAt(submit, 12600), isFalse);
      expect(run.applyAt(expire, 12600), isTrue);
      expect(run.review, [
        (answer: 11, correct: 11, timedOut: false),
        (answer: 0, correct: 13, timedOut: false),
        (answer: null, correct: 7, timedOut: true),
      ]);
      expect(run.complete, isTrue);
      expect(
        (run.correctCount, run.wrong, run.timeouts, run.points),
        (1, 1, 1, 33),
      );
    },
  );
}
