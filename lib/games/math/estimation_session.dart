import '../framework/active_training_clock.dart';
import '../framework/choice_run.dart';
import '../framework/reference_session.dart';
import 'estimation_rules.dart';

abstract interface class EstimationStore {
  Future<EstimationSession?> activeEstimation();
  Future<EstimationSession?> latestEstimation();
  Future<EstimationSession> startEstimation({
    required int seed,
    required EstimationTier tier,
  });
  Future<EstimationSession> saveEstimation(
    EstimationSession previous,
    String action, {
    required int activeMs,
  });
  Future<EstimationSession> saveEstimationTime(
    EstimationSession previous,
    int activeMs,
  );
  Future<void> discardEstimation(EstimationSession session);
}

final class EstimationConflict implements Exception {
  const EstimationConflict();
}

final class EstimationSession
    implements
        OrderedReferenceSession<EstimationSession>,
        RoundCheckpoint<EstimationRun> {
  EstimationSession({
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
        seed > EstimationDeck.maxSeed ||
        actions.length > 2 * tier.rounds - 1 ||
        activeMs < 0 ||
        activeMs > ActiveTrainingClock.maxMilliseconds ||
        (completion != null &&
            (completion < 0 || completion > 253402300799999)) ||
        replay().complete != (completion != null)) {
      throw const FormatException('Invalid Estimation checkpoint.');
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

  factory EstimationSession.decode(Map<String, dynamic> row) {
    final id = row['id'];
    final seed = row['seed'];
    final tier = EstimationTier.values
        .where((tier) => tier.name == row['tier'])
        .firstOrNull;
    final actions = row['actions'];
    final time = row['activeMs'];
    final completion = row['completedMs'];
    if (row.length != _fields.length ||
        !_fields.every(row.containsKey) ||
        row['game'] != EstimationDeck.gameId ||
        row['generatorVersion'] != EstimationDeck.generatorVersion ||
        row['scoreVersion'] != EstimationRun.scoreVersion ||
        id is! String ||
        seed is! int ||
        tier == null ||
        actions is! String ||
        row['revision'] is! int ||
        row['revision'] != actions.length ||
        time is! int ||
        (completion != null && completion is! int)) {
      throw const FormatException('Unsupported Estimation checkpoint.');
    }
    return EstimationSession(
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
  final EstimationTier tier;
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
  EstimationRun replay() {
    final run = EstimationRun(EstimationDeck(seed: seed, tier: tier));
    for (var index = 0; index < actions.length; index++) {
      if (!run.apply(actions[index])) {
        throw const FormatException('Invalid Estimation action history.');
      }
    }
    return run;
  }

  EstimationSession advance(String action, int at, int measuredMs) {
    final run = replay();
    if (!run.apply(action)) throw const EstimationConflict();
    return EstimationSession(
      id: id,
      seed: seed,
      tier: tier,
      actions: actions + action,
      activeMs: _checkedTime(measuredMs),
      completedMs: run.complete ? at : null,
    );
  }

  EstimationSession withActiveTime(int measuredMs) => EstimationSession(
    id: id,
    seed: seed,
    tier: tier,
    actions: actions,
    activeMs: _checkedTime(measuredMs),
  );

  int _checkedTime(int measuredMs) {
    if (completedMs != null || measuredMs < activeMs) {
      throw const EstimationConflict();
    }
    return measuredMs;
  }

  @override
  bool isPrefixOf(EstimationSession other) =>
      id == other.id &&
      seed == other.seed &&
      tier == other.tier &&
      other.actions.startsWith(actions);

  @override
  Map<String, Object?> toRow() => {
    'game': EstimationDeck.gameId,
    'id': id,
    'seed': seed,
    'tier': tier.name,
    'actions': actions,
    'revision': revision,
    'generatorVersion': EstimationDeck.generatorVersion,
    'scoreVersion': EstimationRun.scoreVersion,
    'completedMs': completedMs,
    'activeMs': activeMs,
  };
}
