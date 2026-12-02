import '../framework/active_training_clock.dart';
import '../framework/choice_run.dart';
import '../framework/reference_session.dart';
import 'target_counting_rules.dart';

abstract interface class TargetCountingStore {
  Future<TargetCountingSession?> activeTargetCounting();
  Future<TargetCountingSession?> latestTargetCounting();
  Future<TargetCountingSession> startTargetCounting({
    required int seed,
    required TargetCountingTier tier,
    required TargetCountingMode mode,
  });
  Future<TargetCountingSession> saveTargetCounting(
    TargetCountingSession previous,
    String action, {
    required int activeMs,
  });
  Future<TargetCountingSession> saveTargetCountingTime(
    TargetCountingSession previous,
    int activeMs,
  );
  Future<void> discardTargetCounting(TargetCountingSession session);
}

final class TargetCountingConflict implements Exception {
  const TargetCountingConflict();
}

typedef CountAction = ({String input, int activeMs});

final class TargetCountingSession
    implements
        OrderedReferenceSession<TargetCountingSession>,
        RoundCheckpoint<TargetCountingRun> {
  TargetCountingSession({
    required this.id,
    required this.seed,
    required this.tier,
    required this.mode,
    required Iterable<CountAction> actions,
    required this.activeMs,
    this.completedMs,
  }) : actions = List.unmodifiable(actions) {
    final completion = completedMs;
    if (!_id.hasMatch(id) ||
        seed < 1 ||
        seed > TargetCountingDeck.maxSeed ||
        this.actions.length > maxActions ||
        activeMs < 0 ||
        activeMs > ActiveTrainingClock.maxMilliseconds ||
        (completion != null &&
            (completion < 0 || completion > 253402300799999)) ||
        replay().complete != (completion != null)) {
      throw const FormatException('Invalid Target Counting checkpoint.');
    }
  }

  static const maxActions = 1024;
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

  factory TargetCountingSession.decode(Map<String, dynamic> row) {
    final id = row['id'];
    final seed = row['seed'];
    final tier = TargetCountingTier.values
        .where((tier) => tier.name == row['tier'])
        .firstOrNull;
    final mode = TargetCountingMode.values
        .where((mode) => mode.name == row['mode'])
        .firstOrNull;
    final steps = row['actions'];
    final time = row['activeMs'];
    final completion = row['completedMs'];
    if (row.length != _fields.length ||
        !_fields.every(row.containsKey) ||
        row['game'] != TargetCountingDeck.gameId ||
        row['generatorVersion'] != TargetCountingDeck.generatorVersion ||
        row['scoreVersion'] != TargetCountingRun.scoreVersion ||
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
      throw const FormatException('Unsupported Target Counting checkpoint.');
    }
    return TargetCountingSession(
      id: id,
      seed: seed,
      tier: tier,
      mode: mode,
      actions: steps.map((value) {
        if (value is! List ||
            value.length != 2 ||
            value[0] is! String ||
            value[1] is! int) {
          throw const FormatException('Invalid Target Counting action.');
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
  final TargetCountingTier tier;
  final TargetCountingMode mode;
  final List<CountAction> actions;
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
  TargetCountingRun replay() {
    final run = TargetCountingRun(
      TargetCountingDeck(seed: seed, tier: tier),
      mode,
    );
    for (final step in actions) {
      if (step.activeMs > activeMs || !run.applyAt(step.input, step.activeMs)) {
        throw const FormatException('Invalid Target Counting action history.');
      }
    }
    run.activeMs = activeMs;
    return run;
  }

  TargetCountingSession advance(String requested, int at, int measuredMs) {
    final time = _checkedTime(measuredMs);
    final run = replay();
    final action = requested;
    if (!canEdit || !run.applyAt(action, time)) {
      throw const TargetCountingConflict();
    }
    return TargetCountingSession(
      id: id,
      seed: seed,
      tier: tier,
      mode: mode,
      actions: [...actions, (input: action, activeMs: time)],
      activeMs: time,
      completedMs: run.complete ? at : null,
    );
  }

  TargetCountingSession withActiveTime(int measuredMs) => TargetCountingSession(
    id: id,
    seed: seed,
    tier: tier,
    mode: mode,
    actions: actions,
    activeMs: _checkedTime(measuredMs),
  );

  int _checkedTime(int measuredMs) {
    if (completedMs != null || measuredMs < activeMs) {
      throw const TargetCountingConflict();
    }
    return measuredMs;
  }

  @override
  bool isPrefixOf(TargetCountingSession other) =>
      id == other.id &&
      seed == other.seed &&
      tier == other.tier &&
      mode == other.mode &&
      revision <= other.revision &&
      actions.indexed.every((step) => step.$2 == other.actions[step.$1]);

  @override
  Map<String, Object?> toRow() => {
    'game': TargetCountingDeck.gameId,
    'id': id,
    'seed': seed,
    'tier': tier.name,
    'mode': mode.name,
    'actions': actions.map((step) => [step.input, step.activeMs]).toList(),
    'revision': revision,
    'generatorVersion': TargetCountingDeck.generatorVersion,
    'scoreVersion': TargetCountingRun.scoreVersion,
    'activeMs': activeMs,
    'completedMs': completedMs,
  };
}
