import '../framework/active_training_clock.dart';
import '../framework/choice_run.dart';
import '../framework/reference_session.dart';
import 'constraint_puzzle_rules.dart';

abstract interface class ConstraintPuzzleStore {
  Future<ConstraintPuzzleSession?> activeConstraintPuzzle();
  Future<ConstraintPuzzleSession?> latestConstraintPuzzle();
  Future<ConstraintPuzzleSession> startConstraintPuzzle({
    required int seed,
    required ConstraintPuzzleTier tier,
  });
  Future<ConstraintPuzzleSession> saveConstraintPuzzle(
    ConstraintPuzzleSession previous,
    String action, {
    required int activeMs,
  });
  Future<ConstraintPuzzleSession> saveConstraintPuzzleTime(
    ConstraintPuzzleSession previous,
    int activeMs,
  );
  Future<void> discardConstraintPuzzle(ConstraintPuzzleSession session);
}

final class ConstraintPuzzleConflict implements Exception {
  const ConstraintPuzzleConflict();
}

final class ConstraintPuzzleSession
    implements
        OrderedReferenceSession<ConstraintPuzzleSession>,
        RoundCheckpoint<ConstraintPuzzleRun> {
  ConstraintPuzzleSession({
    required this.id,
    required this.seed,
    required this.tier,
    required List<String> actions,
    required this.activeMs,
    this.completedMs,
  }) : actions = List.unmodifiable(actions) {
    final completion = completedMs;
    if (!_id.hasMatch(id) ||
        seed < 1 ||
        seed > ConstraintPuzzleDeck.maxSeed ||
        actions.length > maxActions ||
        activeMs < 0 ||
        activeMs > ActiveTrainingClock.maxMilliseconds ||
        (completion != null &&
            (completion < 0 || completion > 253402300799999)) ||
        replay().complete != (completion != null)) {
      throw const FormatException('Invalid Constraint Puzzle checkpoint.');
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

  factory ConstraintPuzzleSession.decode(Map<String, dynamic> row) {
    final id = row['id'];
    final seed = row['seed'];
    final tier = ConstraintPuzzleTier.values
        .where((tier) => tier.name == row['tier'])
        .firstOrNull;
    final actions = row['actions'];
    final time = row['activeMs'];
    final completion = row['completedMs'];
    if (row.length != _fields.length ||
        !_fields.every(row.containsKey) ||
        row['game'] != ConstraintPuzzleDeck.gameId ||
        row['generatorVersion'] != ConstraintPuzzleDeck.generatorVersion ||
        row['scoreVersion'] != ConstraintPuzzleRun.scoreVersion ||
        id is! String ||
        seed is! int ||
        tier == null ||
        actions is! List ||
        actions.length > maxActions ||
        actions.any((action) => action is! String || action.length > 2) ||
        row['revision'] is! int ||
        row['revision'] != actions.length ||
        time is! int ||
        (completion != null && completion is! int)) {
      throw const FormatException('Unsupported Constraint Puzzle checkpoint.');
    }
    return ConstraintPuzzleSession(
      id: id,
      seed: seed,
      tier: tier,
      actions: actions.cast<String>(),
      activeMs: time,
      completedMs: completion as int?,
    );
  }

  @override
  final String id;
  @override
  final int seed;
  final ConstraintPuzzleTier tier;
  final List<String> actions;
  @override
  final int activeMs;
  @override
  final int? completedMs;
  @override
  int get tierIndex => tier.index;
  @override
  int get revision => actions.length;
  @override
  bool get canEdit => completedMs == null && revision < maxActions;

  @override
  ConstraintPuzzleRun replay() {
    final run = ConstraintPuzzleRun(
      ConstraintPuzzleDeck(seed: seed, tier: tier),
    );
    for (final action in actions) {
      if (!run.apply(action)) {
        throw const FormatException(
          'Invalid Constraint Puzzle action history.',
        );
      }
    }
    return run;
  }

  ConstraintPuzzleSession advance(String action, int at, int measuredMs) {
    final run = replay();
    if (!canEdit || !run.apply(action)) throw const ConstraintPuzzleConflict();
    return ConstraintPuzzleSession(
      id: id,
      seed: seed,
      tier: tier,
      actions: [...actions, action],
      activeMs: _checkedTime(measuredMs),
      completedMs: run.complete ? at : null,
    );
  }

  ConstraintPuzzleSession withActiveTime(int measuredMs) =>
      ConstraintPuzzleSession(
        id: id,
        seed: seed,
        tier: tier,
        actions: actions,
        activeMs: _checkedTime(measuredMs),
      );

  int _checkedTime(int measuredMs) {
    if (completedMs != null || measuredMs < activeMs) {
      throw const ConstraintPuzzleConflict();
    }
    return measuredMs;
  }

  @override
  bool isPrefixOf(ConstraintPuzzleSession other) =>
      id == other.id &&
      seed == other.seed &&
      tier == other.tier &&
      revision <= other.revision &&
      actions.indexed.every((action) => other.actions[action.$1] == action.$2);

  @override
  Map<String, Object?> toRow() => {
    'game': ConstraintPuzzleDeck.gameId,
    'id': id,
    'seed': seed,
    'tier': tier.name,
    'actions': actions,
    'revision': revision,
    'generatorVersion': ConstraintPuzzleDeck.generatorVersion,
    'scoreVersion': ConstraintPuzzleRun.scoreVersion,
    'activeMs': activeMs,
    'completedMs': completedMs,
  };
}
