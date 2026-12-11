import '../framework/active_training_clock.dart';
import '../framework/choice_run.dart';
import '../framework/reference_session.dart';
import 'circuit_puzzle_rules.dart';

abstract interface class CircuitPuzzleStore {
  Future<CircuitPuzzleSession?> activeCircuitPuzzle();
  Future<CircuitPuzzleSession?> latestCircuitPuzzle();
  Future<CircuitPuzzleSession> startCircuitPuzzle({
    required int seed,
    required CircuitPuzzleTier tier,
  });
  Future<CircuitPuzzleSession> saveCircuitPuzzle(
    CircuitPuzzleSession previous,
    String action, {
    required int activeMs,
  });
  Future<CircuitPuzzleSession> saveCircuitPuzzleTime(
    CircuitPuzzleSession previous,
    int activeMs,
  );
  Future<void> discardCircuitPuzzle(CircuitPuzzleSession session);
}

final class CircuitPuzzleConflict implements Exception {
  const CircuitPuzzleConflict();
}

final class CircuitPuzzleSession
    implements
        OrderedReferenceSession<CircuitPuzzleSession>,
        RoundCheckpoint<CircuitPuzzleRun> {
  CircuitPuzzleSession({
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
        seed > CircuitPuzzleDeck.maxSeed ||
        actions.length > maxActions(tier) ||
        activeMs < 0 ||
        activeMs > ActiveTrainingClock.maxMilliseconds ||
        (completion != null &&
            (completion < 0 || completion > 253402300799999)) ||
        replay().complete != (completion != null)) {
      throw const FormatException('Invalid Circuit Puzzle checkpoint.');
    }
  }

  /// Each puzzle allows the edit budget, a check and an advance.
  static int maxActions(CircuitPuzzleTier tier) =>
      tier.rounds * (CircuitPuzzleRun.editLimit + 2) - 1;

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

  factory CircuitPuzzleSession.decode(Map<String, dynamic> row) {
    final id = row['id'];
    final seed = row['seed'];
    final tier = CircuitPuzzleTier.values
        .where((tier) => tier.name == row['tier'])
        .firstOrNull;
    final actions = row['actions'];
    final time = row['activeMs'];
    final completion = row['completedMs'];
    if (row.length != _fields.length ||
        !_fields.every(row.containsKey) ||
        row['game'] != CircuitPuzzleDeck.gameId ||
        row['generatorVersion'] != CircuitPuzzleDeck.generatorVersion ||
        row['scoreVersion'] != CircuitPuzzleRun.scoreVersion ||
        id is! String ||
        seed is! int ||
        tier == null ||
        actions is! String ||
        row['revision'] is! int ||
        row['revision'] != actions.length ||
        time is! int ||
        (completion != null && completion is! int)) {
      throw const FormatException('Unsupported Circuit Puzzle checkpoint.');
    }
    return CircuitPuzzleSession(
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
  final CircuitPuzzleTier tier;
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
  CircuitPuzzleRun replay() {
    final run = CircuitPuzzleRun(CircuitPuzzleDeck(seed: seed, tier: tier));
    for (var index = 0; index < actions.length; index++) {
      if (!run.apply(actions[index])) {
        throw const FormatException('Invalid Circuit Puzzle action history.');
      }
    }
    return run;
  }

  CircuitPuzzleSession advance(String action, int at, int measuredMs) {
    final run = replay();
    if (!run.apply(action)) throw const CircuitPuzzleConflict();
    return CircuitPuzzleSession(
      id: id,
      seed: seed,
      tier: tier,
      actions: actions + action,
      activeMs: _checkedTime(measuredMs),
      completedMs: run.complete ? at : null,
    );
  }

  CircuitPuzzleSession withActiveTime(int measuredMs) => CircuitPuzzleSession(
    id: id,
    seed: seed,
    tier: tier,
    actions: actions,
    activeMs: _checkedTime(measuredMs),
  );

  int _checkedTime(int measuredMs) {
    if (completedMs != null || measuredMs < activeMs) {
      throw const CircuitPuzzleConflict();
    }
    return measuredMs;
  }

  @override
  bool isPrefixOf(CircuitPuzzleSession other) =>
      id == other.id &&
      seed == other.seed &&
      tier == other.tier &&
      other.actions.startsWith(actions);

  @override
  Map<String, Object?> toRow() => {
    'game': CircuitPuzzleDeck.gameId,
    'id': id,
    'seed': seed,
    'tier': tier.name,
    'actions': actions,
    'revision': revision,
    'generatorVersion': CircuitPuzzleDeck.generatorVersion,
    'scoreVersion': CircuitPuzzleRun.scoreVersion,
    'completedMs': completedMs,
    'activeMs': activeMs,
  };
}
