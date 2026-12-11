import '../framework/active_training_clock.dart';
import '../framework/choice_run.dart';
import '../framework/reference_session.dart';
import 'sequence_evolution_rules.dart';

abstract interface class SequenceEvolutionStore {
  Future<SequenceEvolutionSession?> activeSequenceEvolution();
  Future<SequenceEvolutionSession?> latestSequenceEvolution();
  Future<SequenceEvolutionSession> startSequenceEvolution({
    required int seed,
    required SequenceEvolutionTier tier,
  });
  Future<SequenceEvolutionSession> saveSequenceEvolution(
    SequenceEvolutionSession previous,
    String action, {
    required int activeMs,
  });
  Future<SequenceEvolutionSession> saveSequenceEvolutionTime(
    SequenceEvolutionSession previous,
    int activeMs,
  );
  Future<void> discardSequenceEvolution(SequenceEvolutionSession session);
}

final class SequenceEvolutionConflict implements Exception {
  const SequenceEvolutionConflict();
}

final class SequenceEvolutionSession
    implements
        OrderedReferenceSession<SequenceEvolutionSession>,
        RoundCheckpoint<SequenceEvolutionRun> {
  SequenceEvolutionSession({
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
        seed > SequenceEvolutionDeck.maxSeed ||
        actions.length > 2 * tier.rounds - 1 ||
        activeMs < 0 ||
        activeMs > ActiveTrainingClock.maxMilliseconds ||
        (completion != null &&
            (completion < 0 || completion > 253402300799999)) ||
        replay().complete != (completion != null)) {
      throw const FormatException('Invalid Sequence Evolution checkpoint.');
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

  factory SequenceEvolutionSession.decode(Map<String, dynamic> row) {
    final id = row['id'];
    final seed = row['seed'];
    final tier = SequenceEvolutionTier.values
        .where((tier) => tier.name == row['tier'])
        .firstOrNull;
    final actions = row['actions'];
    final time = row['activeMs'];
    final completion = row['completedMs'];
    if (row.length != _fields.length ||
        !_fields.every(row.containsKey) ||
        row['game'] != SequenceEvolutionDeck.gameId ||
        row['generatorVersion'] != SequenceEvolutionDeck.generatorVersion ||
        row['scoreVersion'] != SequenceEvolutionRun.scoreVersion ||
        id is! String ||
        seed is! int ||
        tier == null ||
        actions is! String ||
        row['revision'] is! int ||
        row['revision'] != actions.length ||
        time is! int ||
        (completion != null && completion is! int)) {
      throw const FormatException('Unsupported Sequence Evolution checkpoint.');
    }
    return SequenceEvolutionSession(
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
  final SequenceEvolutionTier tier;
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
  SequenceEvolutionRun replay() {
    final run = SequenceEvolutionRun(
      SequenceEvolutionDeck(seed: seed, tier: tier),
    );
    for (var index = 0; index < actions.length; index++) {
      if (!run.apply(actions[index])) {
        throw const FormatException(
          'Invalid Sequence Evolution action history.',
        );
      }
    }
    return run;
  }

  SequenceEvolutionSession advance(String action, int at, int measuredMs) {
    final run = replay();
    if (!run.apply(action)) throw const SequenceEvolutionConflict();
    return SequenceEvolutionSession(
      id: id,
      seed: seed,
      tier: tier,
      actions: actions + action,
      activeMs: _checkedTime(measuredMs),
      completedMs: run.complete ? at : null,
    );
  }

  SequenceEvolutionSession withActiveTime(int measuredMs) =>
      SequenceEvolutionSession(
        id: id,
        seed: seed,
        tier: tier,
        actions: actions,
        activeMs: _checkedTime(measuredMs),
      );

  int _checkedTime(int measuredMs) {
    if (completedMs != null || measuredMs < activeMs) {
      throw const SequenceEvolutionConflict();
    }
    return measuredMs;
  }

  @override
  bool isPrefixOf(SequenceEvolutionSession other) =>
      id == other.id &&
      seed == other.seed &&
      tier == other.tier &&
      other.actions.startsWith(actions);

  @override
  Map<String, Object?> toRow() => {
    'game': SequenceEvolutionDeck.gameId,
    'id': id,
    'seed': seed,
    'tier': tier.name,
    'actions': actions,
    'revision': revision,
    'generatorVersion': SequenceEvolutionDeck.generatorVersion,
    'scoreVersion': SequenceEvolutionRun.scoreVersion,
    'completedMs': completedMs,
    'activeMs': activeMs,
  };
}
