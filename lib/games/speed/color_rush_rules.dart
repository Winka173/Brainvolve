import '../framework/seeded_random.dart';
import '../framework/timed_choice.dart';

export '../framework/timed_choice.dart' show TimedChoiceMode, TimedChoiceRun;

enum ColorRushTier {
  starter(blocks: 2, items: 12, categories: 2, windowMs: 2400),
  standard(blocks: 3, items: 16, categories: 3, windowMs: 1900),
  advanced(blocks: 3, items: 20, categories: 4, windowMs: 1500);

  const ColorRushTier({
    required this.blocks,
    required this.items,
    required this.categories,
    required this.windowMs,
  });

  final int blocks;
  final int items;
  final int categories;
  final int windowMs;
}

/// Each category pairs one colour with one symbol, so either cue alone is
/// enough to classify a token.
enum RushCategory { amberCircle, greenTriangle, blueSquare, roseDiamond }

final class ColorRushItem implements TimedTrial {
  const ColorRushItem(this.category, this.categories, this.windowMs, this.tilt);

  final RushCategory category;
  final int categories;
  @override
  final int windowMs;

  /// Small rotation in degrees so tokens are not identical pictures.
  final int tilt;

  @override
  int get optionCount => categories;
  @override
  int get answerIndex => category.index;
}

final class ColorRushDeck {
  ColorRushDeck({required int seed, required ColorRushTier tier})
    : blocks = _generate(seed, tier);

  ColorRushDeck.practice()
    : blocks = List.unmodifiable([
        [
          for (final category in [0, 1, 1, 0])
            ColorRushItem(RushCategory.values[category], 2, 4000, 0),
        ],
      ]);

  static const gameId = 'SPD03';
  static const generatorVersion = 1;
  static const maxSeed = SeededRandom.maxSeed;

  /// The longest run of one category inside a block.
  static const maxRun = 2;

  final List<List<ColorRushItem>> blocks;

  static List<List<ColorRushItem>> _generate(int seed, ColorRushTier tier) {
    if (seed < 1 || seed > maxSeed) throw ArgumentError.value(seed, 'seed');
    final random = SeededRandom(seed);
    return List.unmodifiable([
      for (var block = 0; block < tier.blocks; block++)
        List<ColorRushItem>.unmodifiable(_block(random, tier)),
    ]);
  }

  static List<ColorRushItem> _block(SeededRandom random, ColorRushTier tier) {
    final order = ordering(random, tier.items, tier.categories);
    return [
      for (final category in order)
        ColorRushItem(
          RushCategory.values[category],
          tier.categories,
          tier.windowMs,
          random.next(31) - 15,
        ),
    ];
  }

  /// Equal counts of each category with no run longer than [maxRun].
  ///
  /// Draws weighted by the remaining counts, retries a bounded number of
  /// times, and falls back to always taking the largest remaining category.
  static List<int> ordering(SeededRandom random, int items, int categories) {
    List<int>? attempt(bool greedy) {
      final left = [
        for (var c = 0; c < categories; c++)
          items ~/ categories + (c < items % categories ? 1 : 0),
      ];
      final order = <int>[];
      while (order.length < items) {
        final allowed = [
          for (var c = 0; c < categories; c++)
            if (left[c] > 0 &&
                !(order.length >= maxRun &&
                    order.sublist(order.length - maxRun).every((v) => v == c)))
              c,
        ];
        if (allowed.isEmpty) return null;
        int pick;
        if (greedy) {
          pick = allowed.reduce((a, b) => left[b] > left[a] ? b : a);
        } else {
          var ticket = random.next(allowed.fold(0, (sum, c) => sum + left[c]));
          pick = allowed.firstWhere((c) => (ticket -= left[c]) < 0);
        }
        left[pick]--;
        order.add(pick);
      }
      return order;
    }

    for (var tries = 0; tries < 20; tries++) {
      final order = attempt(false);
      if (order != null) return order;
    }
    return attempt(true)!;
  }
}

final class ColorRushRun extends TimedChoiceRun<ColorRushItem> {
  ColorRushRun(this.deck, TimedChoiceMode mode) : super(deck.blocks, mode);

  static const scoreVersion = 1;
  static const showAction = TimedChoiceRun.showAction;
  static const expireAction = TimedChoiceRun.expireAction;
  static const advanceAction = TimedChoiceRun.advanceAction;
  static String answerAction(int index) => TimedChoiceRun.answerAction(index);

  final ColorRushDeck deck;
}
