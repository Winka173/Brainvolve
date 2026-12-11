import '../framework/active_training_clock.dart';
import '../framework/choice_run.dart';
import '../framework/reference_session.dart';
import 'rhythm_pattern_rules.dart';

abstract interface class RhythmPatternStore {
  Future<RhythmPatternSession?> activeRhythmPattern();
  Future<RhythmPatternSession?> latestRhythmPattern();
  Future<RhythmPatternSession> startRhythmPattern({
    required int seed,
    required RhythmPatternTier tier,
  });
  Future<RhythmPatternSession> saveRhythmPattern(
    RhythmPatternSession previous,
    String action, {
    required int activeMs,
  });
  Future<RhythmPatternSession> saveRhythmPatternTime(
    RhythmPatternSession previous,
    int activeMs,
  );
  Future<void> discardRhythmPattern(RhythmPatternSession session);
}

final class RhythmPatternConflict implements Exception {
  const RhythmPatternConflict();
}

final class RhythmPatternSession
    implements
        OrderedReferenceSession<RhythmPatternSession>,
        RoundCheckpoint<RhythmPatternRun> {
  RhythmPatternSession({
    required this.id,
    required this.seed,
    required this.tier,
    required this.actions,
    required this.activeMs,
    this.completedMs,
  }) {
    final completion = completedMs;
    if (!_id.hasMatch(id) ||
        seed < 1 ||
        seed > RhythmPatternDeck.maxSeed ||
        actions.length > 2 * tier.rounds - 1 ||
        activeMs < 0 ||
        activeMs > ActiveTrainingClock.maxMilliseconds ||
        (completion != null &&
            (completion < 0 || completion > 253402300799999)) ||
        replay().complete != (completion != null)) {
      throw const FormatException('Invalid Rhythm Pattern checkpoint.');
    }
  }

  static final _id = RegExp(r'^[0-9a-f]{32}$');
  static const _fields = {
    'game',
    'id',
    'seed',
    'tier',
    'actions',
    'revision',
    'generatorVersion',
    'scoreVersion',
    'activeMs',
    'completedMs',
  };

  factory RhythmPatternSession.decode(Map<String, dynamic> row) {
    final id = row['id'];
    final seed = row['seed'];
    final tier = RhythmPatternTier.values
        .where((tier) => tier.name == row['tier'])
        .firstOrNull;
    final actions = row['actions'];
    final time = row['activeMs'];
    final completion = row['completedMs'];
    if (row.length != _fields.length ||
        !_fields.every(row.containsKey) ||
        row['game'] != RhythmPatternDeck.gameId ||
        row['generatorVersion'] != RhythmPatternDeck.generatorVersion ||
        row['scoreVersion'] != RhythmPatternRun.scoreVersion ||
        id is! String ||
        seed is! int ||
        tier == null ||
        actions is! String ||
        row['revision'] is! int ||
        row['revision'] != actions.length ||
        time is! int ||
        (completion != null && completion is! int)) {
      throw const FormatException('Unsupported Rhythm Pattern checkpoint.');
    }
    return RhythmPatternSession(
      id: id,
      seed: seed,
      tier: tier,
      actions: actions,
      activeMs: time,
      completedMs: completion as int?,
    );
  }

  @override
  final String id;
  @override
  final int seed;
  final RhythmPatternTier tier;
  @override
  int get tierIndex => tier.index;
  final String actions;
  @override
  final int activeMs;
  @override
  final int? completedMs;
  @override
  int get revision => actions.length;
  @override
  bool get canEdit => completedMs == null;

  @override
  RhythmPatternRun replay() {
    final run = RhythmPatternRun(RhythmPatternDeck(seed: seed, tier: tier));
    for (var index = 0; index < actions.length; index++) {
      if (!run.apply(actions[index])) {
        throw const FormatException('Invalid Rhythm Pattern action history.');
      }
    }
    return run;
  }

  RhythmPatternSession advance(String action, int at, int measuredMs) {
    final run = replay();
    if (!run.apply(action)) throw const RhythmPatternConflict();
    return RhythmPatternSession(
      id: id,
      seed: seed,
      tier: tier,
      actions: actions + action,
      activeMs: _checkedTime(measuredMs),
      completedMs: run.complete ? at : null,
    );
  }

  RhythmPatternSession withActiveTime(int measuredMs) => RhythmPatternSession(
    id: id,
    seed: seed,
    tier: tier,
    actions: actions,
    activeMs: _checkedTime(measuredMs),
  );

  int _checkedTime(int measuredMs) {
    if (completedMs != null || measuredMs < activeMs) {
      throw const RhythmPatternConflict();
    }
    return measuredMs;
  }

  @override
  bool isPrefixOf(RhythmPatternSession other) =>
      id == other.id &&
      seed == other.seed &&
      tier == other.tier &&
      other.actions.startsWith(actions);

  @override
  Map<String, Object?> toRow() => {
    'game': RhythmPatternDeck.gameId,
    'id': id,
    'seed': seed,
    'tier': tier.name,
    'actions': actions,
    'revision': revision,
    'generatorVersion': RhythmPatternDeck.generatorVersion,
    'scoreVersion': RhythmPatternRun.scoreVersion,
    'completedMs': completedMs,
    'activeMs': activeMs,
  };
}
