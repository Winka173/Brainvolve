import '../framework/active_training_clock.dart';
import '../framework/choice_run.dart';
import '../framework/reference_session.dart';
import 'synonym_match_rules.dart';

abstract interface class SynonymMatchStore {
  Future<SynonymMatchSession?> activeSynonymMatch();
  Future<SynonymMatchSession?> latestSynonymMatch();
  Future<SynonymMatchSession> startSynonymMatch({
    required int seed,
    required SynonymMatchTier tier,
  });
  Future<SynonymMatchSession> saveSynonymMatch(
    SynonymMatchSession previous,
    String action, {
    required int activeMs,
  });
  Future<SynonymMatchSession> saveSynonymMatchTime(
    SynonymMatchSession previous,
    int activeMs,
  );
  Future<void> discardSynonymMatch(SynonymMatchSession session);
}

final class SynonymMatchConflict implements Exception {
  const SynonymMatchConflict();
}

final class SynonymMatchSession
    implements
        OrderedReferenceSession<SynonymMatchSession>,
        RoundCheckpoint<SynonymMatchRun> {
  SynonymMatchSession({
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
        seed > SynonymMatchDeck.maxSeed ||
        actions.length > 2 * tier.rounds ||
        activeMs < 0 ||
        activeMs > ActiveTrainingClock.maxMilliseconds ||
        (completion != null &&
            (completion < 0 || completion > 253402300799999)) ||
        replay().complete != (completion != null)) {
      throw const FormatException('Invalid Synonym Match checkpoint.');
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

  factory SynonymMatchSession.decode(Map<String, dynamic> row) {
    final id = row['id'];
    final seed = row['seed'];
    final tier = SynonymMatchTier.values
        .where((tier) => tier.name == row['tier'])
        .firstOrNull;
    final actions = row['actions'];
    final time = row['activeMs'];
    final completion = row['completedMs'];
    if (row.length != _fields.length ||
        !_fields.every(row.containsKey) ||
        row['game'] != SynonymMatchDeck.gameId ||
        row['generatorVersion'] != SynonymMatchDeck.generatorVersion ||
        row['scoreVersion'] != SynonymMatchRun.scoreVersion ||
        id is! String ||
        seed is! int ||
        tier == null ||
        actions is! String ||
        row['revision'] is! int ||
        row['revision'] != actions.length ||
        time is! int ||
        (completion != null && completion is! int)) {
      throw const FormatException('Unsupported Synonym Match checkpoint.');
    }
    return SynonymMatchSession(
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
  final SynonymMatchTier tier;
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
  SynonymMatchRun replay() {
    final run = SynonymMatchRun(SynonymMatchDeck(seed: seed, tier: tier));
    for (var index = 0; index < actions.length; index++) {
      if (!run.apply(actions[index])) {
        throw const FormatException('Invalid Synonym Match action history.');
      }
    }
    return run;
  }

  SynonymMatchSession advance(String action, int at, int measuredMs) {
    final run = replay();
    if (!run.apply(action)) throw const SynonymMatchConflict();
    return SynonymMatchSession(
      id: id,
      seed: seed,
      tier: tier,
      actions: actions + action,
      activeMs: _checkedTime(measuredMs),
      completedMs: run.complete ? at : null,
    );
  }

  SynonymMatchSession withActiveTime(int measuredMs) => SynonymMatchSession(
    id: id,
    seed: seed,
    tier: tier,
    actions: actions,
    activeMs: _checkedTime(measuredMs),
  );

  int _checkedTime(int measuredMs) {
    if (completedMs != null || measuredMs < activeMs) {
      throw const SynonymMatchConflict();
    }
    return measuredMs;
  }

  @override
  bool isPrefixOf(SynonymMatchSession other) =>
      id == other.id &&
      seed == other.seed &&
      tier == other.tier &&
      other.actions.startsWith(actions);

  @override
  Map<String, Object?> toRow() => {
    'game': SynonymMatchDeck.gameId,
    'id': id,
    'seed': seed,
    'tier': tier.name,
    'actions': actions,
    'revision': revision,
    'generatorVersion': SynonymMatchDeck.generatorVersion,
    'scoreVersion': SynonymMatchRun.scoreVersion,
    'completedMs': completedMs,
    'activeMs': activeMs,
  };
}
