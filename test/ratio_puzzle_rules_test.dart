import 'package:cognivia/games/math/exact_fraction.dart';
import 'package:cognivia/games/math/ratio_puzzle_rules.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test(
    '3,000 seeded decks satisfy proportion, conservation and metric scale exactly',
    () {
      for (final tier in RatioPuzzleTier.values) {
        for (var seed = 1; seed <= 1000; seed++) {
          final deck = RatioPuzzleDeck(seed: seed, tier: tier);
          final repeat = RatioPuzzleDeck(seed: seed, tier: tier);
          final required = RatioPuzzleForm.values.take(tier.forms).toSet();
          expect(deck.boards, hasLength(tier.rounds));
          expect(deck.boards.map((board) => board.form).toSet(), required);
          for (final (index, puzzle) in deck.boards.indexed) {
            final other = repeat.boards[index];
            final answer = puzzle.answers.first;
            final a = BigInt.from(puzzle.first);
            final b = BigInt.from(puzzle.second);
            final given = BigInt.from(puzzle.given);
            final conversion = BigInt.from(100);
            expect(puzzle.form, other.form);
            expect(puzzle.answers, other.answers);
            expect(answer.numerator, greaterThan(BigInt.zero));
            expect(parseRatioPuzzleAnswer(answer.toString()), answer);
            switch (puzzle.form) {
              case RatioPuzzleForm.equivalent:
                expect(a * answer.numerator, given * b * answer.denominator);
              case RatioPuzzleForm.split:
                final second = puzzle.answers.last;
                expect(
                  answer.numerator * b * second.denominator,
                  second.numerator * a * answer.denominator,
                );
                expect(
                  answer.numerator * second.denominator +
                      second.numerator * answer.denominator,
                  given * answer.denominator * second.denominator,
                );
              case RatioPuzzleForm.mapDistance:
                expect(
                  answer.numerator * conversion * a,
                  given * b * answer.denominator,
                );
              case RatioPuzzleForm.mapLength:
                expect(
                  answer.numerator * b,
                  given * conversion * a * answer.denominator,
                );
            }
          }
        }
      }
    },
  );

  test(
    'reduction is exact and a zero denominator or incomplete fraction cannot be graded',
    () {
      final run = RatioPuzzleRun(const RatioPuzzleDeck.practice());
      expect(parseRatioPuzzleAnswer('30/4'), ExactFraction(15, 2));
      for (final invalid in ['', '7/', '7/0', '0', '4/5/2', '-1']) {
        expect(parseRatioPuzzleAnswer(invalid), isNull);
      }
      for (final action in ['3', '0', RatioPuzzleRun.slashAction, '0']) {
        expect(run.apply(action), isTrue);
      }
      expect(run.apply(RatioPuzzleRun.checkAction), isFalse);
      expect(run.apply(RatioPuzzleRun.eraseAction), isTrue);
      expect(run.apply('4'), isTrue);
      expect(run.apply(RatioPuzzleRun.checkAction), isTrue);
      expect(run.correct, isTrue);
      expect(run.apply(RatioPuzzleRun.advanceAction), isTrue);
      for (final action in [
        '6',
        RatioPuzzleRun.selectAction(1),
        '3',
        RatioPuzzleRun.checkAction,
      ]) {
        expect(run.apply(action), isTrue);
      }
      expect(run.correct, isFalse);
      expect(run.hits, 1);
      expect(run.correctParts, 2);
      expect(run.gradedParts, 3);
      expect(run.points, 50);
    },
  );
}
