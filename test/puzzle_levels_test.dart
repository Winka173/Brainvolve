import 'package:cognivia/games/framework/puzzle_levels.dart';
import 'package:cognivia/games/framework/seeded_random.dart';
import 'package:cognivia/games/problem_solving/water_sort_rules.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('level seeds are in range, distinct and stable', () {
    final seeds = {for (var l = 1; l <= puzzleLevelCount; l++) puzzleSeed(l)};
    expect(seeds.length, puzzleLevelCount);
    for (var l = 1; l <= puzzleLevelCount; l++) {
      final seed = puzzleSeed(l);
      expect(seed, inInclusiveRange(0, SeededRandom.maxSeed - 1));
      expect(puzzleSeed(l), seed);
    }
  });

  test('ramp rises and reaches the top', () {
    expect(puzzleRamp(1), lessThan(0.05));
    expect(puzzleRamp(450), greaterThan(puzzleRamp(100)));
    expect(puzzleRamp(950), 1.0);
    var previous = 0.0;
    for (var l = 1; l <= puzzleLevelCount; l++) {
      final r = puzzleRamp(l);
      expect(r, greaterThanOrEqualTo(previous - 0.001));
      expect(r, inInclusiveRange(0.0, 1.0));
      previous = r;
    }
  });

  test('tier index climbs with level within bounds', () {
    expect(puzzleTierIndex(1, 3), 0);
    expect(puzzleTierIndex(999, 3), 2);
    expect(puzzleTierIndex(1, 1), 0);
    expect(puzzleTierIndex(999, 1), 0);
  });

  test('highest open level walks past finished ones', () {
    expect(highestOpenLevel(const {}), 1);
    expect(highestOpenLevel(const {1, 2, 3}), 4);
    expect(highestOpenLevel(const {2}), 1);
    expect(highestOpenLevel({for (var l = 1; l < 999; l++) l}), 999);
  });

  test('codec round-trips and drops junk', () {
    expect(
      PuzzleLevelProgressCodec.decode(
        PuzzleLevelProgressCodec.encode({3, 1, 2}),
      ),
      {1, 2, 3},
    );
    expect(PuzzleLevelProgressCodec.decode(null), isEmpty);
    expect(PuzzleLevelProgressCodec.decode('not json'), isEmpty);
    expect(PuzzleLevelProgressCodec.decode('[0, 1000, 5, "x"]'), {5});
  });

  test('ramped seeds climb inside a tier by measured difficulty', () {
    // Water Sort, measured by its solution length.
    double hard(int seed, int tier) => WaterPuzzle.generate(
      seed: seed,
      tier: WaterTier.values[tier],
    ).solution.length.toDouble();
    final first = [
      for (var l = 1; l <= 40; l++) l,
    ].where((l) => puzzleTierIndex(l, 3) == puzzleTierIndex(1, 3));
    final early = first
        .take(5)
        .map((l) => hard(rampedPuzzleSeed(l, 3, hard), 0));
    final late = first
        .toList()
        .reversed
        .take(5)
        .map((l) => hard(rampedPuzzleSeed(l, 3, hard), 0));
    double mean(Iterable<double> v) => v.reduce((a, b) => a + b) / v.length;
    expect(mean(late), greaterThanOrEqualTo(mean(early)));
    expect(rampedPuzzleSeed(7, 3, hard), rampedPuzzleSeed(7, 3, hard));
    expect(rampedPuzzleSeed(7, 3, null), puzzleSeed(7));
    expect(puzzleProgressInTier(1, 3), inInclusiveRange(0.0, 1.0));
  });

  test('stars codec keeps valid levels only', () {
    expect(LevelStarsCodec.decode(LevelStarsCodec.encode({3: 2, 1: 3})), {
      1: 3,
      3: 2,
    });
    expect(LevelStarsCodec.decode('{"0":3,"5":9,"7":2,"x":1}'), {7: 2});
  });
}
