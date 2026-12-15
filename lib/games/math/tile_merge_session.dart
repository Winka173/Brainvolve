import '../framework/active_training_clock.dart';
import '../framework/choice_run.dart';
import '../framework/reference_session.dart';
import 'tile_merge_rules.dart';

abstract interface class TileMergeStore {
  Future<TileMergeSession?> activeTileMerge();
  Future<TileMergeSession?> latestTileMerge();
  Future<TileMergeSession> startTileMerge({
    required int seed,
    required TileMergeTier tier,
  });
  Future<TileMergeSession> saveTileMerge(
    TileMergeSession previous,
    String action, {
    required int activeMs,
  });
  Future<TileMergeSession> saveTileMergeTime(
    TileMergeSession previous,
    int activeMs,
  );
  Future<void> discardTileMerge(TileMergeSession session);
}

final class TileMergeConflict implements Exception {
  const TileMergeConflict();
}

final class TileMergeSession
    implements
        OrderedReferenceSession<TileMergeSession>,
        RoundCheckpoint<TileMergeRun> {
  TileMergeSession({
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
        seed > TileMergeDeck.maxSeed ||
        actions.length > maxActions(tier) ||
        activeMs < 0 ||
        activeMs > ActiveTrainingClock.maxMilliseconds ||
        (completion != null &&
            (completion < 0 || completion > 253402300799999)) ||
        replay().complete != (completion != null)) {
      throw const FormatException('Invalid Tile Merge checkpoint.');
    }
  }

  /// Each puzzle allows the edit budget, a check and an advance.
  static int maxActions(TileMergeTier tier) => tier.moveLimit + 1;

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

  factory TileMergeSession.decode(Map<String, dynamic> row) {
    final id = row['id'];
    final seed = row['seed'];
    final tier = TileMergeTier.values
        .where((tier) => tier.name == row['tier'])
        .firstOrNull;
    final actions = row['actions'];
    final time = row['activeMs'];
    final completion = row['completedMs'];
    if (row.length != _fields.length ||
        !_fields.every(row.containsKey) ||
        row['game'] != TileMergeDeck.gameId ||
        row['generatorVersion'] != TileMergeDeck.generatorVersion ||
        row['scoreVersion'] != tileMergeScoreVersion ||
        id is! String ||
        seed is! int ||
        tier == null ||
        actions is! String ||
        row['revision'] is! int ||
        row['revision'] != actions.length ||
        time is! int ||
        (completion != null && completion is! int)) {
      throw const FormatException('Unsupported Tile Merge checkpoint.');
    }
    return TileMergeSession(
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
  final TileMergeTier tier;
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
  TileMergeRun replay() {
    final run = TileMergeRun(TileMergeDeck(seed: seed, tier: tier));
    for (var index = 0; index < actions.length; index++) {
      if (!run.apply(actions[index])) {
        throw const FormatException('Invalid Tile Merge action history.');
      }
    }
    return run;
  }

  TileMergeSession advance(String action, int at, int measuredMs) {
    final run = replay();
    if (!run.apply(action)) throw const TileMergeConflict();
    return TileMergeSession(
      id: id,
      seed: seed,
      tier: tier,
      actions: actions + action,
      activeMs: _checkedTime(measuredMs),
      completedMs: run.complete ? at : null,
    );
  }

  TileMergeSession withActiveTime(int measuredMs) => TileMergeSession(
    id: id,
    seed: seed,
    tier: tier,
    actions: actions,
    activeMs: _checkedTime(measuredMs),
  );

  int _checkedTime(int measuredMs) {
    if (completedMs != null || measuredMs < activeMs) {
      throw const TileMergeConflict();
    }
    return measuredMs;
  }

  @override
  bool isPrefixOf(TileMergeSession other) =>
      id == other.id &&
      seed == other.seed &&
      tier == other.tier &&
      other.actions.startsWith(actions);

  @override
  Map<String, Object?> toRow() => {
    'game': TileMergeDeck.gameId,
    'id': id,
    'seed': seed,
    'tier': tier.name,
    'actions': actions,
    'revision': revision,
    'generatorVersion': TileMergeDeck.generatorVersion,
    'scoreVersion': tileMergeScoreVersion,
    'completedMs': completedMs,
    'activeMs': activeMs,
  };
}
