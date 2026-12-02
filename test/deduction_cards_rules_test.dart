import 'package:cognivia/games/logic/deduction_cards_rules.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('3,000 decks eliminate the stated counts and leave one target', () {
    for (final tier in DeductionCardsTier.values) {
      for (var seed = 1; seed <= 1000; seed++) {
        final deck = DeductionCardsDeck(seed: seed, tier: tier);
        expect(deck.puzzles, hasLength(tier.rounds));
        for (final puzzle in deck.puzzles) {
          expect(puzzle.cards.toSet(), hasLength(tier.cards));
          expect(puzzle.clues, hasLength(tier.eliminations.length));
          var active = puzzle.cards;
          for (final (index, clue) in puzzle.clues.indexed) {
            final filtered = active
                .where((card) => _qualifies(clue, card))
                .toList();
            expect(active.length - filtered.length, tier.eliminations[index]);
            expect(filtered, contains(puzzle.target));
            active = filtered;
          }
          expect(active, [puzzle.target]);
        }
      }
    }
  });

  test(
    'an incorrect selection grades before the actual candidates advance',
    () {
      final run = DeductionCardsRun(const DeductionCardsDeck.practice());
      expect(run.apply(DeductionCardsRun.gradeAction), isFalse);
      expect(run.apply('0'), isTrue);
      expect(run.apply('2'), isTrue);
      expect(run.apply(DeductionCardsRun.gradeAction), isTrue);
      expect(run.clueHits, 2);
      expect(run.apply(DeductionCardsRun.advanceAction), isTrue);
      expect(run.available, [1, 2]);
      expect(run.apply('0'), isFalse);
      expect(run.apply('1'), isTrue);
      expect(run.apply(DeductionCardsRun.gradeAction), isTrue);
      expect(run.complete, isTrue);
      expect(run.points, 67);
    },
  );
}

bool _qualifies(DeductionClue clue, DeductionCard card) {
  final value = [
    card.shape,
    card.quantity,
    card.mark,
    card.border,
  ][clue.trait.index];
  return switch (clue.relation) {
    DeductionRelation.equal => value.compareTo(clue.value) == 0,
    DeductionRelation.different => value.compareTo(clue.value) != 0,
    DeductionRelation.either => [
      value == clue.value,
      card.border == clue.otherBorder,
    ].contains(true),
  };
}
