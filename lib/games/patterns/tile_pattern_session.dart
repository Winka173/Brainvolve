import '../framework/active_training_clock.dart';
import '../framework/choice_run.dart';
import '../framework/reference_session.dart';
import 'tile_pattern_rules.dart';

abstract interface class TilePatternStore {
  Future<TilePatternSession?> activeTilePattern();
  Future<TilePatternSession?> latestTilePattern();
  Future<TilePatternSession> startTilePattern({
    required int seed,
    required TilePatternTier tier,
  });
  Future<TilePatternSession> saveTilePattern(
    TilePatternSession previous,
    String action, {
    required int activeMs,
  });
  Future<TilePatternSession> saveTilePatternTime(
    TilePatternSession previous,
    int activeMs,
  );
  Future<void> discardTilePattern(TilePatternSession session);
}

final class TilePatternConflict implements Exception {
  const TilePatternConflict();
}

final class TilePatternSession
    implements
        OrderedReferenceSession<TilePatternSession>,
        RoundCheckpoint<TilePatternRun> {
  TilePatternSession({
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
        seed > TilePatternDeck.maxSeed ||
        actions.length > 2 * tier.rounds - 1 ||
        activeMs < 0 ||
        activeMs > ActiveTrainingClock.maxMilliseconds ||
        (completion != null &&
            (completion < 0 || completion > 253402300799999)) ||
        replay().complete != (completion != null)) {
      throw const FormatException('Invalid Tile Pattern checkpoint.');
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

  factory TilePatternSession.decode(Map<String, dynamic> row) {
    final id = row['id'];
    final seed = row['seed'];
    final tier = TilePatternTier.values
        .where((tier) => tier.name == row['tier'])
        .firstOrNull;
    final actions = row['actions'];
    final time = row['activeMs'];
    final completion = row['completedMs'];
    if (row.length != _fields.length ||
        !_fields.every(row.containsKey) ||
        row['game'] != TilePatternDeck.gameId ||
        row['generatorVersion'] != TilePatternDeck.generatorVersion ||
        row['scoreVersion'] != TilePatternRun.scoreVersion ||
        id is! String ||
        seed is! int ||
        tier == null ||
        actions is! String ||
        row['revision'] is! int ||
        row['revision'] != actions.length ||
        time is! int ||
        (completion != null && completion is! int)) {
      throw const FormatException('Unsupported Tile Pattern checkpoint.');
    }
    return TilePatternSession(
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
  final TilePatternTier tier;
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
  TilePatternRun replay() {
    final run = TilePatternRun(TilePatternDeck(seed: seed, tier: tier));
    for (var index = 0; index < actions.length; index++) {
      if (!run.apply(actions[index])) {
        throw const FormatException('Invalid Tile Pattern action history.');
      }
    }
    return run;
  }

  TilePatternSession advance(String action, int at, int measuredMs) {
    final run = replay();
    if (!run.apply(action)) throw const TilePatternConflict();
    return TilePatternSession(
      id: id,
      seed: seed,
      tier: tier,
      actions: actions + action,
      activeMs: _checkedTime(measuredMs),
      completedMs: run.complete ? at : null,
    );
  }

  TilePatternSession withActiveTime(int measuredMs) => TilePatternSession(
    id: id,
    seed: seed,
    tier: tier,
    actions: actions,
    activeMs: _checkedTime(measuredMs),
  );

  int _checkedTime(int measuredMs) {
    if (completedMs != null || measuredMs < activeMs) {
      throw const TilePatternConflict();
    }
    return measuredMs;
  }

  @override
  bool isPrefixOf(TilePatternSession other) =>
      id == other.id &&
      seed == other.seed &&
      tier == other.tier &&
      other.actions.startsWith(actions);

  @override
  Map<String, Object?> toRow() => {
    'game': TilePatternDeck.gameId,
    'id': id,
    'seed': seed,
    'tier': tier.name,
    'actions': actions,
    'revision': revision,
    'generatorVersion': TilePatternDeck.generatorVersion,
    'scoreVersion': TilePatternRun.scoreVersion,
    'completedMs': completedMs,
    'activeMs': activeMs,
  };
}
