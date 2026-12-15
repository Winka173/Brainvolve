import '../framework/seeded_random.dart';
import 'quick_choice.dart';

/// Dot Estimate: a cloud of dots shows for a moment; pick how many there
/// were from four close numbers.
enum DotEstimateTier {
  starter(6, 8, 25, 1800),
  standard(8, 20, 60, 1400),
  advanced(10, 40, 110, 1000);

  const DotEstimateTier(this.rounds, this.least, this.most, this.showMs);

  final int rounds;
  final int least;
  final int most;

  /// How long the dots stay on screen.
  final int showMs;
}

final class DotEstimateDeck {
  DotEstimateDeck({required int seed, required this.tier})
    : questions = _generate(seed, tier);

  DotEstimateDeck.practice()
    : tier = DotEstimateTier.starter,
      questions = List.unmodifiable([_make(SeededRandom(3), 8, 12, 1800)]);

  static const gameId = 'MAT22';
  static const generatorVersion = 1;
  static const maxSeed = SeededRandom.maxSeed;

  final DotEstimateTier tier;
  final List<QuickQuestion> questions;

  static List<QuickQuestion> _generate(int seed, DotEstimateTier tier) {
    RangeError.checkValueInInterval(seed, 1, maxSeed, 'seed');
    final random = SeededRandom(seed);
    return List.unmodifiable([
      for (var i = 0; i < tier.rounds; i++)
        _make(random, tier.least, tier.most, tier.showMs),
    ]);
  }

  /// Dots on a 20 x 20 lattice (data = show time, then cell indexes); the
  /// options are the count and three others at least 20% away from it
  /// and from each other.
  static QuickQuestion _make(
    SeededRandom random,
    int least,
    int most,
    int showMs,
  ) {
    final count = least + random.next(most - least + 1);
    final cells = List.generate(400, (i) => i);
    random.shuffle(cells);
    final options = <int>{count};
    bool spaced(int v) =>
        v >= 3 &&
        options.every(
          (o) =>
              (o - v).abs() >= (o * .2).ceil() &&
              (o - v).abs() >= (v * .2).ceil(),
        );
    final ratios = [.6, .75, 1.3, 1.5, 1.7, .5];
    random.shuffle(ratios);
    for (final r in [...ratios, 2.0, 2.4, 2.8, 3.2]) {
      if (options.length == 4) break;
      final v = (count * r).round();
      if (spaced(v)) options.add(v);
    }
    // Small clouds: step upward until there are four options.
    for (var v = count + 1; options.length < 4; v++) {
      if (spaced(v)) options.add(v);
    }
    final sorted = options.toList()..sort();
    return QuickQuestion(
      [for (final o in sorted) '$o'],
      sorted.indexOf(count),
      data: [showMs, ...cells.take(count)],
    );
  }
}

typedef DotEstimateRun = QuickChoiceRun;

const dotEstimateScoreVersion = QuickChoiceRun.scoreVersion;
