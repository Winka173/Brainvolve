import 'package:cognivia/games/speed/reflex_switch_rules.dart';
import 'package:flutter_test/flutter_test.dart';

/// The key the current cue maps a number to, read separately from the rules.
int oracle(SwitchRule rule, int n) =>
    rule == SwitchRule.size ? (n <= 4 ? 0 : 1) : (n % 2 == 1 ? 0 : 1);

void main() {
  test('3,000 seeded decks switch the cue exactly at the tier rate', () {
    for (final tier in ReflexSwitchTier.values) {
      var incongruent = 0;
      for (var seed = 1; seed <= 1000; seed++) {
        final deck = ReflexSwitchDeck(seed: seed * 389, tier: tier);
        final repeat = ReflexSwitchDeck(seed: seed * 389, tier: tier);
        expect(deck.blocks, hasLength(tier.blocks));
        for (final (index, block) in deck.blocks.indexed) {
          expect(block, hasLength(tier.items));
          var switches = 0;
          var firstKey = 0;
          for (final (position, item) in block.indexed) {
            final again = repeat.blocks[index][position];
            expect((item.number, item.rule), (again.number, again.rule));
            expect(SwitchItem.numbers, contains(item.number));
            expect(item.answerIndex, oracle(item.rule, item.number));
            if (item.answerIndex == 0) firstKey++;
            if (!item.congruent) incongruent++;
            if (position > 0) {
              final previous = block[position - 1];
              if (previous.rule != item.rule) switches++;
              expect(item.number, isNot(previous.number));
            }
          }
          expect(switches, tier.switches);
          expect((2 * firstKey - tier.items).abs(), lessThanOrEqualTo(1));
        }
      }
      expect(incongruent, greaterThan(1000));
    }
  });

  test('the practice block switches from size to parity once', () {
    final items = ReflexSwitchDeck.practice().blocks.single;
    expect(items.map((item) => item.answerIndex), [1, 0, 0, 1]);
    expect(items.map((item) => item.rule).toSet(), hasLength(2));
  });
}
