import '../framework/seeded_random.dart';
import '../framework/timed_choice.dart';

export '../framework/timed_choice.dart' show TimedChoiceMode, TimedChoiceRun;

enum RapidSortingTier {
  starter(
    blocks: 2,
    items: 12,
    windowMs: 2600,
    rules: [SortRule.parity, SortRule.threshold],
  ),
  standard(
    blocks: 3,
    items: 16,
    windowMs: 2100,
    rules: [SortRule.parity, SortRule.threshold, SortRule.multipleOfThree],
  ),
  advanced(
    blocks: 3,
    items: 18,
    windowMs: 1800,
    rules: [SortRule.bands, SortRule.evenAndLarge, SortRule.multipleOfThree],
  );

  const RapidSortingTier({
    required this.blocks,
    required this.items,
    required this.windowMs,
    required this.rules,
  });

  final int blocks;
  final int items;
  final int windowMs;
  final List<SortRule> rules;
}

/// A rule that sends each number from 1 to 99 to exactly one bin.
enum SortRule {
  parity(2),
  threshold(2),
  multipleOfThree(2),
  bands(3),
  evenAndLarge(2);

  const SortRule(this.bins);
  final int bins;

  static const cut = 50;
  static const low = 34;
  static const high = 66;

  int bin(int value) => switch (this) {
    parity => value.isEven ? 0 : 1,
    threshold => value < cut ? 0 : 1,
    multipleOfThree => value % 3 == 0 ? 0 : 1,
    bands =>
      value < low
          ? 0
          : value <= high
          ? 1
          : 2,
    evenAndLarge => value.isEven && value > cut ? 0 : 1,
  };
}

final class SortItem implements TimedTrial {
  const SortItem(this.value, this.rule, this.windowMs);

  final int value;
  final SortRule rule;
  @override
  final int windowMs;

  @override
  int get optionCount => rule.bins;
  @override
  int get answerIndex => rule.bin(value);
}

final class RapidSortingDeck {
  RapidSortingDeck({required int seed, required RapidSortingTier tier})
    : blocks = _generate(seed, tier);

  RapidSortingDeck.practice()
    : blocks = List.unmodifiable([
        [
          for (final value in [4, 7, 12, 9])
            SortItem(value, SortRule.parity, 4000),
        ],
      ]);

  static const gameId = 'SPD04';
  static const generatorVersion = 1;
  static const maxSeed = SeededRandom.maxSeed;

  final List<List<SortItem>> blocks;

  static List<List<SortItem>> _generate(int seed, RapidSortingTier tier) {
    if (seed < 1 || seed > maxSeed) throw ArgumentError.value(seed, 'seed');
    final random = SeededRandom(seed);
    final rules = [...tier.rules];
    random.shuffle(rules);
    return List.unmodifiable([
      for (var block = 0; block < tier.blocks; block++)
        List<SortItem>.unmodifiable(
          _block(random, rules[block % rules.length], tier),
        ),
    ]);
  }

  static List<SortItem> _block(
    SeededRandom random,
    SortRule rule,
    RapidSortingTier tier,
  ) {
    final pools = [
      for (var bin = 0; bin < rule.bins; bin++)
        [
          for (var value = 1; value <= 99; value++)
            if (rule.bin(value) == bin) value,
        ],
    ];
    final items = <SortItem>[];
    for (final bin in balancedOrder(random, tier.items, rule.bins)) {
      final pool = pools[bin];
      var value = pool[random.next(pool.length)];
      // Never show the same number twice in a row.
      while (items.isNotEmpty && items.last.value == value) {
        value = pool[random.next(pool.length)];
      }
      items.add(SortItem(value, rule, tier.windowMs));
    }
    return items;
  }
}

final class RapidSortingRun extends TimedChoiceRun<SortItem> {
  RapidSortingRun(this.deck, TimedChoiceMode mode) : super(deck.blocks, mode);

  static const scoreVersion = 1;
  static const showAction = TimedChoiceRun.showAction;
  static const expireAction = TimedChoiceRun.expireAction;
  static const advanceAction = TimedChoiceRun.advanceAction;
  static String answerAction(int index) => TimedChoiceRun.answerAction(index);

  final RapidSortingDeck deck;
}
