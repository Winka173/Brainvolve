import '../framework/active_training_clock.dart';
import '../framework/choice_run.dart';
import '../framework/reference_session.dart';
import 'memory_reaction_rules.dart';

abstract interface class MemoryReactionStore {
  Future<MemoryReactionSession?> activeMemoryReaction();
  Future<MemoryReactionSession?> latestMemoryReaction();
  Future<MemoryReactionSession> startMemoryReaction({
    required int seed,
    required MemoryReactionTier tier,
    required TimedChoiceMode mode,
  });
  Future<MemoryReactionSession> saveMemoryReaction(
    MemoryReactionSession previous,
    String action, {
    required int activeMs,
  });
  Future<MemoryReactionSession> saveMemoryReactionTime(
    MemoryReactionSession previous,
    int activeMs,
  );
  Future<void> discardMemoryReaction(MemoryReactionSession session);
}

final class MemoryReactionConflict implements Exception {
  const MemoryReactionConflict();
}

typedef SwitchAction = ({String input, int activeMs});

final class MemoryReactionSession
    implements
        OrderedReferenceSession<MemoryReactionSession>,
        RoundCheckpoint<MemoryReactionRun> {
  MemoryReactionSession({
    required this.id,
    required this.seed,
    required this.tier,
    required this.mode,
    required Iterable<SwitchAction> actions,
    required this.activeMs,
    this.completedMs,
  }) : actions = List.unmodifiable(actions) {
    final completion = completedMs;
    if (!_id.hasMatch(id) ||
        seed < 1 ||
        seed > MemoryReactionDeck.maxSeed ||
        this.actions.length > maxActions ||
        activeMs < 0 ||
        activeMs > ActiveTrainingClock.maxMilliseconds ||
        (completion != null &&
            (completion < 0 || completion > 253402300799999)) ||
        replay().complete != (completion != null)) {
      throw const FormatException('Invalid Memory & Reaction checkpoint.');
    }
  }

  static const maxActions = 2048;
  static final _id = RegExp(r'^[0-9a-f]{32}$');
  static const _fields = {
    'game',
    'id',
    'seed',
    'tier',
    'mode',
    'actions',
    'revision',
    'generatorVersion',
    'scoreVersion',
    'activeMs',
    'completedMs',
  };

  factory MemoryReactionSession.decode(Map<String, dynamic> row) {
    final id = row['id'];
    final seed = row['seed'];
    final tier = MemoryReactionTier.values
        .where((tier) => tier.name == row['tier'])
        .firstOrNull;
    final mode = TimedChoiceMode.values
        .where((mode) => mode.name == row['mode'])
        .firstOrNull;
    final steps = row['actions'];
    final time = row['activeMs'];
    final completion = row['completedMs'];
    if (row.length != _fields.length ||
        !_fields.every(row.containsKey) ||
        row['game'] != MemoryReactionDeck.gameId ||
        row['generatorVersion'] != MemoryReactionDeck.generatorVersion ||
        row['scoreVersion'] != MemoryReactionRun.scoreVersion ||
        id is! String ||
        seed is! int ||
        tier == null ||
        mode == null ||
        steps is! List ||
        steps.length > maxActions ||
        row['revision'] is! int ||
        row['revision'] != steps.length ||
        time is! int ||
        (completion != null && completion is! int)) {
      throw const FormatException('Unsupported Memory & Reaction checkpoint.');
    }
    return MemoryReactionSession(
      id: id,
      seed: seed,
      tier: tier,
      mode: mode,
      actions: steps.map((value) {
        if (value is! List ||
            value.length != 2 ||
            value[0] is! String ||
            value[1] is! int) {
          throw const FormatException('Invalid Memory & Reaction action.');
        }
        return (input: value[0] as String, activeMs: value[1] as int);
      }),
      activeMs: time,
      completedMs: completion as int?,
    );
  }

  @override
  final String id;
  @override
  final int seed;
  final MemoryReactionTier tier;
  final TimedChoiceMode mode;
  final List<SwitchAction> actions;
  @override
  final int activeMs;
  @override
  final int? completedMs;
  @override
  int get tierIndex => tier.index;
  @override
  int get revision => actions.length;
  @override
  bool get canEdit => completedMs == null && revision < maxActions;

  @override
  MemoryReactionRun replay() {
    final run = MemoryReactionRun(
      MemoryReactionDeck(seed: seed, tier: tier),
      mode,
    );
    for (final step in actions) {
      if (step.activeMs > activeMs || !run.applyAt(step.input, step.activeMs)) {
        throw const FormatException(
          'Invalid Memory & Reaction action history.',
        );
      }
    }
    run.activeMs = activeMs;
    return run;
  }

  MemoryReactionSession advance(String requested, int at, int measuredMs) {
    final time = _checkedTime(measuredMs);
    final run = replay();
    final expired =
        run.timed && run.showing && time >= run.shownAt + run.problem.windowMs;
    final action = expired && run.canApply(requested)
        ? MemoryReactionRun.expireAction
        : requested;
    if (!canEdit || !run.applyAt(action, time)) {
      throw const MemoryReactionConflict();
    }
    return MemoryReactionSession(
      id: id,
      seed: seed,
      tier: tier,
      mode: mode,
      actions: [...actions, (input: action, activeMs: time)],
      activeMs: time,
      completedMs: run.complete ? at : null,
    );
  }

  MemoryReactionSession withActiveTime(int measuredMs) => MemoryReactionSession(
    id: id,
    seed: seed,
    tier: tier,
    mode: mode,
    actions: actions,
    activeMs: _checkedTime(measuredMs),
  );

  int _checkedTime(int measuredMs) {
    if (completedMs != null || measuredMs < activeMs) {
      throw const MemoryReactionConflict();
    }
    return measuredMs;
  }

  @override
  bool isPrefixOf(MemoryReactionSession other) =>
      id == other.id &&
      seed == other.seed &&
      tier == other.tier &&
      mode == other.mode &&
      revision <= other.revision &&
      actions.indexed.every((step) => step.$2 == other.actions[step.$1]);

  @override
  Map<String, Object?> toRow() => {
    'game': MemoryReactionDeck.gameId,
    'id': id,
    'seed': seed,
    'tier': tier.name,
    'mode': mode.name,
    'actions': actions.map((step) => [step.input, step.activeMs]).toList(),
    'revision': revision,
    'generatorVersion': MemoryReactionDeck.generatorVersion,
    'scoreVersion': MemoryReactionRun.scoreVersion,
    'activeMs': activeMs,
    'completedMs': completedMs,
  };
}
