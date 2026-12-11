import 'package:cognivia/games/speed/rapid_sorting_rules.dart';
import 'package:flutter_test/flutter_test.dart';

/// Independent reading of each rule.
int oracle(SortRule rule, int n) => switch (rule) {
  SortRule.parity => n % 2,
  SortRule.threshold => n >= 50 ? 1 : 0,
  SortRule.multipleOfThree => n % 3 == 0 ? 0 : 1,
  SortRule.bands => [n >= 34, n > 66].where((b) => b).length,
  SortRule.evenAndLarge => (n % 2 == 0 && n >= 51) ? 0 : 1,
};

void main() {
  test('3,000 seeded decks sort every number by the predicate oracle', () {
    for (final tier in RapidSortingTier.values) {
      for (var seed = 1; seed <= 1000; seed++) {
        final deck = RapidSortingDeck(seed: seed * 853, tier: tier);
        final repeat = RapidSortingDeck(seed: seed * 853, tier: tier);
        expect(deck.blocks, hasLength(tier.blocks));
        final rules = <SortRule>{};
        for (final (index, block) in deck.blocks.indexed) {
          expect(
            block.map((item) => item.value),
            repeat.blocks[index].map((item) => item.value),
          );
          expect(block, hasLength(tier.items));
          final rule = block.first.rule;
          rules.add(rule);
          expect(tier.rules, contains(rule));
          final counts = List.filled(rule.bins, 0);
          var run = 0;
          int? last;
          for (final (position, item) in block.indexed) {
            expect(item.rule, rule);
            expect(item.value, inInclusiveRange(1, 99));
            expect(item.windowMs, tier.windowMs);
            expect(item.optionCount, rule.bins);
            expect(item.answerIndex, oracle(rule, item.value));
            if (position > 0) {
              expect(item.value, isNot(block[position - 1].value));
            }
            counts[item.answerIndex]++;
            run = item.answerIndex == last ? run + 1 : 1;
            last = item.answerIndex;
            expect(run, lessThanOrEqualTo(2));
          }
          final sorted = [...counts]..sort();
          expect(sorted.last - sorted.first, lessThanOrEqualTo(1));
        }
        expect(rules, hasLength(tier.blocks.clamp(1, tier.rules.length)));
      }
    }
  });

  test('every rule sends each number from 1 to 99 to one bin', () {
    for (final rule in SortRule.values) {
      final used = <int>{};
      for (var n = 1; n <= 99; n++) {
        expect(rule.bin(n), oracle(rule, n));
        used.add(rule.bin(n));
      }
      expect(used, hasLength(rule.bins));
    }
  });

  test('the practice block sorts by parity', () {
    final run = RapidSortingRun(
      RapidSortingDeck.practice(),
      TimedChoiceMode.untimed,
    );
    expect(run.applyAt(RapidSortingRun.showAction, 0), isTrue);
    for (final (bin, at) in [(0, 500), (1, 900), (0, 1300), (1, 1800)]) {
      expect(run.applyAt(RapidSortingRun.answerAction(bin), at), isTrue);
    }
    expect(run.points, 100);
  });
}
