import 'package:cognivia/games/math/quick_subtraction_rules.dart';
import 'package:flutter_test/flutter_test.dart';

int _borrows(int larger, int smaller) {
  var count = 0;
  var needed = 0;
  while (larger > 0) {
    needed = larger % 10 - needed < smaller % 10 ? 1 : 0;
    count += needed;
    smaller ~/= 10;
    larger ~/= 10;
  }
  return count;
}

void main() {
  test(
    '3,000 decks have exact differences, unique questions and graduated borrowing',
    () {
      for (final tier in SubtractionTier.values) {
        final signs = <bool>{};
        final borrowing = <int>{};
        for (var seed = 1; seed <= 1000; seed++) {
          final deck = SubtractionDeck(seed: seed, tier: tier);
          final again = SubtractionDeck(seed: seed, tier: tier);
          final unique = <(int, int)>{};
          expect(deck.puzzles, hasLength(tier.rounds));
          for (final (i, puzzle) in deck.puzzles.indexed) {
            expect(again.puzzles[i].toString(), puzzle.toString());
            expect(unique.add((puzzle.left, puzzle.right)), isTrue);
            expect(puzzle.answer, puzzle.left - puzzle.right);
            expect(puzzle.choices.toSet(), hasLength(4));
            expect(puzzle.choices[puzzle.answerIndex], puzzle.answer);
            final positive = puzzle.left >= puzzle.right;
            final expected = positive
                ? _borrows(puzzle.left, puzzle.right)
                : _borrows(puzzle.right, puzzle.left);
            expect(puzzle.borrows, expected);
            signs.add(positive);
            borrowing.add(expected);
          }
          expect(
            deck.puzzles.where((q) => q.answer < 0).length,
            tier.negativeQuestions,
          );
          expect(
            deck.puzzles.where((q) => q.borrows > 0).length,
            tier.borrowQuestions,
          );
        }
        expect(signs, tier.negativeQuestions == 0 ? {true} : {true, false});
        expect(
          borrowing,
          tier == SubtractionTier.starter ? {0} : containsAll({0, 1}),
        );
      }
    },
  );
}
