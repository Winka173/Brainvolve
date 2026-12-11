import '../framework/active_training_clock.dart';
import '../framework/choice_run.dart';
import '../framework/reference_session.dart';
import 'symbol_sprint_rules.dart';

abstract interface class SymbolSprintStore {
  Future<SymbolSprintSession?> activeSymbolSprint();
  Future<SymbolSprintSession?> latestSymbolSprint();
  Future<SymbolSprintSession> startSymbolSprint({
    required int seed,
    required SymbolSprintTier tier,
    required TimedChoiceMode mode,
  });
  Future<SymbolSprintSession> saveSymbolSprint(
    SymbolSprintSession previous,
    String action, {
    required int activeMs,
  });
  Future<SymbolSprintSession> saveSymbolSprintTime(
    SymbolSprintSession previous,
    int activeMs,
  );
  Future<void> discardSymbolSprint(SymbolSprintSession session);
}

final class SymbolSprintConflict implements Exception {
  const SymbolSprintConflict();
}

typedef SymbolAction = ({String input, int activeMs});

final class SymbolSprintSession
    implements
        OrderedReferenceSession<SymbolSprintSession>,
        RoundCheckpoint<SymbolSprintRun> {
  SymbolSprintSession({
    required this.id,
    required this.seed,
    required this.tier,
    required this.mode,
    required Iterable<SymbolAction> actions,
    required this.activeMs,
    this.completedMs,
  }) : actions = List.unmodifiable(actions) {
    final completion = completedMs;
    if (!_id.hasMatch(id) ||
        seed < 1 ||
        seed > SymbolSprintDeck.maxSeed ||
        this.actions.length > maxActions ||
        activeMs < 0 ||
        activeMs > ActiveTrainingClock.maxMilliseconds ||
        (completion != null &&
            (completion < 0 || completion > 253402300799999)) ||
        replay().complete != (completion != null)) {
      throw const FormatException('Invalid Symbol Sprint checkpoint.');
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

  factory SymbolSprintSession.decode(Map<String, dynamic> row) {
    final id = row['id'];
    final seed = row['seed'];
    final tier = SymbolSprintTier.values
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
        row['game'] != SymbolSprintDeck.gameId ||
        row['generatorVersion'] != SymbolSprintDeck.generatorVersion ||
        row['scoreVersion'] != SymbolSprintRun.scoreVersion ||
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
      throw const FormatException('Unsupported Symbol Sprint checkpoint.');
    }
    return SymbolSprintSession(
      id: id,
      seed: seed,
      tier: tier,
      mode: mode,
      actions: steps.map((value) {
        if (value is! List ||
            value.length != 2 ||
            value[0] is! String ||
            value[1] is! int) {
          throw const FormatException('Invalid Symbol Sprint action.');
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
  final SymbolSprintTier tier;
  final TimedChoiceMode mode;
  final List<SymbolAction> actions;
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
  SymbolSprintRun replay() {
    final run = SymbolSprintRun(SymbolSprintDeck(seed: seed, tier: tier), mode);
    for (final step in actions) {
      if (step.activeMs > activeMs || !run.applyAt(step.input, step.activeMs)) {
        throw const FormatException('Invalid Symbol Sprint action history.');
      }
    }
    run.activeMs = activeMs;
    return run;
  }

  SymbolSprintSession advance(String requested, int at, int measuredMs) {
    final time = _checkedTime(measuredMs);
    final run = replay();
    final expired =
        run.timed && run.showing && time >= run.shownAt + run.problem.windowMs;
    final action = expired && run.canApply(requested)
        ? SymbolSprintRun.expireAction
        : requested;
    if (!canEdit || !run.applyAt(action, time)) {
      throw const SymbolSprintConflict();
    }
    return SymbolSprintSession(
      id: id,
      seed: seed,
      tier: tier,
      mode: mode,
      actions: [...actions, (input: action, activeMs: time)],
      activeMs: time,
      completedMs: run.complete ? at : null,
    );
  }

  SymbolSprintSession withActiveTime(int measuredMs) => SymbolSprintSession(
    id: id,
    seed: seed,
    tier: tier,
    mode: mode,
    actions: actions,
    activeMs: _checkedTime(measuredMs),
  );

  int _checkedTime(int measuredMs) {
    if (completedMs != null || measuredMs < activeMs) {
      throw const SymbolSprintConflict();
    }
    return measuredMs;
  }

  @override
  bool isPrefixOf(SymbolSprintSession other) =>
      id == other.id &&
      seed == other.seed &&
      tier == other.tier &&
      mode == other.mode &&
      revision <= other.revision &&
      actions.indexed.every((step) => step.$2 == other.actions[step.$1]);

  @override
  Map<String, Object?> toRow() => {
    'game': SymbolSprintDeck.gameId,
    'id': id,
    'seed': seed,
    'tier': tier.name,
    'mode': mode.name,
    'actions': actions.map((step) => [step.input, step.activeMs]).toList(),
    'revision': revision,
    'generatorVersion': SymbolSprintDeck.generatorVersion,
    'scoreVersion': SymbolSprintRun.scoreVersion,
    'activeMs': activeMs,
    'completedMs': completedMs,
  };
}
