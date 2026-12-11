import '../framework/active_training_clock.dart';
import '../framework/choice_run.dart';
import '../framework/reference_session.dart';
import 'split_attention_rules.dart';

abstract interface class SplitAttentionStore {
  Future<SplitAttentionSession?> activeSplitAttention();
  Future<SplitAttentionSession?> latestSplitAttention();
  Future<SplitAttentionSession> startSplitAttention({
    required int seed,
    required SplitAttentionTier tier,
    required TimedChoiceMode mode,
  });
  Future<SplitAttentionSession> saveSplitAttention(
    SplitAttentionSession previous,
    String action, {
    required int activeMs,
  });
  Future<SplitAttentionSession> saveSplitAttentionTime(
    SplitAttentionSession previous,
    int activeMs,
  );
  Future<void> discardSplitAttention(SplitAttentionSession session);
}

final class SplitAttentionConflict implements Exception {
  const SplitAttentionConflict();
}

typedef SwitchAction = ({String input, int activeMs});

final class SplitAttentionSession
    implements
        OrderedReferenceSession<SplitAttentionSession>,
        RoundCheckpoint<SplitAttentionRun> {
  SplitAttentionSession({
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
        seed > SplitAttentionDeck.maxSeed ||
        this.actions.length > maxActions ||
        activeMs < 0 ||
        activeMs > ActiveTrainingClock.maxMilliseconds ||
        (completion != null &&
            (completion < 0 || completion > 253402300799999)) ||
        replay().complete != (completion != null)) {
      throw const FormatException('Invalid Split Attention checkpoint.');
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

  factory SplitAttentionSession.decode(Map<String, dynamic> row) {
    final id = row['id'];
    final seed = row['seed'];
    final tier = SplitAttentionTier.values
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
        row['game'] != SplitAttentionDeck.gameId ||
        row['generatorVersion'] != SplitAttentionDeck.generatorVersion ||
        row['scoreVersion'] != SplitAttentionRun.scoreVersion ||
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
      throw const FormatException('Unsupported Split Attention checkpoint.');
    }
    return SplitAttentionSession(
      id: id,
      seed: seed,
      tier: tier,
      mode: mode,
      actions: steps.map((value) {
        if (value is! List ||
            value.length != 2 ||
            value[0] is! String ||
            value[1] is! int) {
          throw const FormatException('Invalid Split Attention action.');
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
  final SplitAttentionTier tier;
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
  SplitAttentionRun replay() {
    final run = SplitAttentionRun(
      SplitAttentionDeck(seed: seed, tier: tier),
      mode,
    );
    for (final step in actions) {
      if (step.activeMs > activeMs || !run.applyAt(step.input, step.activeMs)) {
        throw const FormatException('Invalid Split Attention action history.');
      }
    }
    run.activeMs = activeMs;
    return run;
  }

  SplitAttentionSession advance(String requested, int at, int measuredMs) {
    final time = _checkedTime(measuredMs);
    final run = replay();
    final expired =
        run.timed && run.showing && time >= run.shownAt + run.problem.windowMs;
    final action = expired && run.canApply(requested)
        ? SplitAttentionRun.expireAction
        : requested;
    if (!canEdit || !run.applyAt(action, time)) {
      throw const SplitAttentionConflict();
    }
    return SplitAttentionSession(
      id: id,
      seed: seed,
      tier: tier,
      mode: mode,
      actions: [...actions, (input: action, activeMs: time)],
      activeMs: time,
      completedMs: run.complete ? at : null,
    );
  }

  SplitAttentionSession withActiveTime(int measuredMs) => SplitAttentionSession(
    id: id,
    seed: seed,
    tier: tier,
    mode: mode,
    actions: actions,
    activeMs: _checkedTime(measuredMs),
  );

  int _checkedTime(int measuredMs) {
    if (completedMs != null || measuredMs < activeMs) {
      throw const SplitAttentionConflict();
    }
    return measuredMs;
  }

  @override
  bool isPrefixOf(SplitAttentionSession other) =>
      id == other.id &&
      seed == other.seed &&
      tier == other.tier &&
      mode == other.mode &&
      revision <= other.revision &&
      actions.indexed.every((step) => step.$2 == other.actions[step.$1]);

  @override
  Map<String, Object?> toRow() => {
    'game': SplitAttentionDeck.gameId,
    'id': id,
    'seed': seed,
    'tier': tier.name,
    'mode': mode.name,
    'actions': actions.map((step) => [step.input, step.activeMs]).toList(),
    'revision': revision,
    'generatorVersion': SplitAttentionDeck.generatorVersion,
    'scoreVersion': SplitAttentionRun.scoreVersion,
    'activeMs': activeMs,
    'completedMs': completedMs,
  };
}
