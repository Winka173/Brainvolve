import '../framework/active_training_clock.dart';
import '../framework/choice_run.dart';
import '../framework/reference_session.dart';
import 'grid_puzzle.dart';
import 'takuzu_rules.dart';

abstract interface class TakuzuStore {
  Future<TakuzuSession?> activeTakuzu();
  Future<TakuzuSession?> latestTakuzu();
  Future<TakuzuSession> startTakuzu({
    required int seed,
    required TakuzuTier tier,
  });
  Future<TakuzuSession> saveTakuzu(
    TakuzuSession previous,
    String action, {
    required int activeMs,
  });
  Future<TakuzuSession> saveTakuzuTime(TakuzuSession previous, int activeMs);
  Future<void> discardTakuzu(TakuzuSession session);
}

final class TakuzuConflict implements Exception {
  const TakuzuConflict();
}

final class TakuzuSession
    implements
        OrderedReferenceSession<TakuzuSession>,
        RoundCheckpoint<TakuzuRun> {
  TakuzuSession({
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
        seed > TakuzuDeck.maxSeed ||
        actions.length > maxActions(tier) ||
        activeMs < 0 ||
        activeMs > ActiveTrainingClock.maxMilliseconds ||
        (completion != null &&
            (completion < 0 || completion > 253402300799999)) ||
        replay().complete != (completion != null)) {
      throw const FormatException('Invalid Takuzu checkpoint.');
    }
  }

  /// Each puzzle allows the edit budget, a check and an advance.
  static int maxActions(TakuzuTier tier) =>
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

  factory TakuzuSession.decode(Map<String, dynamic> row) {
    final id = row['id'];
    final seed = row['seed'];
    final tier = TakuzuTier.values
        .where((tier) => tier.name == row['tier'])
        .firstOrNull;
    final actions = row['actions'];
    final time = row['activeMs'];
    final completion = row['completedMs'];
    if (row.length != _fields.length ||
        !_fields.every(row.containsKey) ||
        row['game'] != TakuzuDeck.gameId ||
        row['generatorVersion'] != TakuzuDeck.generatorVersion ||
        row['scoreVersion'] != takuzuScoreVersion ||
        id is! String ||
        seed is! int ||
        tier == null ||
        actions is! String ||
        row['revision'] is! int ||
        row['revision'] != actions.length ||
        time is! int ||
        (completion != null && completion is! int)) {
      throw const FormatException('Unsupported Takuzu checkpoint.');
    }
    return TakuzuSession(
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
  final TakuzuTier tier;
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
  TakuzuRun replay() {
    final run = TakuzuRun(TakuzuDeck(seed: seed, tier: tier).puzzles);
    for (var index = 0; index < actions.length; index++) {
      if (!run.apply(actions[index])) {
        throw const FormatException('Invalid Takuzu action history.');
      }
    }
    return run;
  }

  TakuzuSession advance(String action, int at, int measuredMs) {
    final run = replay();
    if (!run.apply(action)) throw const TakuzuConflict();
    return TakuzuSession(
      id: id,
      seed: seed,
      tier: tier,
      actions: actions + action,
      activeMs: _checkedTime(measuredMs),
      completedMs: run.complete ? at : null,
    );
  }

  TakuzuSession withActiveTime(int measuredMs) => TakuzuSession(
    id: id,
    seed: seed,
    tier: tier,
    actions: actions,
    activeMs: _checkedTime(measuredMs),
  );

  int _checkedTime(int measuredMs) {
    if (completedMs != null || measuredMs < activeMs) {
      throw const TakuzuConflict();
    }
    return measuredMs;
  }

  @override
  bool isPrefixOf(TakuzuSession other) =>
      id == other.id &&
      seed == other.seed &&
      tier == other.tier &&
      other.actions.startsWith(actions);

  @override
  Map<String, Object?> toRow() => {
    'game': TakuzuDeck.gameId,
    'id': id,
    'seed': seed,
    'tier': tier.name,
    'actions': actions,
    'revision': revision,
    'generatorVersion': TakuzuDeck.generatorVersion,
    'scoreVersion': takuzuScoreVersion,
    'completedMs': completedMs,
    'activeMs': activeMs,
  };
}
