import '../framework/active_training_clock.dart';
import '../framework/choice_run.dart';
import '../framework/reference_session.dart';
import 'air_traffic_rules.dart';

abstract interface class AirTrafficStore {
  Future<AirTrafficSession?> activeAirTraffic();
  Future<AirTrafficSession?> latestAirTraffic();
  Future<AirTrafficSession> startAirTraffic({
    required int seed,
    required AirTrafficTier tier,
  });
  Future<AirTrafficSession> saveAirTraffic(
    AirTrafficSession previous,
    String action, {
    required int activeMs,
  });
  Future<AirTrafficSession> saveAirTrafficTime(
    AirTrafficSession previous,
    int activeMs,
  );
  Future<void> discardAirTraffic(AirTrafficSession session);
}

final class AirTrafficConflict implements Exception {
  const AirTrafficConflict();
}

final class AirTrafficSession
    implements
        OrderedReferenceSession<AirTrafficSession>,
        RoundCheckpoint<AirTrafficRun> {
  AirTrafficSession({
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
        seed > AirTrafficDeck.maxSeed ||
        actions.length > maxActions(tier) ||
        activeMs < 0 ||
        activeMs > ActiveTrainingClock.maxMilliseconds ||
        (completion != null &&
            (completion < 0 || completion > 253402300799999)) ||
        replay().complete != (completion != null)) {
      throw const FormatException('Invalid Air Traffic checkpoint.');
    }
  }

  /// Each puzzle allows the edit budget, a check and an advance.
  static int maxActions(AirTrafficTier tier) =>
      tier.rounds * (AirTrafficRun.editLimit + 2) - 1;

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

  factory AirTrafficSession.decode(Map<String, dynamic> row) {
    final id = row['id'];
    final seed = row['seed'];
    final tier = AirTrafficTier.values
        .where((tier) => tier.name == row['tier'])
        .firstOrNull;
    final actions = row['actions'];
    final time = row['activeMs'];
    final completion = row['completedMs'];
    if (row.length != _fields.length ||
        !_fields.every(row.containsKey) ||
        row['game'] != AirTrafficDeck.gameId ||
        row['generatorVersion'] != AirTrafficDeck.generatorVersion ||
        row['scoreVersion'] != AirTrafficRun.scoreVersion ||
        id is! String ||
        seed is! int ||
        tier == null ||
        actions is! String ||
        row['revision'] is! int ||
        row['revision'] != actions.length ||
        time is! int ||
        (completion != null && completion is! int)) {
      throw const FormatException('Unsupported Air Traffic checkpoint.');
    }
    return AirTrafficSession(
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
  final AirTrafficTier tier;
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
  AirTrafficRun replay() {
    final run = AirTrafficRun(AirTrafficDeck(seed: seed, tier: tier));
    for (var index = 0; index < actions.length; index++) {
      if (!run.apply(actions[index])) {
        throw const FormatException('Invalid Air Traffic action history.');
      }
    }
    return run;
  }

  AirTrafficSession advance(String action, int at, int measuredMs) {
    final run = replay();
    if (!run.apply(action)) throw const AirTrafficConflict();
    return AirTrafficSession(
      id: id,
      seed: seed,
      tier: tier,
      actions: actions + action,
      activeMs: _checkedTime(measuredMs),
      completedMs: run.complete ? at : null,
    );
  }

  AirTrafficSession withActiveTime(int measuredMs) => AirTrafficSession(
    id: id,
    seed: seed,
    tier: tier,
    actions: actions,
    activeMs: _checkedTime(measuredMs),
  );

  int _checkedTime(int measuredMs) {
    if (completedMs != null || measuredMs < activeMs) {
      throw const AirTrafficConflict();
    }
    return measuredMs;
  }

  @override
  bool isPrefixOf(AirTrafficSession other) =>
      id == other.id &&
      seed == other.seed &&
      tier == other.tier &&
      other.actions.startsWith(actions);

  @override
  Map<String, Object?> toRow() => {
    'game': AirTrafficDeck.gameId,
    'id': id,
    'seed': seed,
    'tier': tier.name,
    'actions': actions,
    'revision': revision,
    'generatorVersion': AirTrafficDeck.generatorVersion,
    'scoreVersion': AirTrafficRun.scoreVersion,
    'completedMs': completedMs,
    'activeMs': activeMs,
  };
}
