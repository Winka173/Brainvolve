import '../framework/active_training_clock.dart';
import '../framework/choice_run.dart';
import '../framework/reference_session.dart';
import 'moving_target_rules.dart';

abstract interface class MovingTargetStore {
  Future<MovingTargetSession?> activeMovingTarget();
  Future<MovingTargetSession?> latestMovingTarget();
  Future<MovingTargetSession> startMovingTarget({
    required int seed,
    required MovingTargetTier tier,
    required MovingTargetMode mode,
  });
  Future<MovingTargetSession> saveMovingTarget(
    MovingTargetSession previous,
    String action, {
    required int activeMs,
  });
  Future<MovingTargetSession> saveMovingTargetTime(
    MovingTargetSession previous,
    int activeMs,
  );
  Future<void> discardMovingTarget(MovingTargetSession session);
}

final class MovingTargetConflict implements Exception {
  const MovingTargetConflict();
}

final class MovingTargetSession
    implements
        OrderedReferenceSession<MovingTargetSession>,
        RoundCheckpoint<MovingTargetRun> {
  MovingTargetSession({
    required this.id,
    required this.seed,
    required this.tier,
    required this.mode,
    required this.actions,
    required this.activeMs,
    this.completedMs,
  }) {
    final completion = completedMs;
    if (!_id.hasMatch(id) ||
        seed < 1 ||
        seed > MovingTargetDeck.maxSeed ||
        actions.length > maxActions ||
        activeMs < 0 ||
        activeMs > ActiveTrainingClock.maxMilliseconds ||
        (completion != null &&
            (completion < 0 || completion > 253402300799999)) ||
        replay().complete != (completion != null)) {
      throw const FormatException('Invalid Moving Target checkpoint.');
    }
  }

  static const maxActions = 1024;

  static final _id = RegExp(r'^[0-9a-f]{32}$');
  static const _fields = {
    'game',
    'id',
    'seed',
    'tier',
    'mode',
    'actions',
    'revision',
    'generatorVersion',
    'scoreVersion',
    'activeMs',
    'completedMs',
  };

  factory MovingTargetSession.decode(Map<String, dynamic> row) {
    final id = row['id'];
    final seed = row['seed'];
    final tier = MovingTargetTier.values
        .where((tier) => tier.name == row['tier'])
        .firstOrNull;
    final mode = MovingTargetMode.values
        .where((mode) => mode.name == row['mode'])
        .firstOrNull;
    final actions = row['actions'];
    final time = row['activeMs'];
    final completion = row['completedMs'];
    if (row.length != _fields.length ||
        !_fields.every(row.containsKey) ||
        row['game'] != MovingTargetDeck.gameId ||
        row['generatorVersion'] != MovingTargetDeck.generatorVersion ||
        row['scoreVersion'] != MovingTargetRun.scoreVersion ||
        id is! String ||
        seed is! int ||
        tier == null ||
        mode == null ||
        actions is! String ||
        row['revision'] is! int ||
        row['revision'] != actions.length ||
        time is! int ||
        (completion != null && completion is! int)) {
      throw const FormatException('Unsupported Moving Target checkpoint.');
    }
    return MovingTargetSession(
      id: id,
      seed: seed,
      tier: tier,
      mode: mode,
      actions: actions,
      activeMs: time,
      completedMs: completion as int?,
    );
  }

  @override
  final String id;
  @override
  final int seed;
  final MovingTargetTier tier;
  final MovingTargetMode mode;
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
  MovingTargetRun replay() {
    final run = MovingTargetRun(MovingTargetDeck(seed: seed, tier: tier), mode);
    for (var index = 0; index < actions.length; index++) {
      if (!run.apply(actions[index])) {
        throw const FormatException('Invalid Moving Target action history.');
      }
    }
    return run;
  }

  MovingTargetSession advance(String action, int at, int measuredMs) {
    final run = replay();
    if (!canEdit || !run.apply(action)) throw const MovingTargetConflict();
    return MovingTargetSession(
      id: id,
      seed: seed,
      tier: tier,
      mode: mode,
      actions: actions + action,
      activeMs: _checkedTime(measuredMs),
      completedMs: run.complete ? at : null,
    );
  }

  MovingTargetSession withActiveTime(int measuredMs) => MovingTargetSession(
    id: id,
    seed: seed,
    tier: tier,
    mode: mode,
    actions: actions,
    activeMs: _checkedTime(measuredMs),
  );

  int _checkedTime(int measuredMs) {
    if (completedMs != null || measuredMs < activeMs) {
      throw const MovingTargetConflict();
    }
    return measuredMs;
  }

  @override
  bool isPrefixOf(MovingTargetSession other) =>
      id == other.id &&
      seed == other.seed &&
      tier == other.tier &&
      mode == other.mode &&
      other.actions.startsWith(actions);

  @override
  Map<String, Object?> toRow() => {
    'game': MovingTargetDeck.gameId,
    'id': id,
    'seed': seed,
    'tier': tier.name,
    'mode': mode.name,
    'actions': actions,
    'revision': revision,
    'generatorVersion': MovingTargetDeck.generatorVersion,
    'scoreVersion': MovingTargetRun.scoreVersion,
    'completedMs': completedMs,
    'activeMs': activeMs,
  };
}
