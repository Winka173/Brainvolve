import '../framework/active_training_clock.dart';
import '../framework/choice_run.dart';
import '../framework/reference_session.dart';
import 'trail_connect_rules.dart';

abstract interface class TrailConnectStore {
  Future<TrailConnectSession?> activeTrailConnect();
  Future<TrailConnectSession?> latestTrailConnect();
  Future<TrailConnectSession> startTrailConnect({
    required int seed,
    required TrailConnectTier tier,
  });
  Future<TrailConnectSession> saveTrailConnect(
    TrailConnectSession previous,
    String action, {
    required int activeMs,
  });
  Future<TrailConnectSession> saveTrailConnectTime(
    TrailConnectSession previous,
    int activeMs,
  );
  Future<void> discardTrailConnect(TrailConnectSession session);
}

final class TrailConnectConflict implements Exception {
  const TrailConnectConflict();
}

final class TrailConnectSession
    implements
        OrderedReferenceSession<TrailConnectSession>,
        RoundCheckpoint<TrailConnectRun> {
  TrailConnectSession({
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
        seed > TrailConnectDeck.maxSeed ||
        actions.length >
            tier.rounds * (tier.targets * (tier.targets + tier.decoys) + 1) -
                1 ||
        activeMs < 0 ||
        activeMs > ActiveTrainingClock.maxMilliseconds ||
        (completion != null &&
            (completion < 0 || completion > 253402300799999)) ||
        replay().complete != (completion != null)) {
      throw const FormatException('Invalid Trail Connect checkpoint.');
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

  factory TrailConnectSession.decode(Map<String, dynamic> row) {
    final id = row['id'];
    final seed = row['seed'];
    final tier = TrailConnectTier.values
        .where((tier) => tier.name == row['tier'])
        .firstOrNull;
    final actions = row['actions'];
    final time = row['activeMs'];
    final completion = row['completedMs'];
    if (row.length != _fields.length ||
        !_fields.every(row.containsKey) ||
        row['game'] != TrailConnectDeck.gameId ||
        row['generatorVersion'] != TrailConnectDeck.generatorVersion ||
        row['scoreVersion'] != TrailConnectRun.scoreVersion ||
        id is! String ||
        seed is! int ||
        tier == null ||
        actions is! String ||
        row['revision'] is! int ||
        row['revision'] != actions.length ||
        time is! int ||
        (completion != null && completion is! int)) {
      throw const FormatException('Unsupported Trail Connect checkpoint.');
    }
    return TrailConnectSession(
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
  final TrailConnectTier tier;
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
  TrailConnectRun replay() {
    final run = TrailConnectRun(TrailConnectDeck(seed: seed, tier: tier));
    for (var index = 0; index < actions.length; index++) {
      if (!run.apply(actions[index])) {
        throw const FormatException('Invalid Trail Connect action history.');
      }
    }
    return run;
  }

  TrailConnectSession advance(String action, int at, int measuredMs) {
    final run = replay();
    if (!run.apply(action)) throw const TrailConnectConflict();
    return TrailConnectSession(
      id: id,
      seed: seed,
      tier: tier,
      actions: actions + action,
      activeMs: _checkedTime(measuredMs),
      completedMs: run.complete ? at : null,
    );
  }

  TrailConnectSession withActiveTime(int measuredMs) => TrailConnectSession(
    id: id,
    seed: seed,
    tier: tier,
    actions: actions,
    activeMs: _checkedTime(measuredMs),
  );

  int _checkedTime(int measuredMs) {
    if (completedMs != null || measuredMs < activeMs) {
      throw const TrailConnectConflict();
    }
    return measuredMs;
  }

  @override
  bool isPrefixOf(TrailConnectSession other) =>
      id == other.id &&
      seed == other.seed &&
      tier == other.tier &&
      other.actions.startsWith(actions);

  @override
  Map<String, Object?> toRow() => {
    'game': TrailConnectDeck.gameId,
    'id': id,
    'seed': seed,
    'tier': tier.name,
    'actions': actions,
    'revision': revision,
    'generatorVersion': TrailConnectDeck.generatorVersion,
    'scoreVersion': TrailConnectRun.scoreVersion,
    'completedMs': completedMs,
    'activeMs': activeMs,
  };
}
