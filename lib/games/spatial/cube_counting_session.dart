import '../framework/active_training_clock.dart';
import '../framework/choice_run.dart';
import '../framework/reference_session.dart';
import 'cube_counting_rules.dart';

abstract interface class CubeCountingStore {
  Future<CubeCountingSession?> activeCubeCounting();
  Future<CubeCountingSession?> latestCubeCounting();
  Future<CubeCountingSession> startCubeCounting({
    required int seed,
    required CubeCountingTier tier,
  });
  Future<CubeCountingSession> saveCubeCounting(
    CubeCountingSession previous,
    String action, {
    required int activeMs,
  });
  Future<CubeCountingSession> saveCubeCountingTime(
    CubeCountingSession previous,
    int activeMs,
  );
  Future<void> discardCubeCounting(CubeCountingSession session);
}

final class CubeCountingConflict implements Exception {
  const CubeCountingConflict();
}

final class CubeCountingSession
    implements
        OrderedReferenceSession<CubeCountingSession>,
        RoundCheckpoint<CubeCountingRun> {
  CubeCountingSession({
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
        seed > CubeCountingDeck.maxSeed ||
        actions.length > 2 * tier.rounds - 1 ||
        activeMs < 0 ||
        activeMs > ActiveTrainingClock.maxMilliseconds ||
        (completion != null &&
            (completion < 0 || completion > 253402300799999)) ||
        replay().complete != (completion != null)) {
      throw const FormatException('Invalid Cube Counting checkpoint.');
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

  factory CubeCountingSession.decode(Map<String, dynamic> row) {
    final id = row['id'];
    final seed = row['seed'];
    final tier = CubeCountingTier.values
        .where((tier) => tier.name == row['tier'])
        .firstOrNull;
    final actions = row['actions'];
    final time = row['activeMs'];
    final completion = row['completedMs'];
    if (row.length != _fields.length ||
        !_fields.every(row.containsKey) ||
        row['game'] != CubeCountingDeck.gameId ||
        row['generatorVersion'] != CubeCountingDeck.generatorVersion ||
        row['scoreVersion'] != CubeCountingRun.scoreVersion ||
        id is! String ||
        seed is! int ||
        tier == null ||
        actions is! String ||
        row['revision'] is! int ||
        row['revision'] != actions.length ||
        time is! int ||
        (completion != null && completion is! int)) {
      throw const FormatException('Unsupported Cube Counting checkpoint.');
    }
    return CubeCountingSession(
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
  final CubeCountingTier tier;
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
  CubeCountingRun replay() {
    final run = CubeCountingRun(CubeCountingDeck(seed: seed, tier: tier));
    for (var index = 0; index < actions.length; index++) {
      if (!run.apply(actions[index])) {
        throw const FormatException('Invalid Cube Counting action history.');
      }
    }
    return run;
  }

  CubeCountingSession advance(String action, int at, int measuredMs) {
    final run = replay();
    if (!run.apply(action)) throw const CubeCountingConflict();
    return CubeCountingSession(
      id: id,
      seed: seed,
      tier: tier,
      actions: actions + action,
      activeMs: _checkedTime(measuredMs),
      completedMs: run.complete ? at : null,
    );
  }

  CubeCountingSession withActiveTime(int measuredMs) => CubeCountingSession(
    id: id,
    seed: seed,
    tier: tier,
    actions: actions,
    activeMs: _checkedTime(measuredMs),
  );

  int _checkedTime(int measuredMs) {
    if (completedMs != null || measuredMs < activeMs) {
      throw const CubeCountingConflict();
    }
    return measuredMs;
  }

  @override
  bool isPrefixOf(CubeCountingSession other) =>
      id == other.id &&
      seed == other.seed &&
      tier == other.tier &&
      other.actions.startsWith(actions);

  @override
  Map<String, Object?> toRow() => {
    'game': CubeCountingDeck.gameId,
    'id': id,
    'seed': seed,
    'tier': tier.name,
    'actions': actions,
    'revision': revision,
    'generatorVersion': CubeCountingDeck.generatorVersion,
    'scoreVersion': CubeCountingRun.scoreVersion,
    'completedMs': completedMs,
    'activeMs': activeMs,
  };
}
