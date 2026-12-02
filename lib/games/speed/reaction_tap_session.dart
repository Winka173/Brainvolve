import '../framework/active_training_clock.dart';
import '../framework/reference_session.dart';
import 'reaction_tap_rules.dart';

abstract interface class ReactionSessionStore {
  Future<ReactionSession?> activeReaction();
  Future<ReactionSession?> latestReactionResult();
  Future<ReactionSession> startReaction({
    required int seed,
    required ReactionTier tier,
    bool measureActiveTime = false,
  });
  Future<ReactionSession> saveReaction(
    ReactionSession previous,
    ReactionResult result, {
    int? activeMs,
  });
  Future<ReactionSession> saveReactionActiveTime(
    ReactionSession previous,
    int activeMs,
  );
  Future<void> discardReaction(ReactionSession session);
}

final class ReactionSessionConflict implements Exception {
  const ReactionSessionConflict();
}

final class ReactionSession
    implements
        OrderedReferenceSession<ReactionSession>,
        MeasuredReferenceSession {
  ReactionSession({
    required this.id,
    required this.seed,
    required this.tier,
    required Iterable<ReactionResult> trials,
    this.completedMs,
    this.activeMs,
  }) : trials = List.unmodifiable(trials) {
    final completion = completedMs;
    if (!_id.hasMatch(id) ||
        seed < 1 ||
        seed > ReactionPlan.maxSeed ||
        revision > tier.rounds ||
        (activeMs != null &&
            (activeMs! < 0 ||
                activeMs! > ActiveTrainingClock.maxMilliseconds)) ||
        (revision == tier.rounds) != (completion != null) ||
        (completion != null &&
            (completion < 0 || completion > 253402300799999)) ||
        this.trials.any((trial) => !ReactionRun.validResult(trial, tier))) {
      throw const FormatException('Invalid Reaction Tap session.');
    }
  }

  static final _id = RegExp(r'^[0-9a-f]{32}$');
  static const _fields = {
    'game',
    'id',
    'seed',
    'tier',
    'revision',
    'generatorVersion',
    'scoreVersion',
    'trials',
    'completedMs',
  };

  factory ReactionSession.decode(Map<String, dynamic> row) {
    final id = row['id'];
    final seed = row['seed'];
    final tier = ReactionTier.values
        .where((tier) => tier.name == row['tier'])
        .firstOrNull;
    final revision = row['revision'];
    final trials = row['trials'];
    final completion = row['completedMs'];
    final hasActiveTime = row.containsKey('activeMs');
    final activeMs = row['activeMs'];
    if (row.length != _fields.length + (hasActiveTime ? 1 : 0) ||
        !_fields.every(row.containsKey) ||
        (hasActiveTime && activeMs is! int) ||
        row['game'] != ReactionPlan.gameId ||
        row['generatorVersion'] != ReactionPlan.generatorVersion ||
        row['scoreVersion'] != ReactionRun.scoreVersion ||
        id is! String ||
        seed is! int ||
        tier == null ||
        revision is! int ||
        trials is! List ||
        revision != trials.length ||
        revision > tier.rounds ||
        (completion != null && completion is! int)) {
      throw const FormatException('Unsupported Reaction Tap session.');
    }
    return ReactionSession(
      id: id,
      seed: seed,
      tier: tier,
      trials: trials.map(_decodeTrial),
      completedMs: completion as int?,
      activeMs: activeMs as int?,
    );
  }

  static ReactionResult _decodeTrial(Object? record) {
    if (record is! List || record.length != 2) {
      throw const FormatException('Invalid Reaction Tap trial.');
    }
    final outcome = ReactionOutcome.values
        .where((value) => value.name == record[0])
        .firstOrNull;
    final duration = record[1];
    if (outcome == null || (duration != null && duration is! int)) {
      throw const FormatException('Invalid Reaction Tap trial.');
    }
    return (
      kind: outcome,
      elapsed: duration == null
          ? null
          : Duration(microseconds: duration as int),
    );
  }

  @override
  final String id;
  final int seed;
  final ReactionTier tier;
  final List<ReactionResult> trials;
  @override
  final int? completedMs;
  @override
  final int? activeMs;
  @override
  int get revision => trials.length;

  ReactionRun replay() {
    final run = ReactionRun(ReactionPlan(seed: seed, tier: tier));
    for (final result in trials) {
      run.record(result);
    }
    return run;
  }

  ReactionSession advance(ReactionResult trial, int nowMs, {int? measuredMs}) {
    if (completedMs != null) throw const ReactionSessionConflict();
    return ReactionSession(
      id: id,
      seed: seed,
      tier: tier,
      trials: [...trials, trial],
      completedMs: revision + 1 == tier.rounds ? nowMs : null,
      activeMs: measuredMs == null ? activeMs : _checkedTime(measuredMs),
    );
  }

  ReactionSession withActiveTime(int measuredMs) {
    if (completedMs != null) throw const ReactionSessionConflict();
    return ReactionSession(
      id: id,
      seed: seed,
      tier: tier,
      trials: trials,
      activeMs: _checkedTime(measuredMs),
    );
  }

  int _checkedTime(int measuredMs) {
    final baseline = activeMs;
    if (baseline == null || measuredMs < baseline) {
      throw const ReactionSessionConflict();
    }
    return measuredMs;
  }

  @override
  bool isPrefixOf(ReactionSession other) {
    if (id != other.id ||
        seed != other.seed ||
        tier != other.tier ||
        revision > other.revision) {
      return false;
    }
    for (var index = 0; index < revision; index++) {
      if (trials[index] != other.trials[index]) return false;
    }
    return true;
  }

  @override
  Map<String, Object?> toRow() => {
    'game': ReactionPlan.gameId,
    'id': id,
    'seed': seed,
    'tier': tier.name,
    'revision': revision,
    'generatorVersion': ReactionPlan.generatorVersion,
    'scoreVersion': ReactionRun.scoreVersion,
    'trials': [
      for (final trial in trials)
        [trial.kind.name, trial.elapsed?.inMicroseconds],
    ],
    'completedMs': completedMs,
    'activeMs': ?activeMs,
  };
}
