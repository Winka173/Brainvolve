import '../framework/seeded_random.dart';
import '../framework/timed_choice.dart';

export '../framework/timed_choice.dart' show TimedChoiceMode, TimedChoiceRun;

enum DirectionRushTier {
  starter(blocks: 2, items: 12, directions: 2, flankers: false, windowMs: 2000),
  standard(
    blocks: 3,
    items: 16,
    directions: 4,
    flankers: false,
    windowMs: 1700,
  ),
  advanced(blocks: 3, items: 20, directions: 4, flankers: true, windowMs: 1500);

  const DirectionRushTier({
    required this.blocks,
    required this.items,
    required this.directions,
    required this.flankers,
    required this.windowMs,
  });

  final int blocks;
  final int items;
  final int directions;

  /// Whether side arrows surround the middle arrow.
  final bool flankers;
  final int windowMs;
}

enum ArrowDirection { up, right, down, left }

/// Where the arrow group appears on the board, which may conflict with it.
enum ArrowPlace { left, centre, right }

final class ArrowItem implements TimedTrial {
  const ArrowItem({
    required this.direction,
    required this.directions,
    required this.place,
    required this.flanker,
    required this.windowMs,
  });

  final ArrowDirection direction;
  final int directions;
  final ArrowPlace place;

  /// The direction of the side arrows, if any.
  final ArrowDirection? flanker;
  @override
  final int windowMs;

  List<ArrowDirection> get options => directions == 2
      ? const [ArrowDirection.left, ArrowDirection.right]
      : ArrowDirection.values;

  /// True when neither the place nor the side arrows suggest another answer.
  bool get congruent {
    final suggested = switch (place) {
      ArrowPlace.left => ArrowDirection.left,
      ArrowPlace.right => ArrowDirection.right,
      ArrowPlace.centre => null,
    };
    return (suggested == null || suggested == direction) &&
        (flanker == null || flanker == direction);
  }

  @override
  int get optionCount => options.length;
  @override
  int get answerIndex => options.indexOf(direction);
}

final class DirectionRushDeck {
  DirectionRushDeck({required int seed, required DirectionRushTier tier})
    : blocks = _generate(seed, tier);

  DirectionRushDeck.practice()
    : blocks = List.unmodifiable([
        [
          for (final (direction, place) in const [
            (ArrowDirection.left, ArrowPlace.centre),
            (ArrowDirection.right, ArrowPlace.left),
            (ArrowDirection.right, ArrowPlace.right),
            (ArrowDirection.left, ArrowPlace.right),
          ])
            ArrowItem(
              direction: direction,
              directions: 2,
              place: place,
              flanker: null,
              windowMs: 4000,
            ),
        ],
      ]);

  static const gameId = 'SPD09';
  static const generatorVersion = 1;
  static const maxSeed = SeededRandom.maxSeed;

  final List<List<ArrowItem>> blocks;

  static List<List<ArrowItem>> _generate(int seed, DirectionRushTier tier) {
    if (seed < 1 || seed > maxSeed) throw ArgumentError.value(seed, 'seed');
    final random = SeededRandom(seed);
    return List.unmodifiable([
      for (var block = 0; block < tier.blocks; block++)
        List<ArrowItem>.unmodifiable(_block(random, tier)),
    ]);
  }

  static List<ArrowItem> _block(SeededRandom random, DirectionRushTier tier) {
    final options = tier.directions == 2
        ? const [ArrowDirection.left, ArrowDirection.right]
        : ArrowDirection.values;
    final answers = balancedOrder(random, tier.items, options.length);
    final conflicts = balancedOrder(random, tier.items, 2);
    return [
      for (final (index, answer) in answers.indexed)
        _item(random, tier, options[answer], conflict: conflicts[index] == 1),
    ];
  }

  /// Builds an item that is congruent or not, as [conflict] asks.
  static ArrowItem _item(
    SeededRandom random,
    DirectionRushTier tier,
    ArrowDirection direction, {
    required bool conflict,
  }) {
    final candidates = <ArrowItem>[];
    for (final place in ArrowPlace.values) {
      for (final flanker
          in tier.flankers ? ArrowDirection.values : <ArrowDirection?>[null]) {
        final item = ArrowItem(
          direction: direction,
          directions: tier.directions,
          place: place,
          flanker: flanker,
          windowMs: tier.windowMs,
        );
        if (item.congruent != conflict) candidates.add(item);
      }
    }
    return candidates[random.next(candidates.length)];
  }
}

final class DirectionRushRun extends TimedChoiceRun<ArrowItem> {
  DirectionRushRun(this.deck, TimedChoiceMode mode) : super(deck.blocks, mode);

  static const scoreVersion = 1;
  static const showAction = TimedChoiceRun.showAction;
  static const expireAction = TimedChoiceRun.expireAction;
  static const advanceAction = TimedChoiceRun.advanceAction;
  static String answerAction(int index) => TimedChoiceRun.answerAction(index);

  final DirectionRushDeck deck;
}
