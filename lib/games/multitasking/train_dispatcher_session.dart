import '../framework/active_training_clock.dart';
import '../framework/choice_run.dart';
import '../framework/reference_session.dart';
import 'train_dispatcher_rules.dart';

abstract interface class TrainDispatcherStore {
  Future<TrainDispatcherSession?> activeTrainDispatcher();
  Future<TrainDispatcherSession?> latestTrainDispatcher();
  Future<TrainDispatcherSession> startTrainDispatcher({
    required int seed,
    required TrainDispatcherTier tier,
  });
  Future<TrainDispatcherSession> saveTrainDispatcher(
    TrainDispatcherSession previous,
    String action, {
    required int activeMs,
  });
  Future<TrainDispatcherSession> saveTrainDispatcherTime(
    TrainDispatcherSession previous,
    int activeMs,
  );
  Future<void> discardTrainDispatcher(TrainDispatcherSession session);
}

final class TrainDispatcherConflict implements Exception {
  const TrainDispatcherConflict();
}

final class TrainDispatcherSession
    implements
        OrderedReferenceSession<TrainDispatcherSession>,
        RoundCheckpoint<TrainDispatcherRun> {
  TrainDispatcherSession({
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
        seed > TrainDispatcherDeck.maxSeed ||
        actions.length > maxActions(tier) ||
        activeMs < 0 ||
        activeMs > ActiveTrainingClock.maxMilliseconds ||
        (completion != null &&
            (completion < 0 || completion > 253402300799999)) ||
        replay().complete != (completion != null)) {
      throw const FormatException('Invalid Train Dispatcher checkpoint.');
    }
  }

  /// Each puzzle allows the edit budget, a check and an advance.
  static int maxActions(TrainDispatcherTier tier) =>
      tier.rounds * (TrainDispatcherRun.editLimit + 2) - 1;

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

  factory TrainDispatcherSession.decode(Map<String, dynamic> row) {
    final id = row['id'];
    final seed = row['seed'];
    final tier = TrainDispatcherTier.values
        .where((tier) => tier.name == row['tier'])
        .firstOrNull;
    final actions = row['actions'];
    final time = row['activeMs'];
    final completion = row['completedMs'];
    if (row.length != _fields.length ||
        !_fields.every(row.containsKey) ||
        row['game'] != TrainDispatcherDeck.gameId ||
        row['generatorVersion'] != TrainDispatcherDeck.generatorVersion ||
        row['scoreVersion'] != TrainDispatcherRun.scoreVersion ||
        id is! String ||
        seed is! int ||
        tier == null ||
        actions is! String ||
        row['revision'] is! int ||
        row['revision'] != actions.length ||
        time is! int ||
        (completion != null && completion is! int)) {
      throw const FormatException('Unsupported Train Dispatcher checkpoint.');
    }
    return TrainDispatcherSession(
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
  final TrainDispatcherTier tier;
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
  TrainDispatcherRun replay() {
    final run = TrainDispatcherRun(TrainDispatcherDeck(seed: seed, tier: tier));
    for (var index = 0; index < actions.length; index++) {
      if (!run.apply(actions[index])) {
        throw const FormatException('Invalid Train Dispatcher action history.');
      }
    }
    return run;
  }

  TrainDispatcherSession advance(String action, int at, int measuredMs) {
    final run = replay();
    if (!run.apply(action)) throw const TrainDispatcherConflict();
    return TrainDispatcherSession(
      id: id,
      seed: seed,
      tier: tier,
      actions: actions + action,
      activeMs: _checkedTime(measuredMs),
      completedMs: run.complete ? at : null,
    );
  }

  TrainDispatcherSession withActiveTime(int measuredMs) =>
      TrainDispatcherSession(
        id: id,
        seed: seed,
        tier: tier,
        actions: actions,
        activeMs: _checkedTime(measuredMs),
      );

  int _checkedTime(int measuredMs) {
    if (completedMs != null || measuredMs < activeMs) {
      throw const TrainDispatcherConflict();
    }
    return measuredMs;
  }

  @override
  bool isPrefixOf(TrainDispatcherSession other) =>
      id == other.id &&
      seed == other.seed &&
      tier == other.tier &&
      other.actions.startsWith(actions);

  @override
  Map<String, Object?> toRow() => {
    'game': TrainDispatcherDeck.gameId,
    'id': id,
    'seed': seed,
    'tier': tier.name,
    'actions': actions,
    'revision': revision,
    'generatorVersion': TrainDispatcherDeck.generatorVersion,
    'scoreVersion': TrainDispatcherRun.scoreVersion,
    'completedMs': completedMs,
    'activeMs': activeMs,
  };
}
