import '../framework/active_training_clock.dart';
import '../framework/choice_run.dart';
import '../framework/reference_session.dart';
import 'control_center_rules.dart';

abstract interface class ControlCenterStore {
  Future<ControlCenterSession?> activeControlCenter();
  Future<ControlCenterSession?> latestControlCenter();
  Future<ControlCenterSession> startControlCenter({
    required int seed,
    required ControlCenterTier tier,
  });
  Future<ControlCenterSession> saveControlCenter(
    ControlCenterSession previous,
    String action, {
    required int activeMs,
  });
  Future<ControlCenterSession> saveControlCenterTime(
    ControlCenterSession previous,
    int activeMs,
  );
  Future<void> discardControlCenter(ControlCenterSession session);
}

final class ControlCenterConflict implements Exception {
  const ControlCenterConflict();
}

final class ControlCenterSession
    implements
        OrderedReferenceSession<ControlCenterSession>,
        RoundCheckpoint<ControlCenterRun> {
  ControlCenterSession({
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
        seed > ControlCenterDeck.maxSeed ||
        actions.length > maxActions(tier) ||
        activeMs < 0 ||
        activeMs > ActiveTrainingClock.maxMilliseconds ||
        (completion != null &&
            (completion < 0 || completion > 253402300799999)) ||
        replay().complete != (completion != null)) {
      throw const FormatException('Invalid Control Center checkpoint.');
    }
  }

  /// Each puzzle allows the edit budget, a check and an advance.
  static int maxActions(ControlCenterTier tier) =>
      tier.rounds * (ControlCenterRun.editLimit + 2) - 1;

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

  factory ControlCenterSession.decode(Map<String, dynamic> row) {
    final id = row['id'];
    final seed = row['seed'];
    final tier = ControlCenterTier.values
        .where((tier) => tier.name == row['tier'])
        .firstOrNull;
    final actions = row['actions'];
    final time = row['activeMs'];
    final completion = row['completedMs'];
    if (row.length != _fields.length ||
        !_fields.every(row.containsKey) ||
        row['game'] != ControlCenterDeck.gameId ||
        row['generatorVersion'] != ControlCenterDeck.generatorVersion ||
        row['scoreVersion'] != ControlCenterRun.scoreVersion ||
        id is! String ||
        seed is! int ||
        tier == null ||
        actions is! String ||
        row['revision'] is! int ||
        row['revision'] != actions.length ||
        time is! int ||
        (completion != null && completion is! int)) {
      throw const FormatException('Unsupported Control Center checkpoint.');
    }
    return ControlCenterSession(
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
  final ControlCenterTier tier;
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
  ControlCenterRun replay() {
    final run = ControlCenterRun(ControlCenterDeck(seed: seed, tier: tier));
    for (var index = 0; index < actions.length; index++) {
      if (!run.apply(actions[index])) {
        throw const FormatException('Invalid Control Center action history.');
      }
    }
    return run;
  }

  ControlCenterSession advance(String action, int at, int measuredMs) {
    final run = replay();
    if (!run.apply(action)) throw const ControlCenterConflict();
    return ControlCenterSession(
      id: id,
      seed: seed,
      tier: tier,
      actions: actions + action,
      activeMs: _checkedTime(measuredMs),
      completedMs: run.complete ? at : null,
    );
  }

  ControlCenterSession withActiveTime(int measuredMs) => ControlCenterSession(
    id: id,
    seed: seed,
    tier: tier,
    actions: actions,
    activeMs: _checkedTime(measuredMs),
  );

  int _checkedTime(int measuredMs) {
    if (completedMs != null || measuredMs < activeMs) {
      throw const ControlCenterConflict();
    }
    return measuredMs;
  }

  @override
  bool isPrefixOf(ControlCenterSession other) =>
      id == other.id &&
      seed == other.seed &&
      tier == other.tier &&
      other.actions.startsWith(actions);

  @override
  Map<String, Object?> toRow() => {
    'game': ControlCenterDeck.gameId,
    'id': id,
    'seed': seed,
    'tier': tier.name,
    'actions': actions,
    'revision': revision,
    'generatorVersion': ControlCenterDeck.generatorVersion,
    'scoreVersion': ControlCenterRun.scoreVersion,
    'completedMs': completedMs,
    'activeMs': activeMs,
  };
}
