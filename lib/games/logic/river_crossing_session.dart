import '../framework/active_training_clock.dart';
import '../framework/choice_run.dart';
import '../framework/reference_session.dart';
import 'river_crossing_rules.dart';

abstract interface class RiverCrossingStore {
  Future<RiverCrossingSession?> activeRiverCrossing();
  Future<RiverCrossingSession?> latestRiverCrossing();
  Future<RiverCrossingSession> startRiverCrossing({
    required int seed,
    required RiverCrossingTier tier,
  });
  Future<RiverCrossingSession> saveRiverCrossing(
    RiverCrossingSession previous,
    String action, {
    required int activeMs,
  });
  Future<RiverCrossingSession> saveRiverCrossingTime(
    RiverCrossingSession previous,
    int activeMs,
  );
  Future<void> discardRiverCrossing(RiverCrossingSession session);
}

final class RiverCrossingConflict implements Exception {
  const RiverCrossingConflict();
}

final class RiverCrossingSession
    implements
        OrderedReferenceSession<RiverCrossingSession>,
        RoundCheckpoint<RiverCrossingRun> {
  RiverCrossingSession({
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
        seed > RiverCrossingDeck.maxSeed ||
        actions.length > maxActions ||
        activeMs < 0 ||
        activeMs > ActiveTrainingClock.maxMilliseconds ||
        (completion != null &&
            (completion < 0 || completion > 253402300799999)) ||
        replay().complete != (completion != null)) {
      throw const FormatException('Invalid River Crossing checkpoint.');
    }
  }

  static const maxActions = 1024;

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

  factory RiverCrossingSession.decode(Map<String, dynamic> row) {
    final id = row['id'];
    final seed = row['seed'];
    final tier = RiverCrossingTier.values
        .where((tier) => tier.name == row['tier'])
        .firstOrNull;
    final actions = row['actions'];
    final time = row['activeMs'];
    final completion = row['completedMs'];
    if (row.length != _fields.length ||
        !_fields.every(row.containsKey) ||
        row['game'] != RiverCrossingDeck.gameId ||
        row['generatorVersion'] != RiverCrossingDeck.generatorVersion ||
        row['scoreVersion'] != RiverCrossingRun.scoreVersion ||
        id is! String ||
        seed is! int ||
        tier == null ||
        actions is! String ||
        row['revision'] is! int ||
        row['revision'] != actions.length ||
        time is! int ||
        (completion != null && completion is! int)) {
      throw const FormatException('Unsupported River Crossing checkpoint.');
    }
    return RiverCrossingSession(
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
  final RiverCrossingTier tier;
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
  bool get canEdit => completedMs == null && revision < maxActions;

  @override
  RiverCrossingRun replay() {
    final run = RiverCrossingRun(RiverCrossingDeck(seed: seed, tier: tier));
    for (var index = 0; index < actions.length; index++) {
      if (!run.apply(actions[index])) {
        throw const FormatException('Invalid River Crossing action history.');
      }
    }
    return run;
  }

  RiverCrossingSession advance(String action, int at, int measuredMs) {
    final run = replay();
    if (!canEdit || !run.apply(action)) throw const RiverCrossingConflict();
    return RiverCrossingSession(
      id: id,
      seed: seed,
      tier: tier,
      actions: actions + action,
      activeMs: _checkedTime(measuredMs),
      completedMs: run.complete ? at : null,
    );
  }

  RiverCrossingSession withActiveTime(int measuredMs) => RiverCrossingSession(
    id: id,
    seed: seed,
    tier: tier,
    actions: actions,
    activeMs: _checkedTime(measuredMs),
  );

  int _checkedTime(int measuredMs) {
    if (completedMs != null || measuredMs < activeMs) {
      throw const RiverCrossingConflict();
    }
    return measuredMs;
  }

  @override
  bool isPrefixOf(RiverCrossingSession other) =>
      id == other.id &&
      seed == other.seed &&
      tier == other.tier &&
      other.actions.startsWith(actions);

  @override
  Map<String, Object?> toRow() => {
    'game': RiverCrossingDeck.gameId,
    'id': id,
    'seed': seed,
    'tier': tier.name,
    'actions': actions,
    'revision': revision,
    'generatorVersion': RiverCrossingDeck.generatorVersion,
    'scoreVersion': RiverCrossingRun.scoreVersion,
    'completedMs': completedMs,
    'activeMs': activeMs,
  };
}
