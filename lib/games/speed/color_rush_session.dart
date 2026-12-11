import '../framework/active_training_clock.dart';
import '../framework/choice_run.dart';
import '../framework/reference_session.dart';
import 'color_rush_rules.dart';

abstract interface class ColorRushStore {
  Future<ColorRushSession?> activeColorRush();
  Future<ColorRushSession?> latestColorRush();
  Future<ColorRushSession> startColorRush({
    required int seed,
    required ColorRushTier tier,
    required TimedChoiceMode mode,
  });
  Future<ColorRushSession> saveColorRush(
    ColorRushSession previous,
    String action, {
    required int activeMs,
  });
  Future<ColorRushSession> saveColorRushTime(
    ColorRushSession previous,
    int activeMs,
  );
  Future<void> discardColorRush(ColorRushSession session);
}

final class ColorRushConflict implements Exception {
  const ColorRushConflict();
}

typedef RushAction = ({String input, int activeMs});

final class ColorRushSession
    implements
        OrderedReferenceSession<ColorRushSession>,
        RoundCheckpoint<ColorRushRun> {
  ColorRushSession({
    required this.id,
    required this.seed,
    required this.tier,
    required this.mode,
    required Iterable<RushAction> actions,
    required this.activeMs,
    this.completedMs,
  }) : actions = List.unmodifiable(actions) {
    final completion = completedMs;
    if (!_id.hasMatch(id) ||
        seed < 1 ||
        seed > ColorRushDeck.maxSeed ||
        this.actions.length > maxActions ||
        activeMs < 0 ||
        activeMs > ActiveTrainingClock.maxMilliseconds ||
        (completion != null &&
            (completion < 0 || completion > 253402300799999)) ||
        replay().complete != (completion != null)) {
      throw const FormatException('Invalid Color Rush checkpoint.');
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

  factory ColorRushSession.decode(Map<String, dynamic> row) {
    final id = row['id'];
    final seed = row['seed'];
    final tier = ColorRushTier.values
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
        row['game'] != ColorRushDeck.gameId ||
        row['generatorVersion'] != ColorRushDeck.generatorVersion ||
        row['scoreVersion'] != ColorRushRun.scoreVersion ||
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
      throw const FormatException('Unsupported Color Rush checkpoint.');
    }
    return ColorRushSession(
      id: id,
      seed: seed,
      tier: tier,
      mode: mode,
      actions: steps.map((value) {
        if (value is! List ||
            value.length != 2 ||
            value[0] is! String ||
            value[1] is! int) {
          throw const FormatException('Invalid Color Rush action.');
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
  final ColorRushTier tier;
  final TimedChoiceMode mode;
  final List<RushAction> actions;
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
  ColorRushRun replay() {
    final run = ColorRushRun(ColorRushDeck(seed: seed, tier: tier), mode);
    for (final step in actions) {
      if (step.activeMs > activeMs || !run.applyAt(step.input, step.activeMs)) {
        throw const FormatException('Invalid Color Rush action history.');
      }
    }
    run.activeMs = activeMs;
    return run;
  }

  ColorRushSession advance(String requested, int at, int measuredMs) {
    final time = _checkedTime(measuredMs);
    final run = replay();
    final expired =
        run.timed && run.showing && time >= run.shownAt + run.problem.windowMs;
    final action = expired && run.canApply(requested)
        ? ColorRushRun.expireAction
        : requested;
    if (!canEdit || !run.applyAt(action, time)) {
      throw const ColorRushConflict();
    }
    return ColorRushSession(
      id: id,
      seed: seed,
      tier: tier,
      mode: mode,
      actions: [...actions, (input: action, activeMs: time)],
      activeMs: time,
      completedMs: run.complete ? at : null,
    );
  }

  ColorRushSession withActiveTime(int measuredMs) => ColorRushSession(
    id: id,
    seed: seed,
    tier: tier,
    mode: mode,
    actions: actions,
    activeMs: _checkedTime(measuredMs),
  );

  int _checkedTime(int measuredMs) {
    if (completedMs != null || measuredMs < activeMs) {
      throw const ColorRushConflict();
    }
    return measuredMs;
  }

  @override
  bool isPrefixOf(ColorRushSession other) =>
      id == other.id &&
      seed == other.seed &&
      tier == other.tier &&
      mode == other.mode &&
      revision <= other.revision &&
      actions.indexed.every((step) => step.$2 == other.actions[step.$1]);

  @override
  Map<String, Object?> toRow() => {
    'game': ColorRushDeck.gameId,
    'id': id,
    'seed': seed,
    'tier': tier.name,
    'mode': mode.name,
    'actions': actions.map((step) => [step.input, step.activeMs]).toList(),
    'revision': revision,
    'generatorVersion': ColorRushDeck.generatorVersion,
    'scoreVersion': ColorRushRun.scoreVersion,
    'activeMs': activeMs,
    'completedMs': completedMs,
  };
}
