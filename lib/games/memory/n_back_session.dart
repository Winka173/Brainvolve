import '../framework/active_training_clock.dart';
import '../framework/choice_run.dart';
import '../framework/reference_session.dart';
import 'n_back_rules.dart';

abstract interface class NBackStore {
  Future<NBackSession?> activeNBack();
  Future<NBackSession?> latestNBack();
  Future<NBackSession> startNBack({required int seed, required NBackTier tier});
  Future<NBackSession> saveNBack(
    NBackSession previous,
    String action, {
    required int activeMs,
  });
  Future<NBackSession> saveNBackTime(NBackSession previous, int activeMs);
  Future<void> discardNBack(NBackSession session);
}

final class NBackConflict implements Exception {
  const NBackConflict();
}

final class NBackSession
    implements
        OrderedReferenceSession<NBackSession>,
        RoundCheckpoint<NBackRun> {
  NBackSession({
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
        seed > NBackDeck.maxSeed ||
        actions.length > tier.n + tier.trials * (tier.dual ? 3 : 2) ||
        activeMs < 0 ||
        activeMs > ActiveTrainingClock.maxMilliseconds ||
        (completion != null &&
            (completion < 0 || completion > 253402300799999)) ||
        replay().complete != (completion != null)) {
      throw const FormatException('Invalid N-Back checkpoint.');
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

  factory NBackSession.decode(Map<String, dynamic> row) {
    final id = row['id'];
    final seed = row['seed'];
    final tier = NBackTier.values
        .where((tier) => tier.name == row['tier'])
        .firstOrNull;
    final actions = row['actions'];
    final time = row['activeMs'];
    final completion = row['completedMs'];
    if (row.length != _fields.length ||
        !_fields.every(row.containsKey) ||
        row['game'] != NBackDeck.gameId ||
        row['generatorVersion'] != NBackDeck.generatorVersion ||
        row['scoreVersion'] != NBackRun.scoreVersion ||
        id is! String ||
        seed is! int ||
        tier == null ||
        actions is! String ||
        row['revision'] is! int ||
        row['revision'] != actions.length ||
        time is! int ||
        (completion != null && completion is! int)) {
      throw const FormatException('Unsupported N-Back checkpoint.');
    }
    return NBackSession(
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
  final NBackTier tier;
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
  NBackRun replay() {
    final run = NBackRun(NBackDeck(seed: seed, tier: tier));
    for (var index = 0; index < actions.length; index++) {
      if (!run.apply(actions[index])) {
        throw const FormatException('Invalid N-Back action history.');
      }
    }
    return run;
  }

  NBackSession advance(String action, int at, int measuredMs) {
    final run = replay();
    if (!canEdit || !run.apply(action)) throw const NBackConflict();
    return NBackSession(
      id: id,
      seed: seed,
      tier: tier,
      actions: actions + action,
      activeMs: _checkedTime(measuredMs),
      completedMs: run.complete ? at : null,
    );
  }

  NBackSession withActiveTime(int measuredMs) => NBackSession(
    id: id,
    seed: seed,
    tier: tier,
    actions: actions,
    activeMs: _checkedTime(measuredMs),
  );

  int _checkedTime(int measuredMs) {
    if (completedMs != null || measuredMs < activeMs) {
      throw const NBackConflict();
    }
    return measuredMs;
  }

  @override
  bool isPrefixOf(NBackSession other) =>
      id == other.id &&
      seed == other.seed &&
      tier == other.tier &&
      other.actions.startsWith(actions);

  @override
  Map<String, Object?> toRow() => {
    'game': NBackDeck.gameId,
    'id': id,
    'seed': seed,
    'tier': tier.name,
    'actions': actions,
    'revision': revision,
    'generatorVersion': NBackDeck.generatorVersion,
    'scoreVersion': NBackRun.scoreVersion,
    'completedMs': completedMs,
    'activeMs': activeMs,
  };
}
