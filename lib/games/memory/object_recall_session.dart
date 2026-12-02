import '../framework/active_training_clock.dart';
import '../framework/choice_run.dart';
import '../framework/reference_session.dart';
import 'object_recall_rules.dart';

abstract interface class ObjectRecallStore {
  Future<ObjectRecallSession?> activeObjectRecall();
  Future<ObjectRecallSession?> latestObjectRecall();
  Future<ObjectRecallSession> startObjectRecall({
    required int seed,
    required ObjectRecallTier tier,
  });
  Future<ObjectRecallSession> saveObjectRecall(
    ObjectRecallSession previous,
    String action, {
    required int activeMs,
  });
  Future<ObjectRecallSession> saveObjectRecallTime(
    ObjectRecallSession previous,
    int activeMs,
  );
  Future<void> discardObjectRecall(ObjectRecallSession session);
}

final class ObjectRecallConflict implements Exception {
  const ObjectRecallConflict();
}

final class ObjectRecallSession
    implements
        OrderedReferenceSession<ObjectRecallSession>,
        RoundCheckpoint<ObjectRecallRun> {
  ObjectRecallSession({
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
        seed > ObjectRecallDeck.maxSeed ||
        actions.length > maxActions ||
        activeMs < 0 ||
        activeMs > ActiveTrainingClock.maxMilliseconds ||
        (completion != null &&
            (completion < 0 || completion > 253402300799999)) ||
        replay().complete != (completion != null)) {
      throw const FormatException('Invalid Object Recall checkpoint.');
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

  factory ObjectRecallSession.decode(Map<String, dynamic> row) {
    final id = row['id'];
    final seed = row['seed'];
    final tier = ObjectRecallTier.values
        .where((tier) => tier.name == row['tier'])
        .firstOrNull;
    final actions = row['actions'];
    final time = row['activeMs'];
    final completion = row['completedMs'];
    if (row.length != _fields.length ||
        !_fields.every(row.containsKey) ||
        row['game'] != ObjectRecallDeck.gameId ||
        row['generatorVersion'] != ObjectRecallDeck.generatorVersion ||
        row['scoreVersion'] != ObjectRecallRun.scoreVersion ||
        id is! String ||
        seed is! int ||
        tier == null ||
        actions is! String ||
        row['revision'] is! int ||
        row['revision'] != actions.length ||
        time is! int ||
        (completion != null && completion is! int)) {
      throw const FormatException('Unsupported Object Recall checkpoint.');
    }
    return ObjectRecallSession(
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
  final ObjectRecallTier tier;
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
  ObjectRecallRun replay() {
    final run = ObjectRecallRun(ObjectRecallDeck(seed: seed, tier: tier));
    for (var index = 0; index < actions.length; index++) {
      if (!run.apply(actions[index])) {
        throw const FormatException('Invalid Object Recall action history.');
      }
    }
    return run;
  }

  ObjectRecallSession advance(String action, int at, int measuredMs) {
    final run = replay();
    if (!canEdit || !run.apply(action)) throw const ObjectRecallConflict();
    return ObjectRecallSession(
      id: id,
      seed: seed,
      tier: tier,
      actions: actions + action,
      activeMs: _checkedTime(measuredMs),
      completedMs: run.complete ? at : null,
    );
  }

  ObjectRecallSession withActiveTime(int measuredMs) => ObjectRecallSession(
    id: id,
    seed: seed,
    tier: tier,
    actions: actions,
    activeMs: _checkedTime(measuredMs),
  );

  int _checkedTime(int measuredMs) {
    if (completedMs != null || measuredMs < activeMs) {
      throw const ObjectRecallConflict();
    }
    return measuredMs;
  }

  @override
  bool isPrefixOf(ObjectRecallSession other) =>
      id == other.id &&
      seed == other.seed &&
      tier == other.tier &&
      other.actions.startsWith(actions);

  @override
  Map<String, Object?> toRow() => {
    'game': ObjectRecallDeck.gameId,
    'id': id,
    'seed': seed,
    'tier': tier.name,
    'actions': actions,
    'revision': revision,
    'generatorVersion': ObjectRecallDeck.generatorVersion,
    'scoreVersion': ObjectRecallRun.scoreVersion,
    'completedMs': completedMs,
    'activeMs': activeMs,
  };
}
