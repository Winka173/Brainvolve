import '../framework/active_training_clock.dart';
import '../framework/choice_run.dart';
import '../framework/reference_session.dart';
import 'detective_logic_rules.dart';

abstract interface class DetectiveLogicStore {
  Future<DetectiveLogicSession?> activeDetectiveLogic();
  Future<DetectiveLogicSession?> latestDetectiveLogic();
  Future<DetectiveLogicSession> startDetectiveLogic({
    required int seed,
    required DetectiveLogicTier tier,
  });
  Future<DetectiveLogicSession> saveDetectiveLogic(
    DetectiveLogicSession previous,
    String action, {
    required int activeMs,
  });
  Future<DetectiveLogicSession> saveDetectiveLogicTime(
    DetectiveLogicSession previous,
    int activeMs,
  );
  Future<void> discardDetectiveLogic(DetectiveLogicSession session);
}

final class DetectiveLogicConflict implements Exception {
  const DetectiveLogicConflict();
}

final class DetectiveLogicSession
    implements
        OrderedReferenceSession<DetectiveLogicSession>,
        RoundCheckpoint<DetectiveLogicRun> {
  DetectiveLogicSession({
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
        seed > DetectiveLogicDeck.maxSeed ||
        actions.length > maxActions ||
        activeMs < 0 ||
        activeMs > ActiveTrainingClock.maxMilliseconds ||
        (completion != null &&
            (completion < 0 || completion > 253402300799999)) ||
        replay().complete != (completion != null)) {
      throw const FormatException('Invalid Detective Logic checkpoint.');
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

  factory DetectiveLogicSession.decode(Map<String, dynamic> row) {
    final id = row['id'];
    final seed = row['seed'];
    final tier = DetectiveLogicTier.values
        .where((tier) => tier.name == row['tier'])
        .firstOrNull;
    final actions = row['actions'];
    final time = row['activeMs'];
    final completion = row['completedMs'];
    if (row.length != _fields.length ||
        !_fields.every(row.containsKey) ||
        row['game'] != DetectiveLogicDeck.gameId ||
        row['generatorVersion'] != DetectiveLogicDeck.generatorVersion ||
        row['scoreVersion'] != DetectiveLogicRun.scoreVersion ||
        id is! String ||
        seed is! int ||
        tier == null ||
        actions is! String ||
        row['revision'] is! int ||
        row['revision'] != actions.length ||
        time is! int ||
        (completion != null && completion is! int)) {
      throw const FormatException('Unsupported Detective Logic checkpoint.');
    }
    return DetectiveLogicSession(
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
  final DetectiveLogicTier tier;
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
  DetectiveLogicRun replay() {
    final run = DetectiveLogicRun(DetectiveLogicDeck(seed: seed, tier: tier));
    for (var index = 0; index < actions.length; index++) {
      if (!run.apply(actions[index])) {
        throw const FormatException('Invalid Detective Logic action history.');
      }
    }
    return run;
  }

  DetectiveLogicSession advance(String action, int at, int measuredMs) {
    final run = replay();
    if (!canEdit || !run.apply(action)) throw const DetectiveLogicConflict();
    return DetectiveLogicSession(
      id: id,
      seed: seed,
      tier: tier,
      actions: actions + action,
      activeMs: _checkedTime(measuredMs),
      completedMs: run.complete ? at : null,
    );
  }

  DetectiveLogicSession withActiveTime(int measuredMs) => DetectiveLogicSession(
    id: id,
    seed: seed,
    tier: tier,
    actions: actions,
    activeMs: _checkedTime(measuredMs),
  );

  int _checkedTime(int measuredMs) {
    if (completedMs != null || measuredMs < activeMs) {
      throw const DetectiveLogicConflict();
    }
    return measuredMs;
  }

  @override
  bool isPrefixOf(DetectiveLogicSession other) =>
      id == other.id &&
      seed == other.seed &&
      tier == other.tier &&
      other.actions.startsWith(actions);

  @override
  Map<String, Object?> toRow() => {
    'game': DetectiveLogicDeck.gameId,
    'id': id,
    'seed': seed,
    'tier': tier.name,
    'actions': actions,
    'revision': revision,
    'generatorVersion': DetectiveLogicDeck.generatorVersion,
    'scoreVersion': DetectiveLogicRun.scoreVersion,
    'completedMs': completedMs,
    'activeMs': activeMs,
  };
}
