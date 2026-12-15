import '../framework/seeded_random.dart';
import '../math/quick_choice.dart';

/// Spatial Match: a shape flashes in a grid cell, then a second one; say
/// whether the second is in the same place (the shape may differ).
enum SpatialMatchTier {
  starter(10, 3, 900),
  standard(14, 3, 700),
  advanced(18, 4, 500);

  const SpatialMatchTier(this.rounds, this.side, this.firstMs);

  final int rounds;
  final int side;

  /// How long the first card shows.
  final int firstMs;
}

final class SpatialMatchDeck {
  SpatialMatchDeck({required int seed, required this.tier})
    : questions = _generate(seed, tier);

  SpatialMatchDeck.practice()
    : tier = SpatialMatchTier.starter,
      questions = List.unmodifiable([
        QuickQuestion(const ['yes', 'no'], 0, data: [3, 900, 4, 0, 4, 1]),
      ]);

  static const gameId = 'SPD11';
  static const generatorVersion = 1;
  static const maxSeed = SeededRandom.maxSeed;

  /// Option order: same place, different place.
  static const same = 0, different = 1;

  final SpatialMatchTier tier;
  final List<QuickQuestion> questions;

  /// Data: side, first-card time, first cell, first shape, second cell,
  /// second shape.
  static List<QuickQuestion> _generate(int seed, SpatialMatchTier tier) {
    RangeError.checkValueInInterval(seed, 1, maxSeed, 'seed');
    final random = SeededRandom(seed);
    final cells = tier.side * tier.side;
    return List.unmodifiable([
      for (var i = 0; i < tier.rounds; i++)
        () {
          final a = random.next(cells);
          final match = random.next(2) == 0;
          var b = a;
          while (!match && b == a) {
            b = random.next(cells);
          }
          return QuickQuestion(
            const ['yes', 'no'],
            match ? same : different,
            data: [
              tier.side,
              tier.firstMs,
              a,
              random.next(4),
              b,
              random.next(4),
            ],
          );
        }(),
    ]);
  }
}

typedef SpatialMatchRun = QuickChoiceRun;

const spatialMatchScoreVersion = QuickChoiceRun.scoreVersion;
