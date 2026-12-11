import '../framework/seeded_random.dart';
import '../framework/timed_choice.dart';

export '../framework/timed_choice.dart' show TimedChoiceMode, TimedChoiceRun;

enum ReflexSwitchTier {
  starter(blocks: 2, items: 12, switches: 3, windowMs: 2600),
  standard(blocks: 3, items: 16, switches: 6, windowMs: 2200),
  advanced(blocks: 3, items: 20, switches: 10, windowMs: 1900);

  const ReflexSwitchTier({
    required this.blocks,
    required this.items,
    required this.switches,
    required this.windowMs,
  });

  final int blocks;
  final int items;

  /// Exact number of cue changes inside each block.
  final int switches;
  final int windowMs;
}

/// The cue on each item says which rule maps its number to the two keys.
enum SwitchRule {
  /// Key 1 for 1 to 4, key 2 for 6 to 9.
  size,

  /// Key 1 for odd, key 2 for even.
  parity,
}

final class SwitchItem implements TimedTrial {
  const SwitchItem(this.number, this.rule, this.windowMs);

  final int number;
  final SwitchRule rule;
  @override
  final int windowMs;

  static const numbers = [1, 2, 3, 4, 6, 7, 8, 9];

  static int answerFor(SwitchRule rule, int number) => switch (rule) {
    SwitchRule.size => number < 5 ? 0 : 1,
    SwitchRule.parity => number.isOdd ? 0 : 1,
  };

  /// Whether both rules lead to the same key for this number.
  bool get congruent =>
      answerFor(SwitchRule.size, number) ==
      answerFor(SwitchRule.parity, number);

  @override
  int get optionCount => 2;
  @override
  int get answerIndex => answerFor(rule, number);
}

final class ReflexSwitchDeck {
  ReflexSwitchDeck({required int seed, required ReflexSwitchTier tier})
    : blocks = _generate(seed, tier);

  ReflexSwitchDeck.practice()
    : blocks = List.unmodifiable([
        [
          for (final (number, rule) in const [
            (7, SwitchRule.size),
            (3, SwitchRule.size),
            (3, SwitchRule.parity),
            (8, SwitchRule.parity),
          ])
            SwitchItem(number, rule, 4000),
        ],
      ]);

  static const gameId = 'SPD10';
  static const generatorVersion = 1;
  static const maxSeed = SeededRandom.maxSeed;

  final List<List<SwitchItem>> blocks;

  static List<List<SwitchItem>> _generate(int seed, ReflexSwitchTier tier) {
    if (seed < 1 || seed > maxSeed) throw ArgumentError.value(seed, 'seed');
    final random = SeededRandom(seed);
    return List.unmodifiable([
      for (var block = 0; block < tier.blocks; block++)
        List<SwitchItem>.unmodifiable(_block(random, tier)),
    ]);
  }

  static List<SwitchItem> _block(SeededRandom random, ReflexSwitchTier tier) {
    // Choose exactly [switches] of the item boundaries to change the cue at.
    final boundaries = List.generate(tier.items - 1, (index) => index + 1);
    random.shuffle(boundaries);
    final changes = boundaries.take(tier.switches).toSet();
    var rule = SwitchRule.values[random.next(2)];
    final rules = <SwitchRule>[];
    for (var index = 0; index < tier.items; index++) {
      if (changes.contains(index)) {
        rule = rule == SwitchRule.size ? SwitchRule.parity : SwitchRule.size;
      }
      rules.add(rule);
    }
    final answers = balancedOrder(random, tier.items, 2);
    final items = <SwitchItem>[];
    for (final (index, rule) in rules.indexed) {
      final pool = [
        for (final number in SwitchItem.numbers)
          if (SwitchItem.answerFor(rule, number) == answers[index] &&
              (items.isEmpty || items.last.number != number))
            number,
      ];
      items.add(
        SwitchItem(pool[random.next(pool.length)], rule, tier.windowMs),
      );
    }
    return items;
  }
}

final class ReflexSwitchRun extends TimedChoiceRun<SwitchItem> {
  ReflexSwitchRun(this.deck, TimedChoiceMode mode) : super(deck.blocks, mode);

  static const scoreVersion = 1;
  static const showAction = TimedChoiceRun.showAction;
  static const expireAction = TimedChoiceRun.expireAction;
  static const advanceAction = TimedChoiceRun.advanceAction;
  static String answerAction(int index) => TimedChoiceRun.answerAction(index);

  final ReflexSwitchDeck deck;
}
