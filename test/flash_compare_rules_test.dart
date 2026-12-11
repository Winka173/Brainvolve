import 'package:cognivia/games/speed/flash_compare_rules.dart';
import 'package:flutter_test/flutter_test.dart';

int differences(FlashCard a, FlashCard b) =>
    (a.shape != b.shape ? 1 : 0) +
    (a.colour != b.colour ? 1 : 0) +
    (a.count != b.count ? 1 : 0);

void main() {
  test('3,000 seeded decks balance same and different pairs exactly', () {
    for (final tier in FlashCompareTier.values) {
      final changed = <String, int>{};
      for (var seed = 1; seed <= 1000; seed++) {
        final deck = FlashCompareDeck(seed: seed * 613, tier: tier);
        final repeat = FlashCompareDeck(seed: seed * 613, tier: tier);
        expect(deck.blocks, hasLength(tier.blocks));
        for (final (index, block) in deck.blocks.indexed) {
          expect(block, hasLength(tier.items));
          var same = 0;
          var run = 0;
          int? last;
          for (final (position, pair) in block.indexed) {
            final again = repeat.blocks[index][position];
            expect(pair.left, again.left);
            expect(pair.right, again.right);
            expect(pair.windowMs, tier.windowMs);
            expect(pair.exposureMs, tier.exposureMs);
            for (final card in [pair.left, pair.right]) {
              expect(card.count, inInclusiveRange(1, FlashCard.maxCount));
            }
            final gap = differences(pair.left, pair.right);
            expect(gap == 0 ? 0 : 1, pair.answerIndex);
            if (gap == 0) {
              same++;
            } else {
              expect(gap, tier.differences);
              if (pair.left.shape != pair.right.shape) {
                changed['shape'] = (changed['shape'] ?? 0) + 1;
              }
              if (pair.left.colour != pair.right.colour) {
                changed['colour'] = (changed['colour'] ?? 0) + 1;
              }
              if (pair.left.count != pair.right.count) {
                changed['count'] = (changed['count'] ?? 0) + 1;
              }
            }
            run = pair.answerIndex == last ? run + 1 : 1;
            last = pair.answerIndex;
            expect(run, lessThanOrEqualTo(2));
          }
          expect((2 * same - tier.items).abs(), lessThanOrEqualTo(1));
        }
      }
      expect(changed.keys.toSet(), {'shape', 'colour', 'count'});
    }
  });

  test('the practice pairs are same, different, different, same', () {
    final pairs = FlashCompareDeck.practice().blocks.single;
    expect(pairs.map((pair) => pair.answerIndex), [0, 1, 1, 0]);
    expect(pairs.map((pair) => differences(pair.left, pair.right)), [
      0,
      1,
      1,
      0,
    ]);
  });
}
