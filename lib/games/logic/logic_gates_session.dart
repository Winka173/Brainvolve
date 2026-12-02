import '../framework/active_training_clock.dart';
import '../framework/choice_run.dart';
import '../framework/reference_session.dart';
import 'logic_gates_rules.dart';

abstract interface class LogicGatesStore {
  Future<LogicGatesSession?> activeLogicGates();
  Future<LogicGatesSession?> latestLogicGates();
  Future<LogicGatesSession> startLogicGates({
    required int seed,
    required LogicGatesTier tier,
  });
  Future<LogicGatesSession> saveLogicGates(
    LogicGatesSession previous,
    String action, {
    required int activeMs,
  });
  Future<LogicGatesSession> saveLogicGatesTime(
    LogicGatesSession previous,
    int activeMs,
  );
  Future<void> discardLogicGates(LogicGatesSession session);
}

final class LogicGatesConflict implements Exception {
  const LogicGatesConflict();
}

final class LogicGatesSession
    implements
        OrderedReferenceSession<LogicGatesSession>,
        RoundCheckpoint<LogicGatesRun> {
  LogicGatesSession({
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
        seed > LogicGatesDeck.maxSeed ||
        actions.length > maxActions ||
        activeMs < 0 ||
        activeMs > ActiveTrainingClock.maxMilliseconds ||
        (completion != null &&
            (completion < 0 || completion > 253402300799999)) ||
        replay().complete != (completion != null)) {
      throw const FormatException('Invalid Logic Gates checkpoint.');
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

  factory LogicGatesSession.decode(Map<String, dynamic> row) {
    final id = row['id'];
    final seed = row['seed'];
    final tier = LogicGatesTier.values
        .where((tier) => tier.name == row['tier'])
        .firstOrNull;
    final actions = row['actions'];
    final time = row['activeMs'];
    final completion = row['completedMs'];
    if (row.length != _fields.length ||
        !_fields.every(row.containsKey) ||
        row['game'] != LogicGatesDeck.gameId ||
        row['generatorVersion'] != LogicGatesDeck.generatorVersion ||
        row['scoreVersion'] != LogicGatesRun.scoreVersion ||
        id is! String ||
        seed is! int ||
        tier == null ||
        actions is! String ||
        row['revision'] is! int ||
        row['revision'] != actions.length ||
        time is! int ||
        (completion != null && completion is! int)) {
      throw const FormatException('Unsupported Logic Gates checkpoint.');
    }
    return LogicGatesSession(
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
  final LogicGatesTier tier;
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
  LogicGatesRun replay() {
    final run = LogicGatesRun(LogicGatesDeck(seed: seed, tier: tier));
    for (var index = 0; index < actions.length; index++) {
      if (!run.apply(actions[index])) {
        throw const FormatException('Invalid Logic Gates action history.');
      }
    }
    return run;
  }

  LogicGatesSession advance(String action, int at, int measuredMs) {
    final run = replay();
    if (!canEdit || !run.apply(action)) throw const LogicGatesConflict();
    return LogicGatesSession(
      id: id,
      seed: seed,
      tier: tier,
      actions: actions + action,
      activeMs: _checkedTime(measuredMs),
      completedMs: run.complete ? at : null,
    );
  }

  LogicGatesSession withActiveTime(int measuredMs) => LogicGatesSession(
    id: id,
    seed: seed,
    tier: tier,
    actions: actions,
    activeMs: _checkedTime(measuredMs),
  );

  int _checkedTime(int measuredMs) {
    if (completedMs != null || measuredMs < activeMs) {
      throw const LogicGatesConflict();
    }
    return measuredMs;
  }

  @override
  bool isPrefixOf(LogicGatesSession other) =>
      id == other.id &&
      seed == other.seed &&
      tier == other.tier &&
      other.actions.startsWith(actions);

  @override
  Map<String, Object?> toRow() => {
    'game': LogicGatesDeck.gameId,
    'id': id,
    'seed': seed,
    'tier': tier.name,
    'actions': actions,
    'revision': revision,
    'generatorVersion': LogicGatesDeck.generatorVersion,
    'scoreVersion': LogicGatesRun.scoreVersion,
    'completedMs': completedMs,
    'activeMs': activeMs,
  };
}
