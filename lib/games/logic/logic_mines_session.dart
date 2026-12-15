import '../framework/active_training_clock.dart';
import '../framework/choice_run.dart';
import '../framework/reference_session.dart';
import 'grid_puzzle.dart';
import 'logic_mines_rules.dart';

abstract interface class LogicMinesStore {
  Future<LogicMinesSession?> activeLogicMines();
  Future<LogicMinesSession?> latestLogicMines();
  Future<LogicMinesSession> startLogicMines({
    required int seed,
    required LogicMinesTier tier,
  });
  Future<LogicMinesSession> saveLogicMines(
    LogicMinesSession previous,
    String action, {
    required int activeMs,
  });
  Future<LogicMinesSession> saveLogicMinesTime(
    LogicMinesSession previous,
    int activeMs,
  );
  Future<void> discardLogicMines(LogicMinesSession session);
}

final class LogicMinesConflict implements Exception {
  const LogicMinesConflict();
}

final class LogicMinesSession
    implements
        OrderedReferenceSession<LogicMinesSession>,
        RoundCheckpoint<LogicMinesRun> {
  LogicMinesSession({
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
        seed > LogicMinesDeck.maxSeed ||
        actions.length > maxActions(tier) ||
        activeMs < 0 ||
        activeMs > ActiveTrainingClock.maxMilliseconds ||
        (completion != null &&
            (completion < 0 || completion > 253402300799999)) ||
        replay().complete != (completion != null)) {
      throw const FormatException('Invalid Logic Mines checkpoint.');
    }
  }

  /// Each puzzle allows the edit budget, a check and an advance.
  static int maxActions(LogicMinesTier tier) =>
      tier.rounds * (GridPuzzleRun.maxEditsPerPuzzle + 2) - 1;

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

  factory LogicMinesSession.decode(Map<String, dynamic> row) {
    final id = row['id'];
    final seed = row['seed'];
    final tier = LogicMinesTier.values
        .where((tier) => tier.name == row['tier'])
        .firstOrNull;
    final actions = row['actions'];
    final time = row['activeMs'];
    final completion = row['completedMs'];
    if (row.length != _fields.length ||
        !_fields.every(row.containsKey) ||
        row['game'] != LogicMinesDeck.gameId ||
        row['generatorVersion'] != LogicMinesDeck.generatorVersion ||
        row['scoreVersion'] != logicMinesScoreVersion ||
        id is! String ||
        seed is! int ||
        tier == null ||
        actions is! String ||
        row['revision'] is! int ||
        row['revision'] != actions.length ||
        time is! int ||
        (completion != null && completion is! int)) {
      throw const FormatException('Unsupported Logic Mines checkpoint.');
    }
    return LogicMinesSession(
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
  final LogicMinesTier tier;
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
  LogicMinesRun replay() {
    final run = LogicMinesRun(LogicMinesDeck(seed: seed, tier: tier).puzzles);
    for (var index = 0; index < actions.length; index++) {
      if (!run.apply(actions[index])) {
        throw const FormatException('Invalid Logic Mines action history.');
      }
    }
    return run;
  }

  LogicMinesSession advance(String action, int at, int measuredMs) {
    final run = replay();
    if (!run.apply(action)) throw const LogicMinesConflict();
    return LogicMinesSession(
      id: id,
      seed: seed,
      tier: tier,
      actions: actions + action,
      activeMs: _checkedTime(measuredMs),
      completedMs: run.complete ? at : null,
    );
  }

  LogicMinesSession withActiveTime(int measuredMs) => LogicMinesSession(
    id: id,
    seed: seed,
    tier: tier,
    actions: actions,
    activeMs: _checkedTime(measuredMs),
  );

  int _checkedTime(int measuredMs) {
    if (completedMs != null || measuredMs < activeMs) {
      throw const LogicMinesConflict();
    }
    return measuredMs;
  }

  @override
  bool isPrefixOf(LogicMinesSession other) =>
      id == other.id &&
      seed == other.seed &&
      tier == other.tier &&
      other.actions.startsWith(actions);

  @override
  Map<String, Object?> toRow() => {
    'game': LogicMinesDeck.gameId,
    'id': id,
    'seed': seed,
    'tier': tier.name,
    'actions': actions,
    'revision': revision,
    'generatorVersion': LogicMinesDeck.generatorVersion,
    'scoreVersion': logicMinesScoreVersion,
    'completedMs': completedMs,
    'activeMs': activeMs,
  };
}
