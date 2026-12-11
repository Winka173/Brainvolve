import 'package:cognivia/games/speed/number_rush_rules.dart';
import 'package:flutter_test/flutter_test.dart';

/// Separate predicates: trial division by every smaller number, square roots
/// by enumeration of squares.
bool oracle(RushCriterion criterion, int n) => switch (criterion.kind) {
  CriterionKind.even => n % 2 == 0,
  CriterionKind.multiple => n % criterion.value == 0,
  CriterionKind.prime =>
    n > 1 && [for (var d = 2; d < n; d++) d].every((d) => n % d != 0),
  CriterionKind.square => [for (var r = 0; r <= n; r++) r * r].contains(n),
};

void main() {
  test('3,000 seeded decks have exactly one fitting number per field', () {
    for (final tier in NumberRushTier.values) {
      for (var seed = 1; seed <= 1000; seed++) {
        final deck = NumberRushDeck(seed: seed * 499, tier: tier);
        final repeat = NumberRushDeck(seed: seed * 499, tier: tier);
        expect(deck.blocks, hasLength(tier.blocks));
        final criteria = <String>{};
        for (final (index, block) in deck.blocks.indexed) {
          expect(block, hasLength(tier.items));
          final positions = List.filled(RushField.size, 0);
          for (final (position, field) in block.indexed) {
            expect(field.numbers, repeat.blocks[index][position].numbers);
            expect(field.numbers.toSet(), hasLength(RushField.size));
            criteria.add('${field.criterion.kind}${field.criterion.value}');
            final fits = [
              for (final (i, n) in field.numbers.indexed)
                if (oracle(field.criterion, n)) i,
            ];
            expect(fits, [field.answerIndex]);
            for (final n in field.numbers) {
              expect(n, inInclusiveRange(tier.low, tier.high));
            }
            positions[field.answerIndex]++;
          }
          final sorted = [...positions]..sort();
          expect(sorted.last - sorted.first, lessThanOrEqualTo(1));
        }
        expect(criteria, hasLength(tier.blocks.clamp(1, tier.criteria.length)));
      }
    }
  });

  test('the practice fields each hold one even number', () {
    final fields = NumberRushDeck.practice().blocks.single;
    expect(fields.map((field) => field.answerIndex), [1, 3, 0]);
  });
}
