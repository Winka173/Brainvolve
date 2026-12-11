import '../framework/seeded_random.dart';
import '../framework/timed_choice.dart';
import 'color_rush_rules.dart' show RushCategory;

export '../framework/timed_choice.dart' show TimedChoiceMode, TimedChoiceRun;
export 'color_rush_rules.dart' show RushCategory;

enum FlashCompareTier {
  starter(blocks: 2, items: 12, differences: 2, windowMs: 2600),
  standard(
    blocks: 3,
    items: 16,
    differences: 1,
    windowMs: 2200,
    exposureMs: 1200,
  ),
  advanced(
    blocks: 3,
    items: 18,
    differences: 1,
    windowMs: 1900,
    exposureMs: 700,
  );

  const FlashCompareTier({
    required this.blocks,
    required this.items,
    required this.differences,
    required this.windowMs,
    this.exposureMs,
  });

  final int blocks;
  final int items;

  /// Attributes that differ in every different pair.
  final int differences;
  final int windowMs;

  /// How long a timed pair stays visible; the answer window continues after.
  final int? exposureMs;
}

enum FlashAttribute { shape, colour, count }

/// A card shows [count] copies of one symbol in one colour.
///
/// Shape and colour vary independently here, unlike Color Rush.
final class FlashCard {
  const FlashCard(this.shape, this.colour, this.count);

  final RushCategory shape;
  final RushCategory colour;
  final int count;

  static const maxCount = 3;

  FlashCard change(FlashAttribute attribute, int step) => switch (attribute) {
    FlashAttribute.shape => FlashCard(
      RushCategory.values[(shape.index + step) % 4],
      colour,
      count,
    ),
    FlashAttribute.colour => FlashCard(
      shape,
      RushCategory.values[(colour.index + step) % 4],
      count,
    ),
    FlashAttribute.count => FlashCard(
      shape,
      colour,
      (count - 1 + step) % maxCount + 1,
    ),
  };

  @override
  bool operator ==(Object other) =>
      other is FlashCard &&
      other.shape == shape &&
      other.colour == colour &&
      other.count == count;

  @override
  int get hashCode => Object.hash(shape, colour, count);
}

final class FlashPair implements TimedTrial {
  const FlashPair(this.left, this.right, this.windowMs, this.exposureMs);

  final FlashCard left;
  final FlashCard right;
  @override
  final int windowMs;
  final int? exposureMs;

  bool get same => left == right;

  @override
  int get optionCount => 2;
  @override
  int get answerIndex => same ? 0 : 1;
}

final class FlashCompareDeck {
  FlashCompareDeck({required int seed, required FlashCompareTier tier})
    : blocks = _generate(seed, tier);

  FlashCompareDeck.practice()
    : blocks = List.unmodifiable([
        [
          for (final (a, b) in const [
            (
              FlashCard(RushCategory.amberCircle, RushCategory.amberCircle, 2),
              FlashCard(RushCategory.amberCircle, RushCategory.amberCircle, 2),
            ),
            (
              FlashCard(RushCategory.blueSquare, RushCategory.greenTriangle, 1),
              FlashCard(RushCategory.blueSquare, RushCategory.roseDiamond, 1),
            ),
            (
              FlashCard(RushCategory.roseDiamond, RushCategory.blueSquare, 3),
              FlashCard(RushCategory.roseDiamond, RushCategory.blueSquare, 2),
            ),
            (
              FlashCard(
                RushCategory.greenTriangle,
                RushCategory.amberCircle,
                1,
              ),
              FlashCard(
                RushCategory.greenTriangle,
                RushCategory.amberCircle,
                1,
              ),
            ),
          ])
            FlashPair(a, b, 4000, null),
        ],
      ]);

  static const gameId = 'SPD06';
  static const generatorVersion = 1;
  static const maxSeed = SeededRandom.maxSeed;

  final List<List<FlashPair>> blocks;

  static List<List<FlashPair>> _generate(int seed, FlashCompareTier tier) {
    if (seed < 1 || seed > maxSeed) throw ArgumentError.value(seed, 'seed');
    final random = SeededRandom(seed);
    return List.unmodifiable([
      for (var block = 0; block < tier.blocks; block++)
        List<FlashPair>.unmodifiable([
          for (final kind in balancedOrder(random, tier.items, 2))
            _pair(random, tier, same: kind == 0),
        ]),
    ]);
  }

  static FlashPair _pair(
    SeededRandom random,
    FlashCompareTier tier, {
    required bool same,
  }) {
    final left = FlashCard(
      RushCategory.values[random.next(4)],
      RushCategory.values[random.next(4)],
      1 + random.next(FlashCard.maxCount),
    );
    var right = left;
    if (!same) {
      final attributes = [...FlashAttribute.values];
      random.shuffle(attributes);
      for (final attribute in attributes.take(tier.differences)) {
        final options = attribute == FlashAttribute.count
            ? FlashCard.maxCount - 1
            : 3;
        right = right.change(attribute, 1 + random.next(options));
      }
    }
    final pair = random.next(2) == 0 ? (left, right) : (right, left);
    return FlashPair(pair.$1, pair.$2, tier.windowMs, tier.exposureMs);
  }
}

final class FlashCompareRun extends TimedChoiceRun<FlashPair> {
  FlashCompareRun(this.deck, TimedChoiceMode mode) : super(deck.blocks, mode);

  static const scoreVersion = 1;
  static const showAction = TimedChoiceRun.showAction;
  static const expireAction = TimedChoiceRun.expireAction;
  static const advanceAction = TimedChoiceRun.advanceAction;
  static String answerAction(int index) => TimedChoiceRun.answerAction(index);

  final FlashCompareDeck deck;
}
