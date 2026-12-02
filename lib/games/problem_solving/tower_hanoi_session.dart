import '../framework/active_training_clock.dart';
import '../framework/choice_run.dart';
import '../framework/reference_session.dart';
import 'tower_hanoi_rules.dart';

abstract interface class HanoiStore {
  Future<HanoiSession?> activeHanoi();
  Future<HanoiSession?> latestHanoi();
  Future<HanoiSession> startHanoi({required int seed, required HanoiTier tier});
  Future<HanoiSession> saveHanoi(
    HanoiSession previous,
    String action, {
    required int activeMs,
  });
  Future<HanoiSession> saveHanoiTime(HanoiSession previous, int activeMs);
  Future<void> discardHanoi(HanoiSession session);
}

final class HanoiConflict implements Exception {
  const HanoiConflict();
}

final class HanoiSession
    implements
        OrderedReferenceSession<HanoiSession>,
        RoundCheckpoint<HanoiRun> {
  HanoiSession({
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
        seed > HanoiPuzzle.maxSeed ||
        actions.length > maxActions ||
        activeMs < 0 ||
        activeMs > ActiveTrainingClock.maxMilliseconds ||
        (completion != null &&
            (completion < 0 || completion > 253402300799999)) ||
        replay().complete != (completion != null)) {
      throw const FormatException('Invalid Tower of Hanoi checkpoint.');
    }
  }

  static final _id = RegExp(r'^[0-9a-f]{32}$');
  static const maxActions = 1000;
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

  factory HanoiSession.decode(Map<String, dynamic> row) {
    final id = row['id'];
    final seed = row['seed'];
    final tier = HanoiTier.values
        .where((tier) => tier.name == row['tier'])
        .firstOrNull;
    final actions = row['actions'];
    final time = row['activeMs'];
    final completion = row['completedMs'];
    if (row.length != _fields.length ||
        !_fields.every(row.containsKey) ||
        row['game'] != HanoiPuzzle.gameId ||
        row['generatorVersion'] != HanoiPuzzle.generatorVersion ||
        row['scoreVersion'] != HanoiRun.scoreVersion ||
        id is! String ||
        seed is! int ||
        tier == null ||
        actions is! String ||
        row['revision'] is! int ||
        row['revision'] != actions.length ||
        time is! int ||
        (completion != null && completion is! int)) {
      throw const FormatException('Unsupported Tower of Hanoi checkpoint.');
    }
    return HanoiSession(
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
  final HanoiTier tier;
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
  HanoiRun replay() {
    final run = HanoiRun(HanoiPuzzle(seed: seed, tier: tier));
    for (var index = 0; index < actions.length; index++) {
      if (!run.apply(actions[index])) {
        throw const FormatException('Invalid Tower of Hanoi action history.');
      }
    }
    return run;
  }

  HanoiSession advance(String action, int at, int measuredMs) {
    final run = replay();
    if (!canEdit || !run.apply(action)) throw const HanoiConflict();
    return HanoiSession(
      id: id,
      seed: seed,
      tier: tier,
      actions: actions + action,
      activeMs: _checkedTime(measuredMs),
      completedMs: run.complete ? at : null,
    );
  }

  HanoiSession withActiveTime(int measuredMs) => HanoiSession(
    id: id,
    seed: seed,
    tier: tier,
    actions: actions,
    activeMs: _checkedTime(measuredMs),
  );

  int _checkedTime(int measuredMs) {
    if (completedMs != null || measuredMs < activeMs) {
      throw const HanoiConflict();
    }
    return measuredMs;
  }

  @override
  bool isPrefixOf(HanoiSession other) =>
      id == other.id &&
      seed == other.seed &&
      tier == other.tier &&
      other.actions.startsWith(actions);

  @override
  Map<String, Object?> toRow() => {
    'game': HanoiPuzzle.gameId,
    'id': id,
    'seed': seed,
    'tier': tier.name,
    'actions': actions,
    'revision': revision,
    'generatorVersion': HanoiPuzzle.generatorVersion,
    'scoreVersion': HanoiRun.scoreVersion,
    'completedMs': completedMs,
    'activeMs': activeMs,
  };
}
