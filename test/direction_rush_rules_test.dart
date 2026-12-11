import 'package:cognivia/games/speed/direction_rush_rules.dart';
import 'package:flutter_test/flutter_test.dart';

/// Whether any cue other than the middle arrow suggests a different answer.
bool conflicting(ArrowItem item) {
  final place = {
    ArrowPlace.left: ArrowDirection.left,
    ArrowPlace.right: ArrowDirection.right,
  }[item.place];
  final flank = item.flanker;
  return (place != null && place != item.direction) ||
      (flank != null && flank != item.direction);
}

void main() {
  test('3,000 seeded decks balance directions and conflicting cues', () {
    for (final tier in DirectionRushTier.values) {
      for (var seed = 1; seed <= 1000; seed++) {
        final deck = DirectionRushDeck(seed: seed * 431, tier: tier);
        final repeat = DirectionRushDeck(seed: seed * 431, tier: tier);
        expect(deck.blocks, hasLength(tier.blocks));
        for (final (index, block) in deck.blocks.indexed) {
          expect(block, hasLength(tier.items));
          final answers = List.filled(tier.directions, 0);
          var conflicts = 0;
          for (final (position, item) in block.indexed) {
            final again = repeat.blocks[index][position];
            expect(
              (item.direction, item.place, item.flanker),
              (again.direction, again.place, again.flanker),
            );
            expect(item.optionCount, tier.directions);
            expect(item.options[item.answerIndex], item.direction);
            expect(item.flanker != null, tier.flankers);
            if (tier.directions == 2) {
              expect([
                ArrowDirection.left,
                ArrowDirection.right,
              ], contains(item.direction));
            }
            expect(item.congruent, !conflicting(item));
            if (conflicting(item)) conflicts++;
            answers[item.answerIndex]++;
          }
          final sorted = [...answers]..sort();
          expect(sorted.last - sorted.first, lessThanOrEqualTo(1));
          expect((2 * conflicts - tier.items).abs(), lessThanOrEqualTo(1));
        }
      }
    }
  });

  test('the practice arrows mix congruent and conflicting places', () {
    final items = DirectionRushDeck.practice().blocks.single;
    expect(items.map((item) => item.answerIndex), [0, 1, 1, 0]);
    expect(items.map(conflicting), [false, true, false, true]);
  });
}
