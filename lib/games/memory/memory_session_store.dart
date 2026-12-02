import '../framework/active_training_clock.dart';
import 'memory_grid_rules.dart';

abstract interface class MemorySessionStore {
  Future<MemorySession?> active();
  Future<MemorySession?> latestResult();
  Future<List<MemorySession>> recentSelfPacedResults({required int limit});

  Future<MemorySession> start({
    required int seed,
    required MemoryTier tier,
    required bool selfPaced,
    bool measureActiveTime = false,
  });

  Future<MemorySession> saveAnswer(
    MemorySession session,
    Set<int> answer, {
    int? activeMs,
  });
  Future<MemorySession> saveActiveTime(MemorySession session, int activeMs);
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
    this.activeMs,
  }) : rounds = List.unmodifiable(rounds.map(Set<int>.unmodifiable)) {
    if (!_validId.hasMatch(id)) throw ArgumentError.value(id, 'id');
    RangeError.checkValueInInterval(seed, 1, MemoryBoard.maxSeed, 'seed');
    if (activeMs case final milliseconds?) {
      RangeError.checkValueInInterval(
        milliseconds,
        0,
        ActiveTrainingClock.maxMilliseconds,
        'activeMs',
      );
    }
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

  static const gameId = 'MEM01';
  static final _validId = RegExp(r'^[0-9a-f]{32}$');

  factory MemorySession.decode({
    required String id,
    required int seed,
    required String tier,
    required bool selfPaced,
    required Object? generatorVersion,
    required Object? scoreVersion,
    required Object? rounds,
    Object? activeMs,
  }) {
    if (generatorVersion != MemoryBoard.generatorVersion ||
        scoreVersion != MemoryRoundResult.scoreVersion ||
        rounds is! List ||
        rounds.length > MemoryRun.roundCount ||
        (activeMs != null && activeMs is! int)) {
      throw const FormatException('Unsupported Memory Grid checkpoint.');
    }
    final selections = <Set<int>>[];
    for (final answer in rounds) {
      if (answer is! List ||
          answer.length > 25 ||
          answer.any((cell) => cell is! int)) {
        throw const FormatException('Invalid saved selection.');
      }
      final cells = answer.cast<int>().toSet();
      if (cells.length != answer.length) {
        throw const FormatException('Duplicate cell in saved selection.');
      }
      selections.add(cells);
    }
    try {
      return MemorySession(
        id: id,
        seed: seed,
        tier: MemoryTier.values.byName(tier),
        selfPaced: selfPaced,
        rounds: selections,
        activeMs: activeMs as int?,
      );
    } on ArgumentError {
      throw const FormatException('Invalid saved Memory Grid session.');
    }
  }

  final String id;
  final int seed;
  final MemoryTier tier;
  final bool selfPaced;
  final List<Set<int>> rounds;
  final int? activeMs;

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
