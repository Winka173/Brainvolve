import '../framework/seeded_random.dart';
import '../framework/timed_choice.dart';

export '../framework/timed_choice.dart' show TimedChoiceMode, TimedChoiceRun;

enum SpeedDecisionTier {
  starter(blocks: 2, items: 12, depth: 1, windowMs: 2600),
  standard(blocks: 3, items: 16, depth: 2, windowMs: 2400),
  advanced(blocks: 3, items: 18, depth: 3, windowMs: 2200);

  const SpeedDecisionTier({
    required this.blocks,
    required this.items,
    required this.depth,
    required this.windowMs,
  });

  final int blocks;
  final int items;

  /// Number of tests combined in each block's rule.
  final int depth;
  final int windowMs;
}

enum TestKind { even, odd, above, below, multiple }

/// One yes-or-no test on a number from 1 to 99.
final class NumberTest {
  const NumberTest(this.kind, [this.value = 0]);

  final TestKind kind;
  final int value;

  bool holds(int n) => switch (kind) {
    TestKind.even => n.isEven,
    TestKind.odd => n.isOdd,
    TestKind.above => n > value,
    TestKind.below => n < value,
    TestKind.multiple => n % value == 0,
  };
}

enum RuleShape {
  /// A
  single,

  /// A and B
  both,

  /// A or B
  either,

  /// (A or B) and C
  eitherAnd,

  /// (A and B) or C
  bothOr,
}

final class DecisionRule {
  DecisionRule(this.shape, Iterable<NumberTest> tests)
    : tests = List.unmodifiable(tests);

  final RuleShape shape;
  final List<NumberTest> tests;

  bool holds(int n) {
    bool t(int index) => tests[index].holds(n);
    return switch (shape) {
      RuleShape.single => t(0),
      RuleShape.both => t(0) && t(1),
      RuleShape.either => t(0) || t(1),
      RuleShape.eitherAnd => (t(0) || t(1)) && t(2),
      RuleShape.bothOr => (t(0) && t(1)) || t(2),
    };
  }
}

final class DecisionItem implements TimedTrial {
  const DecisionItem(this.value, this.rule, this.windowMs);

  final int value;
  final DecisionRule rule;
  @override
  final int windowMs;

  @override
  int get optionCount => 2;
  @override
  int get answerIndex => rule.holds(value) ? 0 : 1;
}

final class SpeedDecisionDeck {
  SpeedDecisionDeck({required int seed, required SpeedDecisionTier tier})
    : blocks = _generate(seed, tier);

  SpeedDecisionDeck.practice()
    : blocks = List.unmodifiable([
        [
          for (final value in [8, 15, 22, 31])
            DecisionItem(
              value,
              DecisionRule(RuleShape.single, const [NumberTest(TestKind.even)]),
              4000,
            ),
        ],
      ]);

  static const gameId = 'SPD07';
  static const generatorVersion = 1;
  static const maxSeed = SeededRandom.maxSeed;

  /// Each answer must have at least this many numbers to draw from.
  static const minimumPool = 6;

  final List<List<DecisionItem>> blocks;

  static List<List<DecisionItem>> _generate(int seed, SpeedDecisionTier tier) {
    if (seed < 1 || seed > maxSeed) throw ArgumentError.value(seed, 'seed');
    final random = SeededRandom(seed);
    return List.unmodifiable([
      for (var block = 0; block < tier.blocks; block++)
        List<DecisionItem>.unmodifiable(_block(random, tier)),
    ]);
  }

  static NumberTest _test(SeededRandom random, Set<TestKind> used) {
    while (true) {
      final kind = TestKind.values[random.next(TestKind.values.length)];
      final parity = {TestKind.even, TestKind.odd};
      if (used.contains(kind) ||
          (parity.contains(kind) && used.any(parity.contains)) ||
          ({TestKind.above, TestKind.below}.contains(kind) &&
              used.any({TestKind.above, TestKind.below}.contains))) {
        continue;
      }
      used.add(kind);
      return switch (kind) {
        TestKind.above ||
        TestKind.below => NumberTest(kind, 20 + 10 * random.next(7)),
        TestKind.multiple => NumberTest(kind, random.next(2) == 0 ? 3 : 5),
        _ => NumberTest(kind),
      };
    }
  }

  static List<DecisionItem> _block(
    SeededRandom random,
    SpeedDecisionTier tier,
  ) {
    final shapes = switch (tier.depth) {
      1 => [RuleShape.single],
      2 => [RuleShape.both, RuleShape.either],
      _ => [RuleShape.eitherAnd, RuleShape.bothOr],
    };
    late DecisionRule rule;
    late List<List<int>> pools;
    do {
      final used = <TestKind>{};
      rule = DecisionRule(shapes[random.next(shapes.length)], [
        for (var index = 0; index < tier.depth; index++) _test(random, used),
      ]);
      pools = [
        [
          for (var n = 1; n <= 99; n++)
            if (rule.holds(n)) n,
        ],
        [
          for (var n = 1; n <= 99; n++)
            if (!rule.holds(n)) n,
        ],
      ];
    } while (pools.any((pool) => pool.length < minimumPool));
    final items = <DecisionItem>[];
    for (final answer in balancedOrder(random, tier.items, 2)) {
      final pool = pools[answer];
      var value = pool[random.next(pool.length)];
      while (items.isNotEmpty && items.last.value == value) {
        value = pool[random.next(pool.length)];
      }
      items.add(DecisionItem(value, rule, tier.windowMs));
    }
    return items;
  }
}

final class SpeedDecisionRun extends TimedChoiceRun<DecisionItem> {
  SpeedDecisionRun(this.deck, TimedChoiceMode mode) : super(deck.blocks, mode);

  static const scoreVersion = 1;
  static const showAction = TimedChoiceRun.showAction;
  static const expireAction = TimedChoiceRun.expireAction;
  static const advanceAction = TimedChoiceRun.advanceAction;
  static String answerAction(int index) => TimedChoiceRun.answerAction(index);

  final SpeedDecisionDeck deck;
}
