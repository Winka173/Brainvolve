import '../framework/active_training_clock.dart';
import '../framework/choice_run.dart';
import '../framework/reference_session.dart';
import 'prime_hunter_rules.dart';

abstract interface class PrimeHunterStore {
  Future<PrimeHunterSession?> activePrimeHunter();
  Future<PrimeHunterSession?> latestPrimeHunter();
  Future<PrimeHunterSession> startPrimeHunter({
    required int seed,
    required PrimeHunterTier tier,
  });
  Future<PrimeHunterSession> savePrimeHunter(
    PrimeHunterSession previous,
    String action, {
    required int activeMs,
  });
  Future<PrimeHunterSession> savePrimeHunterTime(
    PrimeHunterSession previous,
    int activeMs,
  );
  Future<void> discardPrimeHunter(PrimeHunterSession session);
}

final class PrimeHunterConflict implements Exception {
  const PrimeHunterConflict();
}

final class PrimeHunterSession
    implements
        OrderedReferenceSession<PrimeHunterSession>,
        RoundCheckpoint<PrimeHunterRun> {
  PrimeHunterSession({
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
        seed > PrimeHunterDeck.maxSeed ||
        actions.length > 1024 ||
        activeMs < 0 ||
        activeMs > ActiveTrainingClock.maxMilliseconds ||
        (completion != null &&
            (completion < 0 || completion > 253402300799999)) ||
        replay().complete != (completion != null)) {
      throw const FormatException('Invalid Prime Hunter checkpoint.');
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

  factory PrimeHunterSession.decode(Map<String, dynamic> row) {
    final id = row['id'];
    final seed = row['seed'];
    final tier = PrimeHunterTier.values
        .where((tier) => tier.name == row['tier'])
        .firstOrNull;
    final actions = row['actions'];
    final time = row['activeMs'];
    final completion = row['completedMs'];
    if (row.length != _fields.length ||
        !_fields.every(row.containsKey) ||
        row['game'] != PrimeHunterDeck.gameId ||
        row['generatorVersion'] != PrimeHunterDeck.generatorVersion ||
        row['scoreVersion'] != PrimeHunterRun.scoreVersion ||
        id is! String ||
        seed is! int ||
        tier == null ||
        actions is! String ||
        row['revision'] is! int ||
        row['revision'] != actions.length ||
        time is! int ||
        (completion != null && completion is! int)) {
      throw const FormatException('Unsupported Prime Hunter checkpoint.');
    }
    return PrimeHunterSession(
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
  final PrimeHunterTier tier;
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
  PrimeHunterRun replay() {
    final run = PrimeHunterRun(PrimeHunterDeck(seed: seed, tier: tier));
    for (var index = 0; index < actions.length; index++) {
      if (!run.apply(actions[index])) {
        throw const FormatException('Invalid Prime Hunter action history.');
      }
    }
    return run;
  }

  PrimeHunterSession advance(String action, int at, int measuredMs) {
    final run = replay();
    if (!run.apply(action)) throw const PrimeHunterConflict();
    return PrimeHunterSession(
      id: id,
      seed: seed,
      tier: tier,
      actions: actions + action,
      activeMs: _checkedTime(measuredMs),
      completedMs: run.complete ? at : null,
    );
  }

  PrimeHunterSession withActiveTime(int measuredMs) => PrimeHunterSession(
    id: id,
    seed: seed,
    tier: tier,
    actions: actions,
    activeMs: _checkedTime(measuredMs),
  );

  int _checkedTime(int measuredMs) {
    if (completedMs != null || measuredMs < activeMs) {
      throw const PrimeHunterConflict();
    }
    return measuredMs;
  }

  @override
  bool isPrefixOf(PrimeHunterSession other) =>
      id == other.id &&
      seed == other.seed &&
      tier == other.tier &&
      other.actions.startsWith(actions);

  @override
  Map<String, Object?> toRow() => {
    'game': PrimeHunterDeck.gameId,
    'id': id,
    'seed': seed,
    'tier': tier.name,
    'actions': actions,
    'revision': revision,
    'generatorVersion': PrimeHunterDeck.generatorVersion,
    'scoreVersion': PrimeHunterRun.scoreVersion,
    'completedMs': completedMs,
    'activeMs': activeMs,
  };
}
