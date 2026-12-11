import '../framework/seeded_random.dart';
import '../framework/timed_choice.dart';
import '../speed/color_rush_rules.dart' show RushCategory;

export '../framework/timed_choice.dart' show TimedChoiceMode, TimedChoiceRun;
export '../speed/color_rush_rules.dart' show RushCategory;

enum MemoryReactionTier {
  starter(blocks: 2, groups: 4, reactions: 2, minLag: 1, reactMs: 1800),
  standard(blocks: 3, groups: 4, reactions: 3, minLag: 1, reactMs: 1500),
  advanced(blocks: 3, groups: 4, reactions: 4, minLag: 2, reactMs: 1300);

  const MemoryReactionTier({
    required this.blocks,
    required this.groups,
    required this.reactions,
    required this.minLag,
    required this.reactMs,
  });

  final int blocks;

  /// Groups per block: some reactions, then one recall question.
  final int groups;
  final int reactions;

  /// Fewest reactions back a recall question asks about.
  final int minLag;
  final int reactMs;

  static const recallMs = 4500;
}

/// A reaction (press the arrow's side while noting its symbol) or a recall
/// question (which symbol came with the reaction [lag] steps back).
final class MemoryReactionItem implements TimedTrial {
  const MemoryReactionItem.reaction({
    required int this.arrow,
    required RushCategory this.symbol,
    required this.windowMs,
  }) : lag = null,
       target = null;

  const MemoryReactionItem.recall({
    required int this.lag,
    required RushCategory this.target,
    required this.windowMs,
  }) : arrow = null,
       symbol = null;

  /// 0 for left, 1 for right.
  final int? arrow;
  final RushCategory? symbol;
  final int? lag;
  final RushCategory? target;
  @override
  final int windowMs;

  bool get recall => lag != null;

  @override
  int get optionCount => recall ? RushCategory.values.length : 2;
  @override
  int get answerIndex => recall ? target!.index : arrow!;
}

final class MemoryReactionDeck {
  MemoryReactionDeck({required int seed, required MemoryReactionTier tier})
    : blocks = _generate(seed, tier);

  MemoryReactionDeck.practice()
    : blocks = List.unmodifiable([
        const [
          MemoryReactionItem.reaction(
            arrow: 0,
            symbol: RushCategory.blueSquare,
            windowMs: 4000,
          ),
          MemoryReactionItem.reaction(
            arrow: 1,
            symbol: RushCategory.roseDiamond,
            windowMs: 4000,
          ),
          MemoryReactionItem.recall(
            lag: 2,
            target: RushCategory.blueSquare,
            windowMs: 6000,
          ),
        ],
      ]);

  static const gameId = 'MUL08';
  static const generatorVersion = 1;
  static const maxSeed = SeededRandom.maxSeed;

  final List<List<MemoryReactionItem>> blocks;

  static List<List<MemoryReactionItem>> _generate(
    int seed,
    MemoryReactionTier tier,
  ) {
    if (seed < 1 || seed > maxSeed) throw ArgumentError.value(seed, 'seed');
    final random = SeededRandom(seed);
    return List.unmodifiable([
      for (var block = 0; block < tier.blocks; block++)
        List<MemoryReactionItem>.unmodifiable(_block(random, tier)),
    ]);
  }

  /// Arrows are balanced left and right, and the symbols inside one group
  /// are all different, so every recall
  /// question has exactly one right symbol.
  static List<MemoryReactionItem> _block(
    SeededRandom random,
    MemoryReactionTier tier,
  ) {
    final arrows = balancedOrder(random, tier.groups * tier.reactions, 2);
    final items = <MemoryReactionItem>[];
    var a = 0;
    for (var g = 0; g < tier.groups; g++) {
      final symbols = [...RushCategory.values];
      random.shuffle(symbols);
      final group = [
        for (var r = 0; r < tier.reactions; r++)
          MemoryReactionItem.reaction(
            arrow: arrows[a++],
            symbol: symbols[r % symbols.length],
            windowMs: tier.reactMs,
          ),
      ];
      items.addAll(group);
      final lag = tier.minLag + random.next(tier.reactions - tier.minLag + 1);
      items.add(
        MemoryReactionItem.recall(
          lag: lag,
          target: group[group.length - lag].symbol!,
          windowMs: MemoryReactionTier.recallMs,
        ),
      );
    }
    return items;
  }
}

final class MemoryReactionRun extends TimedChoiceRun<MemoryReactionItem> {
  MemoryReactionRun(this.deck, TimedChoiceMode mode) : super(deck.blocks, mode);

  static const scoreVersion = 1;
  static const showAction = TimedChoiceRun.showAction;
  static const expireAction = TimedChoiceRun.expireAction;
  static const advanceAction = TimedChoiceRun.advanceAction;
  static String answerAction(int index) => TimedChoiceRun.answerAction(index);

  final MemoryReactionDeck deck;

  /// Correct and total answers so far for recall or reaction items, scored
  /// independently of each other.
  ({int correct, int total}) tally({required bool recall}) {
    final items = [for (final block in deck.blocks) ...block];
    var correct = 0, total = 0;
    for (final (i, response) in responses.indexed) {
      if (items[i].recall != recall) continue;
      total++;
      if (response.answer == items[i].answerIndex) correct++;
    }
    return (correct: correct, total: total);
  }
}
