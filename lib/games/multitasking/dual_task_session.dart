import '../framework/active_training_clock.dart';
import '../framework/reference_session.dart';
import 'dual_task_rules.dart';

abstract interface class DualSessionStore {
  Future<DualSession?> activeDual();
  Future<DualSession?> latestDualResult();
  Future<DualSession> startDual({
    required int seed,
    required DualTier tier,
    required bool timed,
    bool measureActiveTime = false,
  });
  Future<DualSession> saveDual(
    DualSession previous,
    DualResult result, {
    int? activeMs,
  });
  Future<DualSession> saveDualActiveTime(DualSession previous, int activeMs);
  Future<void> discardDual(DualSession session);
}

final class DualSessionConflict implements Exception {
  const DualSessionConflict();
}

final class DualSession
    implements OrderedReferenceSession<DualSession>, MeasuredReferenceSession {
  DualSession({
    required this.id,
    required this.seed,
    required this.tier,
    required this.timed,
    required Iterable<DualResult> rounds,
    this.completedMs,
    this.activeMs,
  }) : rounds = List.unmodifiable(rounds) {
    final completion = completedMs;
    if (!_validId.hasMatch(id) ||
        seed < 1 ||
        seed > DualRun.maxSeed ||
        revision > tier.rounds ||
        (activeMs != null &&
            (activeMs! < 0 ||
                activeMs! > ActiveTrainingClock.maxMilliseconds)) ||
        (revision == tier.rounds) != (completion != null) ||
        (completion != null &&
            (completion < 0 || completion > 253402300799999))) {
      throw const FormatException('Invalid Dual Task session.');
    }
    for (final round in this.rounds) {
      DualRun.validate(round, tier, timed);
    }
  }

  static final _validId = RegExp(r'^[0-9a-f]{32}$');
  static const _fields = {
    'game',
    'id',
    'seed',
    'tier',
    'timed',
    'revision',
    'generatorVersion',
    'scoreVersion',
    'rounds',
    'completedMs',
  };

  factory DualSession.decode(Map<String, dynamic> row) {
    final id = row['id'];
    final seed = row['seed'];
    final tier = DualTier.values
        .where((tier) => tier.name == row['tier'])
        .firstOrNull;
    final timed = row['timed'];
    final revision = row['revision'];
    final rounds = row['rounds'];
    final completion = row['completedMs'];
    final hasActiveTime = row.containsKey('activeMs');
    final activeMs = row['activeMs'];
    if (row.length != _fields.length + (hasActiveTime ? 1 : 0) ||
        !_fields.every(row.containsKey) ||
        (hasActiveTime && activeMs is! int) ||
        row['game'] != DualRun.gameId ||
        row['generatorVersion'] != DualRun.generatorVersion ||
        row['scoreVersion'] != DualRun.scoreVersion ||
        id is! String ||
        seed is! int ||
        tier == null ||
        timed is! bool ||
        revision is! int ||
        rounds is! List ||
        revision != rounds.length ||
        revision > tier.rounds ||
        (completion != null && completion is! int)) {
      throw const FormatException('Unsupported Dual Task session.');
    }
    return DualSession(
      id: id,
      seed: seed,
      tier: tier,
      timed: timed,
      rounds: rounds.map(_decodeRound),
      completedMs: completion as int?,
      activeMs: activeMs as int?,
    );
  }

  static DualResult _decodeRound(Object? entry) {
    if (entry case [
      final int? left,
      final int? leftMs,
      final int? right,
      final int? rightMs,
    ]) {
      return (
        spatial: DualAttempt(left, latencyMs: leftMs),
        number: DualAttempt(right, latencyMs: rightMs),
      );
    }
    throw const FormatException('Invalid Dual Task attempt.');
  }

  @override
  final String id;
  final int seed;
  final DualTier tier;
  final bool timed;
  final List<DualResult> rounds;

  @override
  final int? completedMs;
  @override
  final int? activeMs;

  @override
  int get revision => rounds.length;

  DualRun replay() {
    final run = DualRun(seed: seed, tier: tier, timed: timed);
    for (final result in rounds) {
      run.record(result);
    }
    return run;
  }

  DualSession advance(DualResult result, int now, {int? measuredMs}) {
    if (completedMs != null) throw const DualSessionConflict();
    return DualSession(
      id: id,
      seed: seed,
      tier: tier,
      timed: timed,
      rounds: [...rounds, result],
      completedMs: revision + 1 == tier.rounds ? now : null,
      activeMs: measuredMs == null ? activeMs : _checkedTime(measuredMs),
    );
  }

  DualSession withActiveTime(int measuredMs) {
    if (completedMs != null) throw const DualSessionConflict();
    return DualSession(
      id: id,
      seed: seed,
      tier: tier,
      timed: timed,
      rounds: rounds,
      activeMs: _checkedTime(measuredMs),
    );
  }

  int _checkedTime(int measuredMs) {
    final baseline = activeMs;
    if (baseline == null || measuredMs < baseline) {
      throw const DualSessionConflict();
    }
    return measuredMs;
  }

  @override
  bool isPrefixOf(DualSession other) {
    if (id != other.id ||
        seed != other.seed ||
        tier != other.tier ||
        timed != other.timed ||
        revision > other.revision) {
      return false;
    }
    for (var index = 0; index < revision; index++) {
      if (rounds[index] != other.rounds[index]) return false;
    }
    return true;
  }

  @override
  Map<String, Object?> toRow() => {
    'game': DualRun.gameId,
    'id': id,
    'seed': seed,
    'tier': tier.name,
    'timed': timed,
    'revision': revision,
    'generatorVersion': DualRun.generatorVersion,
    'scoreVersion': DualRun.scoreVersion,
    'rounds': [
      for (final result in rounds)
        [
          result.spatial.choice,
          result.spatial.latencyMs,
          result.number.choice,
          result.number.latencyMs,
        ],
    ],
    'completedMs': completedMs,
    'activeMs': ?activeMs,
  };
}
