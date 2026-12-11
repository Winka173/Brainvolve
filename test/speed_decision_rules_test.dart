import 'package:cognivia/games/speed/speed_decision_rules.dart';
import 'package:flutter_test/flutter_test.dart';

/// Evaluates a rule with its own truth table instead of the rule's method.
bool oracle(DecisionRule rule, int n) {
  final t = [
    for (final test in rule.tests)
      switch (test.kind) {
        TestKind.even => n % 2 == 0,
        TestKind.odd => n % 2 == 1,
        TestKind.above => n >= test.value + 1,
        TestKind.below => n <= test.value - 1,
        TestKind.multiple => n ~/ test.value * test.value == n,
      },
  ];
  return switch (rule.shape) {
    RuleShape.single => t[0],
    RuleShape.both => !(!t[0] || !t[1]),
    RuleShape.either => !(!t[0] && !t[1]),
    RuleShape.eitherAnd => [t[0], t[1]].contains(true) && t[2],
    RuleShape.bothOr => [t[0], t[1]].every((v) => v) || t[2],
  };
}

void main() {
  test('3,000 seeded decks answer every number by the truth-table oracle', () {
    for (final tier in SpeedDecisionTier.values) {
      final shapes = <RuleShape>{};
      for (var seed = 1; seed <= 1000; seed++) {
        final deck = SpeedDecisionDeck(seed: seed * 557, tier: tier);
        final repeat = SpeedDecisionDeck(seed: seed * 557, tier: tier);
        expect(deck.blocks, hasLength(tier.blocks));
        for (final (index, block) in deck.blocks.indexed) {
          expect(block, hasLength(tier.items));
          final rule = block.first.rule;
          shapes.add(rule.shape);
          expect(rule.tests, hasLength(tier.depth));
          expect(rule.tests.map((t) => t.kind).toSet(), hasLength(tier.depth));
          final yes = [
            for (var n = 1; n <= 99; n++)
              if (oracle(rule, n)) n,
          ];
          expect(yes.length, greaterThanOrEqualTo(6));
          expect(yes.length, lessThanOrEqualTo(93));
          var answeredYes = 0;
          for (final (position, item) in block.indexed) {
            expect(item.value, repeat.blocks[index][position].value);
            expect(item.rule, same(rule));
            expect(item.answerIndex, oracle(rule, item.value) ? 0 : 1);
            if (item.answerIndex == 0) answeredYes++;
            if (position > 0) {
              expect(item.value, isNot(block[position - 1].value));
            }
          }
          expect((2 * answeredYes - tier.items).abs(), lessThanOrEqualTo(1));
        }
      }
      expect(shapes, hasLength(tier.depth == 1 ? 1 : 2));
    }
  });

  test('a three-test rule groups its tests as announced', () {
    final rule = DecisionRule(RuleShape.eitherAnd, const [
      NumberTest(TestKind.odd),
      NumberTest(TestKind.multiple, 5),
      NumberTest(TestKind.below, 60),
    ]);
    expect(rule.holds(10), isTrue);
    expect(rule.holds(70), isFalse);
    expect(rule.holds(9), isTrue);
    expect(rule.holds(8), isFalse);
    final other = DecisionRule(RuleShape.bothOr, const [
      NumberTest(TestKind.even),
      NumberTest(TestKind.above, 40),
      NumberTest(TestKind.multiple, 3),
    ]);
    expect(other.holds(42), isTrue);
    expect(other.holds(9), isTrue);
    expect(other.holds(44), isTrue);
    expect(other.holds(20), isFalse);
  });
}
