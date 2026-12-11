import '../framework/active_training_clock.dart';
import '../framework/choice_run.dart';
import '../framework/reference_session.dart';
import 'flash_compare_rules.dart';

abstract interface class FlashCompareStore {
  Future<FlashCompareSession?> activeFlashCompare();
  Future<FlashCompareSession?> latestFlashCompare();
  Future<FlashCompareSession> startFlashCompare({
    required int seed,
    required FlashCompareTier tier,
    required TimedChoiceMode mode,
  });
  Future<FlashCompareSession> saveFlashCompare(
    FlashCompareSession previous,
    String action, {
    required int activeMs,
  });
  Future<FlashCompareSession> saveFlashCompareTime(
    FlashCompareSession previous,
    int activeMs,
  );
  Future<void> discardFlashCompare(FlashCompareSession session);
}

final class FlashCompareConflict implements Exception {
  const FlashCompareConflict();
}

typedef FlashAction = ({String input, int activeMs});

final class FlashCompareSession
    implements
        OrderedReferenceSession<FlashCompareSession>,
        RoundCheckpoint<FlashCompareRun> {
  FlashCompareSession({
    required this.id,
    required this.seed,
    required this.tier,
    required this.mode,
    required Iterable<FlashAction> actions,
    required this.activeMs,
    this.completedMs,
  }) : actions = List.unmodifiable(actions) {
    final completion = completedMs;
    if (!_id.hasMatch(id) ||
        seed < 1 ||
        seed > FlashCompareDeck.maxSeed ||
        this.actions.length > maxActions ||
        activeMs < 0 ||
        activeMs > ActiveTrainingClock.maxMilliseconds ||
        (completion != null &&
            (completion < 0 || completion > 253402300799999)) ||
        replay().complete != (completion != null)) {
      throw const FormatException('Invalid Flash Compare checkpoint.');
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

  factory FlashCompareSession.decode(Map<String, dynamic> row) {
    final id = row['id'];
    final seed = row['seed'];
    final tier = FlashCompareTier.values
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
        row['game'] != FlashCompareDeck.gameId ||
        row['generatorVersion'] != FlashCompareDeck.generatorVersion ||
        row['scoreVersion'] != FlashCompareRun.scoreVersion ||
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
      throw const FormatException('Unsupported Flash Compare checkpoint.');
    }
    return FlashCompareSession(
      id: id,
      seed: seed,
      tier: tier,
      mode: mode,
      actions: steps.map((value) {
        if (value is! List ||
            value.length != 2 ||
            value[0] is! String ||
            value[1] is! int) {
          throw const FormatException('Invalid Flash Compare action.');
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
  final FlashCompareTier tier;
  final TimedChoiceMode mode;
  final List<FlashAction> actions;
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
  FlashCompareRun replay() {
    final run = FlashCompareRun(FlashCompareDeck(seed: seed, tier: tier), mode);
    for (final step in actions) {
      if (step.activeMs > activeMs || !run.applyAt(step.input, step.activeMs)) {
        throw const FormatException('Invalid Flash Compare action history.');
      }
    }
    run.activeMs = activeMs;
    return run;
  }

  FlashCompareSession advance(String requested, int at, int measuredMs) {
    final time = _checkedTime(measuredMs);
    final run = replay();
    final expired =
        run.timed && run.showing && time >= run.shownAt + run.problem.windowMs;
    final action = expired && run.canApply(requested)
        ? FlashCompareRun.expireAction
        : requested;
    if (!canEdit || !run.applyAt(action, time)) {
      throw const FlashCompareConflict();
    }
    return FlashCompareSession(
      id: id,
      seed: seed,
      tier: tier,
      mode: mode,
      actions: [...actions, (input: action, activeMs: time)],
      activeMs: time,
      completedMs: run.complete ? at : null,
    );
  }

  FlashCompareSession withActiveTime(int measuredMs) => FlashCompareSession(
    id: id,
    seed: seed,
    tier: tier,
    mode: mode,
    actions: actions,
    activeMs: _checkedTime(measuredMs),
  );

  int _checkedTime(int measuredMs) {
    if (completedMs != null || measuredMs < activeMs) {
      throw const FlashCompareConflict();
    }
    return measuredMs;
  }

  @override
  bool isPrefixOf(FlashCompareSession other) =>
      id == other.id &&
      seed == other.seed &&
      tier == other.tier &&
      mode == other.mode &&
      revision <= other.revision &&
      actions.indexed.every((step) => step.$2 == other.actions[step.$1]);

  @override
  Map<String, Object?> toRow() => {
    'game': FlashCompareDeck.gameId,
    'id': id,
    'seed': seed,
    'tier': tier.name,
    'mode': mode.name,
    'actions': actions.map((step) => [step.input, step.activeMs]).toList(),
    'revision': revision,
    'generatorVersion': FlashCompareDeck.generatorVersion,
    'scoreVersion': FlashCompareRun.scoreVersion,
    'activeMs': activeMs,
    'completedMs': completedMs,
  };
}
