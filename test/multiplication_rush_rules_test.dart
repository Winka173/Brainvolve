import 'package:cognivia/games/math/multiplication_rush_rules.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test(
    '3,000 decks preserve exact products and never repeat a factor pair',
    () {
      for (final tier in MultiplicationTier.values) {
        for (var seed = 1; seed <= 1000; seed++) {
          final deck = MultiplicationDeck(seed: seed, tier: tier);
          final replay = MultiplicationDeck(seed: seed, tier: tier);
          expect(deck.questions, hasLength(tier.rounds));
          final seen = <(int, int)>{};
          for (final (round, question) in deck.questions.indexed) {
            final ordered = question.left <= question.right
                ? (question.left, question.right)
                : (question.right, question.left);
            expect(seen.add(ordered), isTrue);
            expect(question.left, inInclusiveRange(2, tier.maximumFactor));
            expect(question.right, inInclusiveRange(2, tier.maximumFactor));
            expect(
              question.answer,
              List.filled(
                question.left,
                question.right,
              ).reduce((a, b) => a + b),
            );
            expect(
              (question.left, question.right),
              (replay.questions[round].left, replay.questions[round].right),
            );
          }
        }
      }
    },
  );

  test(
    'miss, skip and correct input preserve a replayable accuracy and streak',
    () {
      final run = MultiplicationRun(
        MultiplicationDeck(seed: 77, tier: MultiplicationTier.starter),
      );
      expect(run.apply(' 01'), isFalse);
      expect(run.apply('=01'), isFalse);
      expect(run.apply('=10000'), isFalse);
      expect(run.apply('=${run.question.answer}'), isTrue);
      expect(run.streak, 1);
      expect(run.apply(MultiplicationRun.advanceAction), isTrue);
      expect(run.apply('=${run.question.answer}'), isTrue);
      expect(run.bestStreak, 2);
      expect(run.apply(MultiplicationRun.advanceAction), isTrue);
      expect(run.apply(MultiplicationRun.skipAction), isTrue);
      expect(run.skipped, 1);
      expect(run.streak, 0);
      expect(run.bestStreak, 2);
      expect(run.apply(MultiplicationRun.advanceAction), isTrue);
      expect(run.apply('=1'), isTrue);
      expect(run.misses, 1);
    },
  );
}
