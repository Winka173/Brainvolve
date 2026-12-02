import '../framework/active_training_clock.dart';
import '../framework/choice_run.dart';
import '../framework/reference_session.dart';
import 'number_recall_rules.dart';

abstract interface class NumberRecallStore {
  Future<NumberRecallSession?> activeNumberRecall();
  Future<NumberRecallSession?> latestNumberRecall();
  Future<NumberRecallSession> startNumberRecall({
    required int seed,
    required NumberRecallTier tier,
  });
  Future<NumberRecallSession> saveNumberRecall(
    NumberRecallSession previous,
    String action, {
    required int activeMs,
  });
  Future<NumberRecallSession> saveNumberRecallTime(
    NumberRecallSession previous,
    int activeMs,
  );
  Future<void> discardNumberRecall(NumberRecallSession session);
}

final class NumberRecallConflict implements Exception {
  const NumberRecallConflict();
}

final class NumberRecallSession
    implements
        OrderedReferenceSession<NumberRecallSession>,
        RoundCheckpoint<NumberRecallRun> {
  NumberRecallSession({
    required this.id,
    required this.seed,
    required this.tier,
    required List<String> actions,
    required this.activeMs,
    this.completedMs,
  }) : actions = List.unmodifiable(actions) {
    final completion = completedMs;
    if (!_id.hasMatch(id) ||
        seed < 1 ||
        seed > NumberRecallDeck.maxSeed ||
        actions.length > 3 * tier.rounds - 1 ||
        activeMs < 0 ||
        activeMs > ActiveTrainingClock.maxMilliseconds ||
        (completion != null &&
            (completion < 0 || completion > 253402300799999)) ||
        replay().complete != (completion != null)) {
      throw const FormatException('Invalid Number Recall checkpoint.');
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

  factory NumberRecallSession.decode(Map<String, dynamic> row) {
    final id = row['id'];
    final seed = row['seed'];
    final tier = NumberRecallTier.values
        .where((tier) => tier.name == row['tier'])
        .firstOrNull;
    final actions = row['actions'];
    final time = row['activeMs'];
    final completion = row['completedMs'];
    if (row.length != _fields.length ||
        !_fields.every(row.containsKey) ||
        row['game'] != NumberRecallDeck.gameId ||
        row['generatorVersion'] != NumberRecallDeck.generatorVersion ||
        row['scoreVersion'] != NumberRecallRun.scoreVersion ||
        id is! String ||
        seed is! int ||
        tier == null ||
        actions is! List ||
        actions.length > 3 * tier.rounds - 1 ||
        actions.any(
          (action) => action is! String || action.length > tier.longest,
        ) ||
        row['revision'] is! int ||
        row['revision'] != actions.length ||
        time is! int ||
        (completion != null && completion is! int)) {
      throw const FormatException('Unsupported Number Recall checkpoint.');
    }
    return NumberRecallSession(
      id: id,
      seed: seed,
      tier: tier,
      actions: actions.cast<String>(),
      activeMs: time,
      completedMs: completion as int?,
    );
  }

  @override
  final String id;
  @override
  final int seed;
  final NumberRecallTier tier;
  final List<String> actions;
  @override
  final int activeMs;
  @override
  final int? completedMs;
  @override
  int get tierIndex => tier.index;
  @override
  int get revision => actions.length;
  @override
  bool get canEdit => completedMs == null;

  @override
  NumberRecallRun replay() {
    final run = NumberRecallRun(NumberRecallDeck(seed: seed, tier: tier));
    for (final action in actions) {
      if (!run.apply(action)) {
        throw const FormatException('Invalid Number Recall action history.');
      }
    }
    return run;
  }

  NumberRecallSession advance(String action, int at, int measuredMs) {
    final run = replay();
    if (!run.apply(action)) throw const NumberRecallConflict();
    return NumberRecallSession(
      id: id,
      seed: seed,
      tier: tier,
      actions: [...actions, action],
      activeMs: _checkedTime(measuredMs),
      completedMs: run.complete ? at : null,
    );
  }

  NumberRecallSession withActiveTime(int measuredMs) => NumberRecallSession(
    id: id,
    seed: seed,
    tier: tier,
    actions: actions,
    activeMs: _checkedTime(measuredMs),
  );

  int _checkedTime(int measuredMs) {
    if (!canEdit || measuredMs < activeMs) throw const NumberRecallConflict();
    return measuredMs;
  }

  @override
  bool isPrefixOf(NumberRecallSession other) =>
      id == other.id &&
      seed == other.seed &&
      tier == other.tier &&
      revision <= other.revision &&
      actions.indexed.every((action) => other.actions[action.$1] == action.$2);

  @override
  Map<String, Object?> toRow() => {
    'game': NumberRecallDeck.gameId,
    'id': id,
    'seed': seed,
    'tier': tier.name,
    'actions': actions,
    'revision': revision,
    'generatorVersion': NumberRecallDeck.generatorVersion,
    'scoreVersion': NumberRecallRun.scoreVersion,
    'activeMs': activeMs,
    'completedMs': completedMs,
  };
}
