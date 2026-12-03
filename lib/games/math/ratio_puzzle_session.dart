import '../framework/active_training_clock.dart';
import '../framework/choice_run.dart';
import '../framework/reference_session.dart';
import 'ratio_puzzle_rules.dart';

abstract interface class RatioPuzzleStore {
  Future<RatioPuzzleSession?> activeRatioPuzzle();
  Future<RatioPuzzleSession?> latestRatioPuzzle();
  Future<RatioPuzzleSession> startRatioPuzzle({
    required int seed,
    required RatioPuzzleTier tier,
  });
  Future<RatioPuzzleSession> saveRatioPuzzle(
    RatioPuzzleSession previous,
    String action, {
    required int activeMs,
  });
  Future<RatioPuzzleSession> saveRatioPuzzleTime(
    RatioPuzzleSession previous,
    int activeMs,
  );
  Future<void> discardRatioPuzzle(RatioPuzzleSession session);
}

final class RatioPuzzleConflict implements Exception {
  const RatioPuzzleConflict();
}

final class RatioPuzzleSession
    implements
        OrderedReferenceSession<RatioPuzzleSession>,
        RoundCheckpoint<RatioPuzzleRun> {
  RatioPuzzleSession({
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
        seed > RatioPuzzleDeck.maxSeed ||
        actions.length > 1024 ||
        activeMs < 0 ||
        activeMs > ActiveTrainingClock.maxMilliseconds ||
        (completion != null &&
            (completion < 0 || completion > 253402300799999)) ||
        replay().complete != (completion != null)) {
      throw const FormatException('Invalid Ratio Puzzle checkpoint.');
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

  factory RatioPuzzleSession.decode(Map<String, dynamic> row) {
    final id = row['id'];
    final seed = row['seed'];
    final tier = RatioPuzzleTier.values
        .where((tier) => tier.name == row['tier'])
        .firstOrNull;
    final actions = row['actions'];
    final time = row['activeMs'];
    final completion = row['completedMs'];
    if (row.length != _fields.length ||
        !_fields.every(row.containsKey) ||
        row['game'] != RatioPuzzleDeck.gameId ||
        row['generatorVersion'] != RatioPuzzleDeck.generatorVersion ||
        row['scoreVersion'] != RatioPuzzleRun.scoreVersion ||
        id is! String ||
        seed is! int ||
        tier == null ||
        actions is! String ||
        row['revision'] is! int ||
        row['revision'] != actions.length ||
        time is! int ||
        (completion != null && completion is! int)) {
      throw const FormatException('Unsupported Ratio Puzzle checkpoint.');
    }
    return RatioPuzzleSession(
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
  final RatioPuzzleTier tier;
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
  RatioPuzzleRun replay() {
    final run = RatioPuzzleRun(RatioPuzzleDeck(seed: seed, tier: tier));
    for (var index = 0; index < actions.length; index++) {
      if (!run.apply(actions[index])) {
        throw const FormatException('Invalid Ratio Puzzle action history.');
      }
    }
    return run;
  }

  RatioPuzzleSession advance(String action, int at, int measuredMs) {
    final run = replay();
    if (!run.apply(action)) throw const RatioPuzzleConflict();
    return RatioPuzzleSession(
      id: id,
      seed: seed,
      tier: tier,
      actions: actions + action,
      activeMs: _checkedTime(measuredMs),
      completedMs: run.complete ? at : null,
    );
  }

  RatioPuzzleSession withActiveTime(int measuredMs) => RatioPuzzleSession(
    id: id,
    seed: seed,
    tier: tier,
    actions: actions,
    activeMs: _checkedTime(measuredMs),
  );

  int _checkedTime(int measuredMs) {
    if (completedMs != null || measuredMs < activeMs) {
      throw const RatioPuzzleConflict();
    }
    return measuredMs;
  }

  @override
  bool isPrefixOf(RatioPuzzleSession other) =>
      id == other.id &&
      seed == other.seed &&
      tier == other.tier &&
      other.actions.startsWith(actions);

  @override
  Map<String, Object?> toRow() => {
    'game': RatioPuzzleDeck.gameId,
    'id': id,
    'seed': seed,
    'tier': tier.name,
    'actions': actions,
    'revision': revision,
    'generatorVersion': RatioPuzzleDeck.generatorVersion,
    'scoreVersion': RatioPuzzleRun.scoreVersion,
    'completedMs': completedMs,
    'activeMs': activeMs,
  };
}
