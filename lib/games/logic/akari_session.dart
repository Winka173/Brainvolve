import '../framework/active_training_clock.dart';
import '../framework/choice_run.dart';
import '../framework/reference_session.dart';
import 'grid_puzzle.dart';
import 'akari_rules.dart';

abstract interface class AkariStore {
  Future<AkariSession?> activeAkari();
  Future<AkariSession?> latestAkari();
  Future<AkariSession> startAkari({required int seed, required AkariTier tier});
  Future<AkariSession> saveAkari(
    AkariSession previous,
    String action, {
    required int activeMs,
  });
  Future<AkariSession> saveAkariTime(AkariSession previous, int activeMs);
  Future<void> discardAkari(AkariSession session);
}

final class AkariConflict implements Exception {
  const AkariConflict();
}

final class AkariSession
    implements
        OrderedReferenceSession<AkariSession>,
        RoundCheckpoint<AkariRun> {
  AkariSession({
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
        seed > AkariDeck.maxSeed ||
        actions.length > maxActions(tier) ||
        activeMs < 0 ||
        activeMs > ActiveTrainingClock.maxMilliseconds ||
        (completion != null &&
            (completion < 0 || completion > 253402300799999)) ||
        replay().complete != (completion != null)) {
      throw const FormatException('Invalid Akari checkpoint.');
    }
  }

  /// Each puzzle allows the edit budget, a check and an advance.
  static int maxActions(AkariTier tier) =>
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

  factory AkariSession.decode(Map<String, dynamic> row) {
    final id = row['id'];
    final seed = row['seed'];
    final tier = AkariTier.values
        .where((tier) => tier.name == row['tier'])
        .firstOrNull;
    final actions = row['actions'];
    final time = row['activeMs'];
    final completion = row['completedMs'];
    if (row.length != _fields.length ||
        !_fields.every(row.containsKey) ||
        row['game'] != AkariDeck.gameId ||
        row['generatorVersion'] != AkariDeck.generatorVersion ||
        row['scoreVersion'] != akariScoreVersion ||
        id is! String ||
        seed is! int ||
        tier == null ||
        actions is! String ||
        row['revision'] is! int ||
        row['revision'] != actions.length ||
        time is! int ||
        (completion != null && completion is! int)) {
      throw const FormatException('Unsupported Akari checkpoint.');
    }
    return AkariSession(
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
  final AkariTier tier;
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
  AkariRun replay() {
    final run = AkariRun(AkariDeck(seed: seed, tier: tier).puzzles);
    for (var index = 0; index < actions.length; index++) {
      if (!run.apply(actions[index])) {
        throw const FormatException('Invalid Akari action history.');
      }
    }
    return run;
  }

  AkariSession advance(String action, int at, int measuredMs) {
    final run = replay();
    if (!run.apply(action)) throw const AkariConflict();
    return AkariSession(
      id: id,
      seed: seed,
      tier: tier,
      actions: actions + action,
      activeMs: _checkedTime(measuredMs),
      completedMs: run.complete ? at : null,
    );
  }

  AkariSession withActiveTime(int measuredMs) => AkariSession(
    id: id,
    seed: seed,
    tier: tier,
    actions: actions,
    activeMs: _checkedTime(measuredMs),
  );

  int _checkedTime(int measuredMs) {
    if (completedMs != null || measuredMs < activeMs) {
      throw const AkariConflict();
    }
    return measuredMs;
  }

  @override
  bool isPrefixOf(AkariSession other) =>
      id == other.id &&
      seed == other.seed &&
      tier == other.tier &&
      other.actions.startsWith(actions);

  @override
  Map<String, Object?> toRow() => {
    'game': AkariDeck.gameId,
    'id': id,
    'seed': seed,
    'tier': tier.name,
    'actions': actions,
    'revision': revision,
    'generatorVersion': AkariDeck.generatorVersion,
    'scoreVersion': akariScoreVersion,
    'completedMs': completedMs,
    'activeMs': activeMs,
  };
}
