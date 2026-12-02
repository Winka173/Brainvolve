import '../framework/active_training_clock.dart';
import '../framework/choice_run.dart';
import '../framework/reference_session.dart';
import 'signal_watch_rules.dart';

abstract interface class SignalWatchStore {
  Future<SignalWatchSession?> activeSignalWatch();
  Future<SignalWatchSession?> latestSignalWatch();
  Future<SignalWatchSession> startSignalWatch({
    required int seed,
    required SignalWatchTier tier,
    required SignalWatchMode mode,
  });
  Future<SignalWatchSession> saveSignalWatch(
    SignalWatchSession previous,
    String action, {
    required int activeMs,
  });
  Future<SignalWatchSession> saveSignalWatchTime(
    SignalWatchSession previous,
    int activeMs,
  );
  Future<void> discardSignalWatch(SignalWatchSession session);
}

final class SignalWatchConflict implements Exception {
  const SignalWatchConflict();
}

typedef SignalAction = ({String input, int activeMs});

final class SignalWatchSession
    implements
        OrderedReferenceSession<SignalWatchSession>,
        RoundCheckpoint<SignalWatchRun> {
  SignalWatchSession({
    required this.id,
    required this.seed,
    required this.tier,
    required this.mode,
    required Iterable<SignalAction> actions,
    required this.activeMs,
    this.completedMs,
  }) : actions = List.unmodifiable(actions) {
    final completion = completedMs;
    if (!_id.hasMatch(id) ||
        seed < 1 ||
        seed > SignalWatchDeck.maxSeed ||
        this.actions.length > maxActions ||
        activeMs < 0 ||
        activeMs > ActiveTrainingClock.maxMilliseconds ||
        (completion != null &&
            (completion < 0 || completion > 253402300799999)) ||
        replay().complete != (completion != null)) {
      throw const FormatException('Invalid Signal Watch checkpoint.');
    }
  }

  static const maxActions = 149;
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

  factory SignalWatchSession.decode(Map<String, dynamic> row) {
    final id = row['id'];
    final seed = row['seed'];
    final tier = SignalWatchTier.values
        .where((tier) => tier.name == row['tier'])
        .firstOrNull;
    final mode = SignalWatchMode.values
        .where((mode) => mode.name == row['mode'])
        .firstOrNull;
    final steps = row['actions'];
    final time = row['activeMs'];
    final completion = row['completedMs'];
    if (row.length != _fields.length ||
        !_fields.every(row.containsKey) ||
        row['game'] != SignalWatchDeck.gameId ||
        row['generatorVersion'] != SignalWatchDeck.generatorVersion ||
        row['scoreVersion'] != SignalWatchRun.scoreVersion ||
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
      throw const FormatException('Unsupported Signal Watch checkpoint.');
    }
    return SignalWatchSession(
      id: id,
      seed: seed,
      tier: tier,
      mode: mode,
      actions: steps.map((value) {
        if (value is! List ||
            value.length != 2 ||
            value[0] is! String ||
            value[1] is! int) {
          throw const FormatException('Invalid Signal Watch action.');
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
  final SignalWatchTier tier;
  final SignalWatchMode mode;
  final List<SignalAction> actions;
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
  SignalWatchRun replay() {
    final run = SignalWatchRun(SignalWatchDeck(seed: seed, tier: tier), mode);
    for (final step in actions) {
      if (step.activeMs > activeMs || !run.applyAt(step.input, step.activeMs)) {
        throw const FormatException('Invalid Signal Watch action history.');
      }
    }
    run.activeMs = activeMs;
    return run;
  }

  SignalWatchSession advance(String requested, int at, int measuredMs) {
    final time = _checkedTime(measuredMs);
    final run = replay();
    final expired =
        run.timed && run.showing && time >= run.openedAt + run.cue.durationMs;
    final action = expired && run.canApply(requested)
        ? SignalWatchRun.endCueAction
        : requested;
    if (!canEdit || !run.applyAt(action, time)) {
      throw const SignalWatchConflict();
    }
    return SignalWatchSession(
      id: id,
      seed: seed,
      tier: tier,
      mode: mode,
      actions: [...actions, (input: action, activeMs: time)],
      activeMs: time,
      completedMs: run.complete ? at : null,
    );
  }

  SignalWatchSession withActiveTime(int measuredMs) => SignalWatchSession(
    id: id,
    seed: seed,
    tier: tier,
    mode: mode,
    actions: actions,
    activeMs: _checkedTime(measuredMs),
  );

  int _checkedTime(int measuredMs) {
    if (completedMs != null || measuredMs < activeMs) {
      throw const SignalWatchConflict();
    }
    return measuredMs;
  }

  @override
  bool isPrefixOf(SignalWatchSession other) =>
      id == other.id &&
      seed == other.seed &&
      tier == other.tier &&
      mode == other.mode &&
      revision <= other.revision &&
      actions.indexed.every((step) => step.$2 == other.actions[step.$1]);

  @override
  Map<String, Object?> toRow() => {
    'game': SignalWatchDeck.gameId,
    'id': id,
    'seed': seed,
    'tier': tier.name,
    'mode': mode.name,
    'actions': actions.map((step) => [step.input, step.activeMs]).toList(),
    'revision': revision,
    'generatorVersion': SignalWatchDeck.generatorVersion,
    'scoreVersion': SignalWatchRun.scoreVersion,
    'activeMs': activeMs,
    'completedMs': completedMs,
  };
}
