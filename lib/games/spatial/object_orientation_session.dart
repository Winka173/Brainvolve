import '../framework/active_training_clock.dart';
import '../framework/choice_run.dart';
import '../framework/reference_session.dart';
import 'object_orientation_rules.dart';

abstract interface class ObjectOrientationStore {
  Future<ObjectOrientationSession?> activeObjectOrientation();
  Future<ObjectOrientationSession?> latestObjectOrientation();
  Future<ObjectOrientationSession> startObjectOrientation({
    required int seed,
    required ObjectOrientationTier tier,
  });
  Future<ObjectOrientationSession> saveObjectOrientation(
    ObjectOrientationSession previous,
    String action, {
    required int activeMs,
  });
  Future<ObjectOrientationSession> saveObjectOrientationTime(
    ObjectOrientationSession previous,
    int activeMs,
  );
  Future<void> discardObjectOrientation(ObjectOrientationSession session);
}

final class ObjectOrientationConflict implements Exception {
  const ObjectOrientationConflict();
}

final class ObjectOrientationSession
    implements
        OrderedReferenceSession<ObjectOrientationSession>,
        RoundCheckpoint<ObjectOrientationRun> {
  ObjectOrientationSession({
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
        seed > ObjectOrientationDeck.maxSeed ||
        actions.length > 2 * tier.rounds - 1 ||
        activeMs < 0 ||
        activeMs > ActiveTrainingClock.maxMilliseconds ||
        (completion != null &&
            (completion < 0 || completion > 253402300799999)) ||
        replay().complete != (completion != null)) {
      throw const FormatException('Invalid Object Orientation checkpoint.');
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

  factory ObjectOrientationSession.decode(Map<String, dynamic> row) {
    final id = row['id'];
    final seed = row['seed'];
    final tier = ObjectOrientationTier.values
        .where((tier) => tier.name == row['tier'])
        .firstOrNull;
    final actions = row['actions'];
    final time = row['activeMs'];
    final completion = row['completedMs'];
    if (row.length != _fields.length ||
        !_fields.every(row.containsKey) ||
        row['game'] != ObjectOrientationDeck.gameId ||
        row['generatorVersion'] != ObjectOrientationDeck.generatorVersion ||
        row['scoreVersion'] != ObjectOrientationRun.scoreVersion ||
        id is! String ||
        seed is! int ||
        tier == null ||
        actions is! String ||
        row['revision'] is! int ||
        row['revision'] != actions.length ||
        time is! int ||
        (completion != null && completion is! int)) {
      throw const FormatException('Unsupported Object Orientation checkpoint.');
    }
    return ObjectOrientationSession(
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
  final ObjectOrientationTier tier;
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
  ObjectOrientationRun replay() {
    final run = ObjectOrientationRun(
      ObjectOrientationDeck(seed: seed, tier: tier),
    );
    for (var index = 0; index < actions.length; index++) {
      if (!run.apply(actions[index])) {
        throw const FormatException(
          'Invalid Object Orientation action history.',
        );
      }
    }
    return run;
  }

  ObjectOrientationSession advance(String action, int at, int measuredMs) {
    final run = replay();
    if (!run.apply(action)) throw const ObjectOrientationConflict();
    return ObjectOrientationSession(
      id: id,
      seed: seed,
      tier: tier,
      actions: actions + action,
      activeMs: _checkedTime(measuredMs),
      completedMs: run.complete ? at : null,
    );
  }

  ObjectOrientationSession withActiveTime(int measuredMs) =>
      ObjectOrientationSession(
        id: id,
        seed: seed,
        tier: tier,
        actions: actions,
        activeMs: _checkedTime(measuredMs),
      );

  int _checkedTime(int measuredMs) {
    if (completedMs != null || measuredMs < activeMs) {
      throw const ObjectOrientationConflict();
    }
    return measuredMs;
  }

  @override
  bool isPrefixOf(ObjectOrientationSession other) =>
      id == other.id &&
      seed == other.seed &&
      tier == other.tier &&
      other.actions.startsWith(actions);

  @override
  Map<String, Object?> toRow() => {
    'game': ObjectOrientationDeck.gameId,
    'id': id,
    'seed': seed,
    'tier': tier.name,
    'actions': actions,
    'revision': revision,
    'generatorVersion': ObjectOrientationDeck.generatorVersion,
    'scoreVersion': ObjectOrientationRun.scoreVersion,
    'completedMs': completedMs,
    'activeMs': activeMs,
  };
}
