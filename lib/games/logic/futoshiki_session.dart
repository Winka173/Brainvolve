import '../framework/active_training_clock.dart';
import '../framework/choice_run.dart';
import '../framework/reference_session.dart';
import 'grid_puzzle.dart';
import 'futoshiki_rules.dart';

abstract interface class FutoshikiStore {
  Future<FutoshikiSession?> activeFutoshiki();
  Future<FutoshikiSession?> latestFutoshiki();
  Future<FutoshikiSession> startFutoshiki({
    required int seed,
    required FutoshikiTier tier,
  });
  Future<FutoshikiSession> saveFutoshiki(
    FutoshikiSession previous,
    String action, {
    required int activeMs,
  });
  Future<FutoshikiSession> saveFutoshikiTime(
    FutoshikiSession previous,
    int activeMs,
  );
  Future<void> discardFutoshiki(FutoshikiSession session);
}

final class FutoshikiConflict implements Exception {
  const FutoshikiConflict();
}

final class FutoshikiSession
    implements
        OrderedReferenceSession<FutoshikiSession>,
        RoundCheckpoint<FutoshikiRun> {
  FutoshikiSession({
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
        seed > FutoshikiDeck.maxSeed ||
        actions.length > maxActions(tier) ||
        activeMs < 0 ||
        activeMs > ActiveTrainingClock.maxMilliseconds ||
        (completion != null &&
            (completion < 0 || completion > 253402300799999)) ||
        replay().complete != (completion != null)) {
      throw const FormatException('Invalid Futoshiki checkpoint.');
    }
  }

  /// Each puzzle allows the edit budget, a check and an advance.
  static int maxActions(FutoshikiTier tier) =>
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

  factory FutoshikiSession.decode(Map<String, dynamic> row) {
    final id = row['id'];
    final seed = row['seed'];
    final tier = FutoshikiTier.values
        .where((tier) => tier.name == row['tier'])
        .firstOrNull;
    final actions = row['actions'];
    final time = row['activeMs'];
    final completion = row['completedMs'];
    if (row.length != _fields.length ||
        !_fields.every(row.containsKey) ||
        row['game'] != FutoshikiDeck.gameId ||
        row['generatorVersion'] != FutoshikiDeck.generatorVersion ||
        row['scoreVersion'] != futoshikiScoreVersion ||
        id is! String ||
        seed is! int ||
        tier == null ||
        actions is! String ||
        row['revision'] is! int ||
        row['revision'] != actions.length ||
        time is! int ||
        (completion != null && completion is! int)) {
      throw const FormatException('Unsupported Futoshiki checkpoint.');
    }
    return FutoshikiSession(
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
  final FutoshikiTier tier;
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
  FutoshikiRun replay() {
    final run = FutoshikiRun(
      FutoshikiDeck(seed: seed, tier: tier).puzzles,
      input: GridInput.pad,
    );
    for (var index = 0; index < actions.length; index++) {
      if (!run.apply(actions[index])) {
        throw const FormatException('Invalid Futoshiki action history.');
      }
    }
    return run;
  }

  FutoshikiSession advance(String action, int at, int measuredMs) {
    final run = replay();
    if (!run.apply(action)) throw const FutoshikiConflict();
    return FutoshikiSession(
      id: id,
      seed: seed,
      tier: tier,
      actions: actions + action,
      activeMs: _checkedTime(measuredMs),
      completedMs: run.complete ? at : null,
    );
  }

  FutoshikiSession withActiveTime(int measuredMs) => FutoshikiSession(
    id: id,
    seed: seed,
    tier: tier,
    actions: actions,
    activeMs: _checkedTime(measuredMs),
  );

  int _checkedTime(int measuredMs) {
    if (completedMs != null || measuredMs < activeMs) {
      throw const FutoshikiConflict();
    }
    return measuredMs;
  }

  @override
  bool isPrefixOf(FutoshikiSession other) =>
      id == other.id &&
      seed == other.seed &&
      tier == other.tier &&
      other.actions.startsWith(actions);

  @override
  Map<String, Object?> toRow() => {
    'game': FutoshikiDeck.gameId,
    'id': id,
    'seed': seed,
    'tier': tier.name,
    'actions': actions,
    'revision': revision,
    'generatorVersion': FutoshikiDeck.generatorVersion,
    'scoreVersion': futoshikiScoreVersion,
    'completedMs': completedMs,
    'activeMs': activeMs,
  };
}
