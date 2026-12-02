import '../framework/active_training_clock.dart';
import '../framework/choice_run.dart';
import '../framework/reference_session.dart';
import 'domino_logic_rules.dart';

abstract interface class DominoLogicStore {
  Future<DominoLogicSession?> activeDominoLogic();
  Future<DominoLogicSession?> latestDominoLogic();
  Future<DominoLogicSession> startDominoLogic({
    required int seed,
    required DominoLogicTier tier,
  });
  Future<DominoLogicSession> saveDominoLogic(
    DominoLogicSession previous,
    String action, {
    required int activeMs,
  });
  Future<DominoLogicSession> saveDominoLogicTime(
    DominoLogicSession previous,
    int activeMs,
  );
  Future<void> discardDominoLogic(DominoLogicSession session);
}

final class DominoLogicConflict implements Exception {
  const DominoLogicConflict();
}

final class DominoLogicSession
    implements
        OrderedReferenceSession<DominoLogicSession>,
        RoundCheckpoint<DominoLogicRun> {
  DominoLogicSession({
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
        seed > DominoLogicDeck.maxSeed ||
        actions.length > maxActions ||
        activeMs < 0 ||
        activeMs > ActiveTrainingClock.maxMilliseconds ||
        (completion != null &&
            (completion < 0 || completion > 253402300799999)) ||
        replay().complete != (completion != null)) {
      throw const FormatException('Invalid Domino Logic checkpoint.');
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

  factory DominoLogicSession.decode(Map<String, dynamic> row) {
    final id = row['id'];
    final seed = row['seed'];
    final tier = DominoLogicTier.values
        .where((tier) => tier.name == row['tier'])
        .firstOrNull;
    final actions = row['actions'];
    final time = row['activeMs'];
    final completion = row['completedMs'];
    if (row.length != _fields.length ||
        !_fields.every(row.containsKey) ||
        row['game'] != DominoLogicDeck.gameId ||
        row['generatorVersion'] != DominoLogicDeck.generatorVersion ||
        row['scoreVersion'] != DominoLogicRun.scoreVersion ||
        id is! String ||
        seed is! int ||
        tier == null ||
        actions is! String ||
        row['revision'] is! int ||
        row['revision'] != actions.length ||
        time is! int ||
        (completion != null && completion is! int)) {
      throw const FormatException('Unsupported Domino Logic checkpoint.');
    }
    return DominoLogicSession(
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
  final DominoLogicTier tier;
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
  DominoLogicRun replay() {
    final run = DominoLogicRun(DominoLogicDeck(seed: seed, tier: tier));
    for (var index = 0; index < actions.length; index++) {
      if (!run.apply(actions[index])) {
        throw const FormatException('Invalid Domino Logic action history.');
      }
    }
    return run;
  }

  DominoLogicSession advance(String action, int at, int measuredMs) {
    final run = replay();
    if (!canEdit || !run.apply(action)) throw const DominoLogicConflict();
    return DominoLogicSession(
      id: id,
      seed: seed,
      tier: tier,
      actions: actions + action,
      activeMs: _checkedTime(measuredMs),
      completedMs: run.complete ? at : null,
    );
  }

  DominoLogicSession withActiveTime(int measuredMs) => DominoLogicSession(
    id: id,
    seed: seed,
    tier: tier,
    actions: actions,
    activeMs: _checkedTime(measuredMs),
  );

  int _checkedTime(int measuredMs) {
    if (completedMs != null || measuredMs < activeMs) {
      throw const DominoLogicConflict();
    }
    return measuredMs;
  }

  @override
  bool isPrefixOf(DominoLogicSession other) =>
      id == other.id &&
      seed == other.seed &&
      tier == other.tier &&
      other.actions.startsWith(actions);

  @override
  Map<String, Object?> toRow() => {
    'game': DominoLogicDeck.gameId,
    'id': id,
    'seed': seed,
    'tier': tier.name,
    'actions': actions,
    'revision': revision,
    'generatorVersion': DominoLogicDeck.generatorVersion,
    'scoreVersion': DominoLogicRun.scoreVersion,
    'completedMs': completedMs,
    'activeMs': activeMs,
  };
}
