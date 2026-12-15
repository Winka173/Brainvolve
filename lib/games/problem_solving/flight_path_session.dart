import '../framework/active_training_clock.dart';
import '../framework/choice_run.dart';
import '../framework/reference_session.dart';
import 'flight_path_rules.dart';

abstract interface class FlightPathStore {
  Future<FlightPathSession?> activeFlightPath();
  Future<FlightPathSession?> latestFlightPath();
  Future<FlightPathSession> startFlightPath({
    required int seed,
    required FlightPathTier tier,
  });
  Future<FlightPathSession> saveFlightPath(
    FlightPathSession previous,
    String action, {
    required int activeMs,
  });
  Future<FlightPathSession> saveFlightPathTime(
    FlightPathSession previous,
    int activeMs,
  );
  Future<void> discardFlightPath(FlightPathSession session);
}

final class FlightPathConflict implements Exception {
  const FlightPathConflict();
}

final class FlightPathSession
    implements
        OrderedReferenceSession<FlightPathSession>,
        RoundCheckpoint<FlightPathRun> {
  FlightPathSession({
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
        seed > FlightPathDeck.maxSeed ||
        actions.length > maxActions(tier) ||
        activeMs < 0 ||
        activeMs > ActiveTrainingClock.maxMilliseconds ||
        (completion != null &&
            (completion < 0 || completion > 253402300799999)) ||
        replay().complete != (completion != null)) {
      throw const FormatException('Invalid Flight Path checkpoint.');
    }
  }

  /// Each puzzle allows the edit budget, a check and an advance.
  static int maxActions(FlightPathTier tier) => tier.rounds * 40;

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

  factory FlightPathSession.decode(Map<String, dynamic> row) {
    final id = row['id'];
    final seed = row['seed'];
    final tier = FlightPathTier.values
        .where((tier) => tier.name == row['tier'])
        .firstOrNull;
    final actions = row['actions'];
    final time = row['activeMs'];
    final completion = row['completedMs'];
    if (row.length != _fields.length ||
        !_fields.every(row.containsKey) ||
        row['game'] != FlightPathDeck.gameId ||
        row['generatorVersion'] != FlightPathDeck.generatorVersion ||
        row['scoreVersion'] != flightPathScoreVersion ||
        id is! String ||
        seed is! int ||
        tier == null ||
        actions is! String ||
        row['revision'] is! int ||
        row['revision'] != actions.length ||
        time is! int ||
        (completion != null && completion is! int)) {
      throw const FormatException('Unsupported Flight Path checkpoint.');
    }
    return FlightPathSession(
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
  final FlightPathTier tier;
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
  FlightPathRun replay() {
    final run = FlightPathRun(FlightPathDeck(seed: seed, tier: tier));
    for (var index = 0; index < actions.length; index++) {
      if (!run.apply(actions[index])) {
        throw const FormatException('Invalid Flight Path action history.');
      }
    }
    return run;
  }

  FlightPathSession advance(String action, int at, int measuredMs) {
    final run = replay();
    if (!run.apply(action)) throw const FlightPathConflict();
    return FlightPathSession(
      id: id,
      seed: seed,
      tier: tier,
      actions: actions + action,
      activeMs: _checkedTime(measuredMs),
      completedMs: run.complete ? at : null,
    );
  }

  FlightPathSession withActiveTime(int measuredMs) => FlightPathSession(
    id: id,
    seed: seed,
    tier: tier,
    actions: actions,
    activeMs: _checkedTime(measuredMs),
  );

  int _checkedTime(int measuredMs) {
    if (completedMs != null || measuredMs < activeMs) {
      throw const FlightPathConflict();
    }
    return measuredMs;
  }

  @override
  bool isPrefixOf(FlightPathSession other) =>
      id == other.id &&
      seed == other.seed &&
      tier == other.tier &&
      other.actions.startsWith(actions);

  @override
  Map<String, Object?> toRow() => {
    'game': FlightPathDeck.gameId,
    'id': id,
    'seed': seed,
    'tier': tier.name,
    'actions': actions,
    'revision': revision,
    'generatorVersion': FlightPathDeck.generatorVersion,
    'scoreVersion': flightPathScoreVersion,
    'completedMs': completedMs,
    'activeMs': activeMs,
  };
}
