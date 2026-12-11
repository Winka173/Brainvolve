import '../framework/active_training_clock.dart';
import '../framework/choice_run.dart';
import '../framework/reference_session.dart';
import 'traffic_control_rules.dart';

abstract interface class TrafficControlStore {
  Future<TrafficControlSession?> activeTrafficControl();
  Future<TrafficControlSession?> latestTrafficControl();
  Future<TrafficControlSession> startTrafficControl({
    required int seed,
    required TrafficControlTier tier,
  });
  Future<TrafficControlSession> saveTrafficControl(
    TrafficControlSession previous,
    String action, {
    required int activeMs,
  });
  Future<TrafficControlSession> saveTrafficControlTime(
    TrafficControlSession previous,
    int activeMs,
  );
  Future<void> discardTrafficControl(TrafficControlSession session);
}

final class TrafficControlConflict implements Exception {
  const TrafficControlConflict();
}

final class TrafficControlSession
    implements
        OrderedReferenceSession<TrafficControlSession>,
        RoundCheckpoint<TrafficControlRun> {
  TrafficControlSession({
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
        seed > TrafficControlDeck.maxSeed ||
        actions.length > maxActions(tier) ||
        activeMs < 0 ||
        activeMs > ActiveTrainingClock.maxMilliseconds ||
        (completion != null &&
            (completion < 0 || completion > 253402300799999)) ||
        replay().complete != (completion != null)) {
      throw const FormatException('Invalid Traffic Control checkpoint.');
    }
  }

  /// Each puzzle allows the edit budget, a check and an advance.
  static int maxActions(TrafficControlTier tier) =>
      tier.rounds * (TrafficControlRun.editLimit + 2) - 1;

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

  factory TrafficControlSession.decode(Map<String, dynamic> row) {
    final id = row['id'];
    final seed = row['seed'];
    final tier = TrafficControlTier.values
        .where((tier) => tier.name == row['tier'])
        .firstOrNull;
    final actions = row['actions'];
    final time = row['activeMs'];
    final completion = row['completedMs'];
    if (row.length != _fields.length ||
        !_fields.every(row.containsKey) ||
        row['game'] != TrafficControlDeck.gameId ||
        row['generatorVersion'] != TrafficControlDeck.generatorVersion ||
        row['scoreVersion'] != TrafficControlRun.scoreVersion ||
        id is! String ||
        seed is! int ||
        tier == null ||
        actions is! String ||
        row['revision'] is! int ||
        row['revision'] != actions.length ||
        time is! int ||
        (completion != null && completion is! int)) {
      throw const FormatException('Unsupported Traffic Control checkpoint.');
    }
    return TrafficControlSession(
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
  final TrafficControlTier tier;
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
  TrafficControlRun replay() {
    final run = TrafficControlRun(TrafficControlDeck(seed: seed, tier: tier));
    for (var index = 0; index < actions.length; index++) {
      if (!run.apply(actions[index])) {
        throw const FormatException('Invalid Traffic Control action history.');
      }
    }
    return run;
  }

  TrafficControlSession advance(String action, int at, int measuredMs) {
    final run = replay();
    if (!run.apply(action)) throw const TrafficControlConflict();
    return TrafficControlSession(
      id: id,
      seed: seed,
      tier: tier,
      actions: actions + action,
      activeMs: _checkedTime(measuredMs),
      completedMs: run.complete ? at : null,
    );
  }

  TrafficControlSession withActiveTime(int measuredMs) => TrafficControlSession(
    id: id,
    seed: seed,
    tier: tier,
    actions: actions,
    activeMs: _checkedTime(measuredMs),
  );

  int _checkedTime(int measuredMs) {
    if (completedMs != null || measuredMs < activeMs) {
      throw const TrafficControlConflict();
    }
    return measuredMs;
  }

  @override
  bool isPrefixOf(TrafficControlSession other) =>
      id == other.id &&
      seed == other.seed &&
      tier == other.tier &&
      other.actions.startsWith(actions);

  @override
  Map<String, Object?> toRow() => {
    'game': TrafficControlDeck.gameId,
    'id': id,
    'seed': seed,
    'tier': tier.name,
    'actions': actions,
    'revision': revision,
    'generatorVersion': TrafficControlDeck.generatorVersion,
    'scoreVersion': TrafficControlRun.scoreVersion,
    'completedMs': completedMs,
    'activeMs': activeMs,
  };
}
