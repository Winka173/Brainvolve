import 'memory_grid_rules.dart';

abstract interface class MemorySessionStore {
  Future<MemorySession?> active();
  Future<MemorySession?> latestResult();

  Future<MemorySession> start({
    required int seed,
    required MemoryTier tier,
    required bool selfPaced,
  });

  Future<MemorySession> saveAnswer(MemorySession session, Set<int> answer);
  Future<void> discard(MemorySession session);
}

final class MemorySessionConflict implements Exception {
  const MemorySessionConflict();
}

final class MemorySession {
  MemorySession({
    required this.id,
    required this.seed,
    required this.tier,
    required this.selfPaced,
    required Iterable<Set<int>> rounds,
  }) : rounds = List.unmodifiable(rounds.map(Set<int>.unmodifiable)) {
    RangeError.checkValueInInterval(seed, 1, MemoryBoard.maxSeed, 'seed');
    RangeError.checkValueInInterval(
      this.rounds.length,
      0,
      MemoryRun.roundCount,
    );
    for (final answer in this.rounds) {
      for (final cell in answer) {
        RangeError.checkValueInInterval(cell, 0, tier.side * tier.side - 1);
      }
    }
  }

  final String id;
  final int seed;
  final MemoryTier tier;
  final bool selfPaced;
  final List<Set<int>> rounds;

  int get completedRounds => rounds.length;
  bool get isComplete => completedRounds == MemoryRun.roundCount;

  MemoryRun toRun() {
    final run = MemoryRun(seed: seed, tier: tier);
    for (final answer in rounds) {
      run.submit(answer);
    }
    return run;
  }
}
