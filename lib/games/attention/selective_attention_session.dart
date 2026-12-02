import '../framework/active_training_clock.dart';
import '../framework/choice_run.dart';
import '../framework/reference_session.dart';
import 'selective_attention_rules.dart';

abstract interface class SelectiveAttentionStore {
  Future<SelectiveAttentionSession?> activeSelectiveAttention();
  Future<SelectiveAttentionSession?> latestSelectiveAttention();
  Future<SelectiveAttentionSession> startSelectiveAttention({
    required int seed,
    required SelectiveAttentionTier tier,
    required SelectiveAttentionMode mode,
  });
  Future<SelectiveAttentionSession> saveSelectiveAttention(
    SelectiveAttentionSession previous,
    String action, {
    required int activeMs,
  });
  Future<SelectiveAttentionSession> saveSelectiveAttentionTime(
    SelectiveAttentionSession previous,
    int activeMs,
  );
  Future<void> discardSelectiveAttention(SelectiveAttentionSession session);
}

final class SelectiveAttentionConflict implements Exception {
  const SelectiveAttentionConflict();
}

typedef SelectiveAction = ({String input, int activeMs});

final class SelectiveAttentionSession
    implements
        OrderedReferenceSession<SelectiveAttentionSession>,
        RoundCheckpoint<SelectiveAttentionRun> {
  SelectiveAttentionSession({
    required this.id,
    required this.seed,
    required this.tier,
    required this.mode,
    required Iterable<SelectiveAction> actions,
    required this.activeMs,
    this.completedMs,
  }) : actions = List.unmodifiable(actions) {
    final completion = completedMs;
    if (!_id.hasMatch(id) ||
        seed < 1 ||
        seed > SelectiveAttentionDeck.maxSeed ||
        this.actions.length > maxActions ||
        activeMs < 0 ||
        activeMs > ActiveTrainingClock.maxMilliseconds ||
        (completion != null &&
            (completion < 0 || completion > 253402300799999)) ||
        replay().complete != (completion != null)) {
      throw const FormatException('Invalid Selective Attention checkpoint.');
    }
  }

  static const maxActions = 60;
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

  factory SelectiveAttentionSession.decode(Map<String, dynamic> row) {
    final id = row['id'];
    final seed = row['seed'];
    final tier = SelectiveAttentionTier.values
        .where((tier) => tier.name == row['tier'])
        .firstOrNull;
    final mode = SelectiveAttentionMode.values
        .where((mode) => mode.name == row['mode'])
        .firstOrNull;
    final steps = row['actions'];
    final time = row['activeMs'];
    final completion = row['completedMs'];
    if (row.length != _fields.length ||
        !_fields.every(row.containsKey) ||
        row['game'] != SelectiveAttentionDeck.gameId ||
        row['generatorVersion'] != SelectiveAttentionDeck.generatorVersion ||
        row['scoreVersion'] != SelectiveAttentionRun.scoreVersion ||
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
      throw const FormatException(
        'Unsupported Selective Attention checkpoint.',
      );
    }
    return SelectiveAttentionSession(
      id: id,
      seed: seed,
      tier: tier,
      mode: mode,
      actions: steps.map((value) {
        if (value is! List ||
            value.length != 2 ||
            value[0] is! String ||
            value[1] is! int) {
          throw const FormatException('Invalid Selective Attention action.');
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
  final SelectiveAttentionTier tier;
  final SelectiveAttentionMode mode;
  final List<SelectiveAction> actions;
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
  SelectiveAttentionRun replay() {
    final run = SelectiveAttentionRun(
      SelectiveAttentionDeck(seed: seed, tier: tier),
      mode,
    );
    for (final step in actions) {
      if (step.activeMs > activeMs || !run.applyAt(step.input, step.activeMs)) {
        throw const FormatException(
          'Invalid Selective Attention action history.',
        );
      }
    }
    run.activeMs = activeMs;
    return run;
  }

  SelectiveAttentionSession advance(String requested, int at, int measuredMs) {
    final time = _checkedTime(measuredMs);
    final run = replay();
    final expired =
        run.timed &&
        run.showing &&
        time >= run.shownAt + run.stimulus.durationMs;
    final action = expired && run.canApply(requested)
        ? SelectiveAttentionRun.passAction
        : requested;
    if (!canEdit || !run.applyAt(action, time)) {
      throw const SelectiveAttentionConflict();
    }
    return SelectiveAttentionSession(
      id: id,
      seed: seed,
      tier: tier,
      mode: mode,
      actions: [...actions, (input: action, activeMs: time)],
      activeMs: time,
      completedMs: run.complete ? at : null,
    );
  }

  SelectiveAttentionSession withActiveTime(int measuredMs) =>
      SelectiveAttentionSession(
        id: id,
        seed: seed,
        tier: tier,
        mode: mode,
        actions: actions,
        activeMs: _checkedTime(measuredMs),
      );

  int _checkedTime(int measuredMs) {
    if (completedMs != null || measuredMs < activeMs) {
      throw const SelectiveAttentionConflict();
    }
    return measuredMs;
  }

  @override
  bool isPrefixOf(SelectiveAttentionSession other) =>
      id == other.id &&
      seed == other.seed &&
      tier == other.tier &&
      mode == other.mode &&
      revision <= other.revision &&
      actions.indexed.every((step) => step.$2 == other.actions[step.$1]);

  @override
  Map<String, Object?> toRow() => {
    'game': SelectiveAttentionDeck.gameId,
    'id': id,
    'seed': seed,
    'tier': tier.name,
    'mode': mode.name,
    'actions': actions.map((step) => [step.input, step.activeMs]).toList(),
    'revision': revision,
    'generatorVersion': SelectiveAttentionDeck.generatorVersion,
    'scoreVersion': SelectiveAttentionRun.scoreVersion,
    'activeMs': activeMs,
    'completedMs': completedMs,
  };
}
