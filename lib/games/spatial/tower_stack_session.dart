import '../framework/active_training_clock.dart';
import '../framework/choice_run.dart';
import '../framework/reference_session.dart';
import 'tower_stack_rules.dart';

abstract interface class TowerStackStore {
  Future<TowerStackSession?> activeTowerStack();
  Future<TowerStackSession?> latestTowerStack();
  Future<TowerStackSession> startTowerStack({
    required int seed,
    required TowerStackTier tier,
  });
  Future<TowerStackSession> saveTowerStack(
    TowerStackSession previous,
    String action, {
    required int activeMs,
  });
  Future<TowerStackSession> saveTowerStackTime(
    TowerStackSession previous,
    int activeMs,
  );
  Future<void> discardTowerStack(TowerStackSession session);
}

final class TowerStackConflict implements Exception {
  const TowerStackConflict();
}

final class TowerStackSession
    implements
        OrderedReferenceSession<TowerStackSession>,
        RoundCheckpoint<TowerStackRun> {
  TowerStackSession({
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
        seed > TowerStackDeck.maxSeed ||
        actions.length > maxActions(tier) ||
        activeMs < 0 ||
        activeMs > ActiveTrainingClock.maxMilliseconds ||
        (completion != null &&
            (completion < 0 || completion > 253402300799999)) ||
        replay().complete != (completion != null)) {
      throw const FormatException('Invalid Tower Stack checkpoint.');
    }
  }

  /// Each puzzle allows the edit budget, a check and an advance.
  static int maxActions(TowerStackTier tier) => tier.target + 1;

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

  factory TowerStackSession.decode(Map<String, dynamic> row) {
    final id = row['id'];
    final seed = row['seed'];
    final tier = TowerStackTier.values
        .where((tier) => tier.name == row['tier'])
        .firstOrNull;
    final actions = row['actions'];
    final time = row['activeMs'];
    final completion = row['completedMs'];
    if (row.length != _fields.length ||
        !_fields.every(row.containsKey) ||
        row['game'] != TowerStackDeck.gameId ||
        row['generatorVersion'] != TowerStackDeck.generatorVersion ||
        row['scoreVersion'] != towerStackScoreVersion ||
        id is! String ||
        seed is! int ||
        tier == null ||
        actions is! String ||
        row['revision'] is! int ||
        row['revision'] != actions.length ||
        time is! int ||
        (completion != null && completion is! int)) {
      throw const FormatException('Unsupported Tower Stack checkpoint.');
    }
    return TowerStackSession(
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
  final TowerStackTier tier;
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
  TowerStackRun replay() {
    final run = TowerStackRun(TowerStackDeck(seed: seed, tier: tier));
    for (var index = 0; index < actions.length; index++) {
      if (!run.apply(actions[index])) {
        throw const FormatException('Invalid Tower Stack action history.');
      }
    }
    return run;
  }

  TowerStackSession advance(String action, int at, int measuredMs) {
    final run = replay();
    if (!run.apply(action)) throw const TowerStackConflict();
    return TowerStackSession(
      id: id,
      seed: seed,
      tier: tier,
      actions: actions + action,
      activeMs: _checkedTime(measuredMs),
      completedMs: run.complete ? at : null,
    );
  }

  TowerStackSession withActiveTime(int measuredMs) => TowerStackSession(
    id: id,
    seed: seed,
    tier: tier,
    actions: actions,
    activeMs: _checkedTime(measuredMs),
  );

  int _checkedTime(int measuredMs) {
    if (completedMs != null || measuredMs < activeMs) {
      throw const TowerStackConflict();
    }
    return measuredMs;
  }

  @override
  bool isPrefixOf(TowerStackSession other) =>
      id == other.id &&
      seed == other.seed &&
      tier == other.tier &&
      other.actions.startsWith(actions);

  @override
  Map<String, Object?> toRow() => {
    'game': TowerStackDeck.gameId,
    'id': id,
    'seed': seed,
    'tier': tier.name,
    'actions': actions,
    'revision': revision,
    'generatorVersion': TowerStackDeck.generatorVersion,
    'scoreVersion': towerStackScoreVersion,
    'completedMs': completedMs,
    'activeMs': activeMs,
  };
}
