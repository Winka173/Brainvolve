import '../framework/active_training_clock.dart';
import '../framework/choice_run.dart';
import '../framework/reference_session.dart';
import 'grid_puzzle.dart';
import 'ken_ken_rules.dart';

abstract interface class KenKenStore {
  Future<KenKenSession?> activeKenKen();
  Future<KenKenSession?> latestKenKen();
  Future<KenKenSession> startKenKen({
    required int seed,
    required KenKenTier tier,
  });
  Future<KenKenSession> saveKenKen(
    KenKenSession previous,
    String action, {
    required int activeMs,
  });
  Future<KenKenSession> saveKenKenTime(KenKenSession previous, int activeMs);
  Future<void> discardKenKen(KenKenSession session);
}

final class KenKenConflict implements Exception {
  const KenKenConflict();
}

final class KenKenSession
    implements
        OrderedReferenceSession<KenKenSession>,
        RoundCheckpoint<KenKenRun> {
  KenKenSession({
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
        seed > KenKenDeck.maxSeed ||
        actions.length > maxActions(tier) ||
        activeMs < 0 ||
        activeMs > ActiveTrainingClock.maxMilliseconds ||
        (completion != null &&
            (completion < 0 || completion > 253402300799999)) ||
        replay().complete != (completion != null)) {
      throw const FormatException('Invalid Cage Sums checkpoint.');
    }
  }

  /// Each puzzle allows the edit budget, a check and an advance.
  static int maxActions(KenKenTier tier) =>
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

  factory KenKenSession.decode(Map<String, dynamic> row) {
    final id = row['id'];
    final seed = row['seed'];
    final tier = KenKenTier.values
        .where((tier) => tier.name == row['tier'])
        .firstOrNull;
    final actions = row['actions'];
    final time = row['activeMs'];
    final completion = row['completedMs'];
    if (row.length != _fields.length ||
        !_fields.every(row.containsKey) ||
        row['game'] != KenKenDeck.gameId ||
        row['generatorVersion'] != KenKenDeck.generatorVersion ||
        row['scoreVersion'] != kenKenScoreVersion ||
        id is! String ||
        seed is! int ||
        tier == null ||
        actions is! String ||
        row['revision'] is! int ||
        row['revision'] != actions.length ||
        time is! int ||
        (completion != null && completion is! int)) {
      throw const FormatException('Unsupported Cage Sums checkpoint.');
    }
    return KenKenSession(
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
  final KenKenTier tier;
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
  KenKenRun replay() {
    final run = KenKenRun(
      KenKenDeck(seed: seed, tier: tier).puzzles,
      input: GridInput.pad,
    );
    for (var index = 0; index < actions.length; index++) {
      if (!run.apply(actions[index])) {
        throw const FormatException('Invalid Cage Sums action history.');
      }
    }
    return run;
  }

  KenKenSession advance(String action, int at, int measuredMs) {
    final run = replay();
    if (!run.apply(action)) throw const KenKenConflict();
    return KenKenSession(
      id: id,
      seed: seed,
      tier: tier,
      actions: actions + action,
      activeMs: _checkedTime(measuredMs),
      completedMs: run.complete ? at : null,
    );
  }

  KenKenSession withActiveTime(int measuredMs) => KenKenSession(
    id: id,
    seed: seed,
    tier: tier,
    actions: actions,
    activeMs: _checkedTime(measuredMs),
  );

  int _checkedTime(int measuredMs) {
    if (completedMs != null || measuredMs < activeMs) {
      throw const KenKenConflict();
    }
    return measuredMs;
  }

  @override
  bool isPrefixOf(KenKenSession other) =>
      id == other.id &&
      seed == other.seed &&
      tier == other.tier &&
      other.actions.startsWith(actions);

  @override
  Map<String, Object?> toRow() => {
    'game': KenKenDeck.gameId,
    'id': id,
    'seed': seed,
    'tier': tier.name,
    'actions': actions,
    'revision': revision,
    'generatorVersion': KenKenDeck.generatorVersion,
    'scoreVersion': kenKenScoreVersion,
    'completedMs': completedMs,
    'activeMs': activeMs,
  };
}
