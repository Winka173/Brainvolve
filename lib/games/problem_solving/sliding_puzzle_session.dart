import '../framework/active_training_clock.dart';
import '../framework/choice_run.dart';
import '../framework/reference_session.dart';
import 'sliding_puzzle_rules.dart';

abstract interface class SlidingPuzzleStore {
  Future<SlidingPuzzleSession?> activeSlidingPuzzle();
  Future<SlidingPuzzleSession?> latestSlidingPuzzle();
  Future<SlidingPuzzleSession> startSlidingPuzzle({
    required int seed,
    required SlidingPuzzleTier tier,
  });
  Future<SlidingPuzzleSession> saveSlidingPuzzle(
    SlidingPuzzleSession previous,
    String action, {
    required int activeMs,
  });
  Future<SlidingPuzzleSession> saveSlidingPuzzleTime(
    SlidingPuzzleSession previous,
    int activeMs,
  );
  Future<void> discardSlidingPuzzle(SlidingPuzzleSession session);
}

final class SlidingPuzzleConflict implements Exception {
  const SlidingPuzzleConflict();
}

final class SlidingPuzzleSession
    implements
        OrderedReferenceSession<SlidingPuzzleSession>,
        RoundCheckpoint<SlidingPuzzleRun> {
  SlidingPuzzleSession({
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
        seed > SlidingPuzzleDeck.maxSeed ||
        actions.length > maxActions(tier) ||
        activeMs < 0 ||
        activeMs > ActiveTrainingClock.maxMilliseconds ||
        (completion != null &&
            (completion < 0 || completion > 253402300799999)) ||
        replay().complete != (completion != null)) {
      throw const FormatException('Invalid Sliding Puzzle checkpoint.');
    }
  }

  /// Each puzzle allows the edit budget, a check and an advance.
  static int maxActions(SlidingPuzzleTier tier) =>
      tier.rounds * (SlidingPuzzleRun.editLimit + 2) - 1;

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

  factory SlidingPuzzleSession.decode(Map<String, dynamic> row) {
    final id = row['id'];
    final seed = row['seed'];
    final tier = SlidingPuzzleTier.values
        .where((tier) => tier.name == row['tier'])
        .firstOrNull;
    final actions = row['actions'];
    final time = row['activeMs'];
    final completion = row['completedMs'];
    if (row.length != _fields.length ||
        !_fields.every(row.containsKey) ||
        row['game'] != SlidingPuzzleDeck.gameId ||
        row['generatorVersion'] != SlidingPuzzleDeck.generatorVersion ||
        row['scoreVersion'] != SlidingPuzzleRun.scoreVersion ||
        id is! String ||
        seed is! int ||
        tier == null ||
        actions is! String ||
        row['revision'] is! int ||
        row['revision'] != actions.length ||
        time is! int ||
        (completion != null && completion is! int)) {
      throw const FormatException('Unsupported Sliding Puzzle checkpoint.');
    }
    return SlidingPuzzleSession(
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
  final SlidingPuzzleTier tier;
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
  SlidingPuzzleRun replay() {
    final run = SlidingPuzzleRun(SlidingPuzzleDeck(seed: seed, tier: tier));
    for (var index = 0; index < actions.length; index++) {
      if (!run.apply(actions[index])) {
        throw const FormatException('Invalid Sliding Puzzle action history.');
      }
    }
    return run;
  }

  SlidingPuzzleSession advance(String action, int at, int measuredMs) {
    final run = replay();
    if (!run.apply(action)) throw const SlidingPuzzleConflict();
    return SlidingPuzzleSession(
      id: id,
      seed: seed,
      tier: tier,
      actions: actions + action,
      activeMs: _checkedTime(measuredMs),
      completedMs: run.complete ? at : null,
    );
  }

  SlidingPuzzleSession withActiveTime(int measuredMs) => SlidingPuzzleSession(
    id: id,
    seed: seed,
    tier: tier,
    actions: actions,
    activeMs: _checkedTime(measuredMs),
  );

  int _checkedTime(int measuredMs) {
    if (completedMs != null || measuredMs < activeMs) {
      throw const SlidingPuzzleConflict();
    }
    return measuredMs;
  }

  @override
  bool isPrefixOf(SlidingPuzzleSession other) =>
      id == other.id &&
      seed == other.seed &&
      tier == other.tier &&
      other.actions.startsWith(actions);

  @override
  Map<String, Object?> toRow() => {
    'game': SlidingPuzzleDeck.gameId,
    'id': id,
    'seed': seed,
    'tier': tier.name,
    'actions': actions,
    'revision': revision,
    'generatorVersion': SlidingPuzzleDeck.generatorVersion,
    'scoreVersion': SlidingPuzzleRun.scoreVersion,
    'completedMs': completedMs,
    'activeMs': activeMs,
  };
}
