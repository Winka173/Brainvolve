import '../framework/active_training_clock.dart';
import '../framework/choice_run.dart';
import '../framework/reference_session.dart';
import 'grid_puzzle.dart';
import 'star_battle_rules.dart';

abstract interface class StarBattleStore {
  Future<StarBattleSession?> activeStarBattle();
  Future<StarBattleSession?> latestStarBattle();
  Future<StarBattleSession> startStarBattle({
    required int seed,
    required StarBattleTier tier,
  });
  Future<StarBattleSession> saveStarBattle(
    StarBattleSession previous,
    String action, {
    required int activeMs,
  });
  Future<StarBattleSession> saveStarBattleTime(
    StarBattleSession previous,
    int activeMs,
  );
  Future<void> discardStarBattle(StarBattleSession session);
}

final class StarBattleConflict implements Exception {
  const StarBattleConflict();
}

final class StarBattleSession
    implements
        OrderedReferenceSession<StarBattleSession>,
        RoundCheckpoint<StarBattleRun> {
  StarBattleSession({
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
        seed > StarBattleDeck.maxSeed ||
        actions.length > maxActions(tier) ||
        activeMs < 0 ||
        activeMs > ActiveTrainingClock.maxMilliseconds ||
        (completion != null &&
            (completion < 0 || completion > 253402300799999)) ||
        replay().complete != (completion != null)) {
      throw const FormatException('Invalid Star Places checkpoint.');
    }
  }

  /// Each puzzle allows the edit budget, a check and an advance.
  static int maxActions(StarBattleTier tier) =>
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

  factory StarBattleSession.decode(Map<String, dynamic> row) {
    final id = row['id'];
    final seed = row['seed'];
    final tier = StarBattleTier.values
        .where((tier) => tier.name == row['tier'])
        .firstOrNull;
    final actions = row['actions'];
    final time = row['activeMs'];
    final completion = row['completedMs'];
    if (row.length != _fields.length ||
        !_fields.every(row.containsKey) ||
        row['game'] != StarBattleDeck.gameId ||
        row['generatorVersion'] != StarBattleDeck.generatorVersion ||
        row['scoreVersion'] != starBattleScoreVersion ||
        id is! String ||
        seed is! int ||
        tier == null ||
        actions is! String ||
        row['revision'] is! int ||
        row['revision'] != actions.length ||
        time is! int ||
        (completion != null && completion is! int)) {
      throw const FormatException('Unsupported Star Places checkpoint.');
    }
    return StarBattleSession(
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
  final StarBattleTier tier;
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
  StarBattleRun replay() {
    final run = StarBattleRun(StarBattleDeck(seed: seed, tier: tier).puzzles);
    for (var index = 0; index < actions.length; index++) {
      if (!run.apply(actions[index])) {
        throw const FormatException('Invalid Star Places action history.');
      }
    }
    return run;
  }

  StarBattleSession advance(String action, int at, int measuredMs) {
    final run = replay();
    if (!run.apply(action)) throw const StarBattleConflict();
    return StarBattleSession(
      id: id,
      seed: seed,
      tier: tier,
      actions: actions + action,
      activeMs: _checkedTime(measuredMs),
      completedMs: run.complete ? at : null,
    );
  }

  StarBattleSession withActiveTime(int measuredMs) => StarBattleSession(
    id: id,
    seed: seed,
    tier: tier,
    actions: actions,
    activeMs: _checkedTime(measuredMs),
  );

  int _checkedTime(int measuredMs) {
    if (completedMs != null || measuredMs < activeMs) {
      throw const StarBattleConflict();
    }
    return measuredMs;
  }

  @override
  bool isPrefixOf(StarBattleSession other) =>
      id == other.id &&
      seed == other.seed &&
      tier == other.tier &&
      other.actions.startsWith(actions);

  @override
  Map<String, Object?> toRow() => {
    'game': StarBattleDeck.gameId,
    'id': id,
    'seed': seed,
    'tier': tier.name,
    'actions': actions,
    'revision': revision,
    'generatorVersion': StarBattleDeck.generatorVersion,
    'scoreVersion': starBattleScoreVersion,
    'completedMs': completedMs,
    'activeMs': activeMs,
  };
}
