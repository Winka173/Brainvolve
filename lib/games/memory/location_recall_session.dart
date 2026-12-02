import '../framework/active_training_clock.dart';
import '../framework/choice_run.dart';
import '../framework/reference_session.dart';
import 'location_recall_rules.dart';

abstract interface class LocationRecallStore {
  Future<LocationRecallSession?> activeLocationRecall();
  Future<LocationRecallSession?> latestLocationRecall();
  Future<LocationRecallSession> startLocationRecall({
    required int seed,
    required LocationRecallTier tier,
  });
  Future<LocationRecallSession> saveLocationRecall(
    LocationRecallSession previous,
    String action, {
    required int activeMs,
  });
  Future<LocationRecallSession> saveLocationRecallTime(
    LocationRecallSession previous,
    int activeMs,
  );
  Future<void> discardLocationRecall(LocationRecallSession session);
}

final class LocationRecallConflict implements Exception {
  const LocationRecallConflict();
}

final class LocationRecallSession
    implements
        OrderedReferenceSession<LocationRecallSession>,
        RoundCheckpoint<LocationRecallRun> {
  LocationRecallSession({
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
        seed > LocationRecallDeck.maxSeed ||
        actions.length > maxActions ||
        activeMs < 0 ||
        activeMs > ActiveTrainingClock.maxMilliseconds ||
        (completion != null &&
            (completion < 0 || completion > 253402300799999)) ||
        replay().complete != (completion != null)) {
      throw const FormatException('Invalid Location Recall checkpoint.');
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

  factory LocationRecallSession.decode(Map<String, dynamic> row) {
    final id = row['id'];
    final seed = row['seed'];
    final tier = LocationRecallTier.values
        .where((tier) => tier.name == row['tier'])
        .firstOrNull;
    final actions = row['actions'];
    final time = row['activeMs'];
    final completion = row['completedMs'];
    if (row.length != _fields.length ||
        !_fields.every(row.containsKey) ||
        row['game'] != LocationRecallDeck.gameId ||
        row['generatorVersion'] != LocationRecallDeck.generatorVersion ||
        row['scoreVersion'] != LocationRecallRun.scoreVersion ||
        id is! String ||
        seed is! int ||
        tier == null ||
        actions is! String ||
        row['revision'] is! int ||
        row['revision'] != actions.length ||
        time is! int ||
        (completion != null && completion is! int)) {
      throw const FormatException('Unsupported Location Recall checkpoint.');
    }
    return LocationRecallSession(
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
  final LocationRecallTier tier;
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
  LocationRecallRun replay() {
    final run = LocationRecallRun(LocationRecallDeck(seed: seed, tier: tier));
    for (var index = 0; index < actions.length; index++) {
      if (!run.apply(actions[index])) {
        throw const FormatException('Invalid Location Recall action history.');
      }
    }
    return run;
  }

  LocationRecallSession advance(String action, int at, int measuredMs) {
    final run = replay();
    if (!canEdit || !run.apply(action)) throw const LocationRecallConflict();
    return LocationRecallSession(
      id: id,
      seed: seed,
      tier: tier,
      actions: actions + action,
      activeMs: _checkedTime(measuredMs),
      completedMs: run.complete ? at : null,
    );
  }

  LocationRecallSession withActiveTime(int measuredMs) => LocationRecallSession(
    id: id,
    seed: seed,
    tier: tier,
    actions: actions,
    activeMs: _checkedTime(measuredMs),
  );

  int _checkedTime(int measuredMs) {
    if (completedMs != null || measuredMs < activeMs) {
      throw const LocationRecallConflict();
    }
    return measuredMs;
  }

  @override
  bool isPrefixOf(LocationRecallSession other) =>
      id == other.id &&
      seed == other.seed &&
      tier == other.tier &&
      other.actions.startsWith(actions);

  @override
  Map<String, Object?> toRow() => {
    'game': LocationRecallDeck.gameId,
    'id': id,
    'seed': seed,
    'tier': tier.name,
    'actions': actions,
    'revision': revision,
    'generatorVersion': LocationRecallDeck.generatorVersion,
    'scoreVersion': LocationRecallRun.scoreVersion,
    'completedMs': completedMs,
    'activeMs': activeMs,
  };
}
