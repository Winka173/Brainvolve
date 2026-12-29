import '../framework/seeded_random.dart';

enum MemoryTier {
  starter(side: 3, targets: 3, exposure: Duration(milliseconds: 2800)),
  standard(side: 4, targets: 5, exposure: Duration(milliseconds: 3200)),
  advanced(side: 5, targets: 7, exposure: Duration(milliseconds: 3600));

  const MemoryTier({
    required this.side,
    required this.targets,
    required this.exposure,
  });

  final int side;
  final int targets;
  final Duration exposure;
}

final class MemoryBoard {
  const MemoryBoard._(this.tier, this.targets);

  static const generatorVersion = 1;
  static const maxSeed = SeededRandom.maxSeed;

  factory MemoryBoard.generate({required MemoryTier tier, required int seed}) {
    RangeError.checkValueInInterval(seed, 1, maxSeed, 'seed');

    final random = SeededRandom(seed);
    final positions = List.generate(tier.side * tier.side, (index) => index);
    for (var index = 0; index < tier.targets; index++) {
      final swap = index + random.next(positions.length - index);
      final position = positions[index];
      positions[index] = positions[swap];
      positions[swap] = position;
    }
    return MemoryBoard._(tier, Set.unmodifiable(positions.take(tier.targets)));
  }

  final MemoryTier tier;
  final Set<int> targets;

  int get size => tier.side * tier.side;

  MemoryRoundResult score(Set<int> selected) {
    for (final cell in selected) {
      RangeError.checkValueInInterval(cell, 0, size - 1, 'cell');
    }
    final hits = selected.intersection(targets).length;
    return MemoryRoundResult(
      hits: hits,
      falsePositives: selected.length - hits,
      targetCount: targets.length,
    );
  }
}

final class MemoryRoundResult {
  const MemoryRoundResult._(this.hits, this.falsePositives, this.targetCount);

  factory MemoryRoundResult({
    required int hits,
    required int falsePositives,
    required int targetCount,
  }) {
    RangeError.checkValueInInterval(
      targetCount,
      1,
      MemoryTier.advanced.targets,
    );
    RangeError.checkValueInInterval(hits, 0, targetCount);
    RangeError.checkValueInInterval(falsePositives, 0, 25 - targetCount);
    return MemoryRoundResult._(hits, falsePositives, targetCount);
  }

  static const scoreVersion = 1;

  final int hits;
  final int falsePositives;
  final int targetCount;

  int get points =>
      ((hits - falsePositives).clamp(0, targetCount) * 100 / targetCount)
          .round();
}

final class MemoryRun {
  MemoryRun({required this.seed, required this.tier}) {
    RangeError.checkValueInInterval(seed, 1, MemoryBoard.maxSeed, 'seed');
  }

  static const roundCount = 5;

  final int seed;
  final MemoryTier tier;
  final List<MemoryRoundResult> _results = [];

  int get completedRounds => _results.length;

  /// Whether each finished round was perfect, oldest first.
  List<bool> get perfectRounds => [
    for (final result in _results) result.points == 100,
  ];
  bool get isComplete => completedRounds == roundCount;
  int get score => _results.fold(0, (total, result) => total + result.points);
  int get hits => _results.fold(0, (total, result) => total + result.hits);
  int get targetCount =>
      _results.fold(0, (total, result) => total + result.targetCount);
  int get falsePositives =>
      _results.fold(0, (total, result) => total + result.falsePositives);

  MemoryBoard get board {
    if (isComplete) throw StateError('This run is complete.');
    final roundSeed =
        (seed - 1 + completedRounds * 104729) % MemoryBoard.maxSeed + 1;
    return MemoryBoard.generate(tier: tier, seed: roundSeed);
  }

  MemoryRoundResult submit(Set<int> selection) {
    final result = board.score(selection);
    _results.add(result);
    return result;
  }
}
