import '../framework/active_training_clock.dart';
import '../framework/choice_run.dart';
import '../framework/reference_session.dart';
import 'ignore_noise_rules.dart';

abstract interface class IgnoreNoiseStore {
  Future<IgnoreNoiseSession?> activeIgnoreNoise();
  Future<IgnoreNoiseSession?> latestIgnoreNoise();
  Future<IgnoreNoiseSession> startIgnoreNoise({
    required int seed,
    required IgnoreNoiseTier tier,
    required IgnoreNoiseMode mode,
  });
  Future<IgnoreNoiseSession> saveIgnoreNoise(
    IgnoreNoiseSession previous,
    String action, {
    required int activeMs,
  });
  Future<IgnoreNoiseSession> saveIgnoreNoiseTime(
    IgnoreNoiseSession previous,
    int activeMs,
  );
  Future<void> discardIgnoreNoise(IgnoreNoiseSession session);
}

final class IgnoreNoiseConflict implements Exception {
  const IgnoreNoiseConflict();
}

typedef NoiseAction = ({String input, int activeMs});

final class IgnoreNoiseSession
    implements
        OrderedReferenceSession<IgnoreNoiseSession>,
        RoundCheckpoint<IgnoreNoiseRun> {
  IgnoreNoiseSession({
    required this.id,
    required this.seed,
    required this.tier,
    required this.mode,
    required Iterable<NoiseAction> actions,
    required this.activeMs,
    this.completedMs,
  }) : actions = List.unmodifiable(actions) {
    final completion = completedMs;
    if (!_id.hasMatch(id) ||
        seed < 1 ||
        seed > IgnoreNoiseDeck.maxSeed ||
        this.actions.length > maxActions ||
        activeMs < 0 ||
        activeMs > ActiveTrainingClock.maxMilliseconds ||
        (completion != null &&
            (completion < 0 || completion > 253402300799999)) ||
        replay().complete != (completion != null)) {
      throw const FormatException('Invalid Ignore the Noise checkpoint.');
    }
  }

  static const maxActions = 48;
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

  factory IgnoreNoiseSession.decode(Map<String, dynamic> row) {
    final id = row['id'];
    final seed = row['seed'];
    final tier = IgnoreNoiseTier.values
        .where((tier) => tier.name == row['tier'])
        .firstOrNull;
    final mode = IgnoreNoiseMode.values
        .where((mode) => mode.name == row['mode'])
        .firstOrNull;
    final steps = row['actions'];
    final time = row['activeMs'];
    final completion = row['completedMs'];
    if (row.length != _fields.length ||
        !_fields.every(row.containsKey) ||
        row['game'] != IgnoreNoiseDeck.gameId ||
        row['generatorVersion'] != IgnoreNoiseDeck.generatorVersion ||
        row['scoreVersion'] != IgnoreNoiseRun.scoreVersion ||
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
      throw const FormatException('Unsupported Ignore the Noise checkpoint.');
    }
    return IgnoreNoiseSession(
      id: id,
      seed: seed,
      tier: tier,
      mode: mode,
      actions: steps.map((value) {
        if (value is! List ||
            value.length != 2 ||
            value[0] is! String ||
            value[1] is! int) {
          throw const FormatException('Invalid Ignore the Noise action.');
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
  final IgnoreNoiseTier tier;
  final IgnoreNoiseMode mode;
  final List<NoiseAction> actions;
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
  IgnoreNoiseRun replay() {
    final run = IgnoreNoiseRun(IgnoreNoiseDeck(seed: seed, tier: tier), mode);
    for (final step in actions) {
      if (step.activeMs > activeMs || !run.applyAt(step.input, step.activeMs)) {
        throw const FormatException('Invalid Ignore the Noise action history.');
      }
    }
    run.activeMs = activeMs;
    return run;
  }

  IgnoreNoiseSession advance(String requested, int at, int measuredMs) {
    final time = _checkedTime(measuredMs);
    final run = replay();
    final expired =
        run.timed && run.showing && time >= run.shownAt + run.cue.tier.windowMs;
    final action = expired && run.canApply(requested)
        ? IgnoreNoiseRun.timeoutAction
        : requested;
    if (!canEdit || !run.applyAt(action, time)) {
      throw const IgnoreNoiseConflict();
    }
    return IgnoreNoiseSession(
      id: id,
      seed: seed,
      tier: tier,
      mode: mode,
      actions: [...actions, (input: action, activeMs: time)],
      activeMs: time,
      completedMs: run.complete ? at : null,
    );
  }

  IgnoreNoiseSession withActiveTime(int measuredMs) => IgnoreNoiseSession(
    id: id,
    seed: seed,
    tier: tier,
    mode: mode,
    actions: actions,
    activeMs: _checkedTime(measuredMs),
  );

  int _checkedTime(int measuredMs) {
    if (completedMs != null || measuredMs < activeMs) {
      throw const IgnoreNoiseConflict();
    }
    return measuredMs;
  }

  @override
  bool isPrefixOf(IgnoreNoiseSession other) =>
      id == other.id &&
      seed == other.seed &&
      tier == other.tier &&
      mode == other.mode &&
      revision <= other.revision &&
      actions.indexed.every((step) => step.$2 == other.actions[step.$1]);

  @override
  Map<String, Object?> toRow() => {
    'game': IgnoreNoiseDeck.gameId,
    'id': id,
    'seed': seed,
    'tier': tier.name,
    'mode': mode.name,
    'actions': actions.map((step) => [step.input, step.activeMs]).toList(),
    'revision': revision,
    'generatorVersion': IgnoreNoiseDeck.generatorVersion,
    'scoreVersion': IgnoreNoiseRun.scoreVersion,
    'activeMs': activeMs,
    'completedMs': completedMs,
  };
}
