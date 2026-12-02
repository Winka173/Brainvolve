import '../framework/active_training_clock.dart';
import '../framework/choice_run.dart';
import '../framework/reference_session.dart';
import 'attention_switch_rules.dart';

abstract interface class AttentionSwitchStore {
  Future<AttentionSwitchSession?> activeAttentionSwitch();
  Future<AttentionSwitchSession?> latestAttentionSwitch();
  Future<AttentionSwitchSession> startAttentionSwitch({
    required int seed,
    required AttentionSwitchTier tier,
    required AttentionSwitchMode mode,
  });
  Future<AttentionSwitchSession> saveAttentionSwitch(
    AttentionSwitchSession previous,
    String action, {
    required int activeMs,
  });
  Future<AttentionSwitchSession> saveAttentionSwitchTime(
    AttentionSwitchSession previous,
    int activeMs,
  );
  Future<void> discardAttentionSwitch(AttentionSwitchSession session);
}

final class AttentionSwitchConflict implements Exception {
  const AttentionSwitchConflict();
}

typedef SwitchAction = ({String input, int activeMs});

final class AttentionSwitchSession
    implements
        OrderedReferenceSession<AttentionSwitchSession>,
        RoundCheckpoint<AttentionSwitchRun> {
  AttentionSwitchSession({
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
        seed > AttentionSwitchDeck.maxSeed ||
        this.actions.length > maxActions ||
        activeMs < 0 ||
        activeMs > ActiveTrainingClock.maxMilliseconds ||
        (completion != null &&
            (completion < 0 || completion > 253402300799999)) ||
        replay().complete != (completion != null)) {
      throw const FormatException('Invalid Attention Switch checkpoint.');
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

  factory AttentionSwitchSession.decode(Map<String, dynamic> row) {
    final id = row['id'];
    final seed = row['seed'];
    final tier = AttentionSwitchTier.values
        .where((tier) => tier.name == row['tier'])
        .firstOrNull;
    final mode = AttentionSwitchMode.values
        .where((mode) => mode.name == row['mode'])
        .firstOrNull;
    final steps = row['actions'];
    final time = row['activeMs'];
    final completion = row['completedMs'];
    if (row.length != _fields.length ||
        !_fields.every(row.containsKey) ||
        row['game'] != AttentionSwitchDeck.gameId ||
        row['generatorVersion'] != AttentionSwitchDeck.generatorVersion ||
        row['scoreVersion'] != AttentionSwitchRun.scoreVersion ||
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
      throw const FormatException('Unsupported Attention Switch checkpoint.');
    }
    return AttentionSwitchSession(
      id: id,
      seed: seed,
      tier: tier,
      mode: mode,
      actions: steps.map((value) {
        if (value is! List ||
            value.length != 2 ||
            value[0] is! String ||
            value[1] is! int) {
          throw const FormatException('Invalid Attention Switch action.');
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
  final AttentionSwitchTier tier;
  final AttentionSwitchMode mode;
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
  AttentionSwitchRun replay() {
    final run = AttentionSwitchRun(
      AttentionSwitchDeck(seed: seed, tier: tier),
      mode,
    );
    for (final step in actions) {
      if (step.activeMs > activeMs || !run.applyAt(step.input, step.activeMs)) {
        throw const FormatException('Invalid Attention Switch action history.');
      }
    }
    run.activeMs = activeMs;
    return run;
  }

  AttentionSwitchSession advance(String requested, int at, int measuredMs) {
    final time = _checkedTime(measuredMs);
    final run = replay();
    final expired =
        run.timed && run.showing && time >= run.shownAt + run.cue.responseMs;
    final action = expired && run.canApply(requested)
        ? AttentionSwitchRun.timeoutAction
        : requested;
    if (!canEdit || !run.applyAt(action, time)) {
      throw const AttentionSwitchConflict();
    }
    return AttentionSwitchSession(
      id: id,
      seed: seed,
      tier: tier,
      mode: mode,
      actions: [...actions, (input: action, activeMs: time)],
      activeMs: time,
      completedMs: run.complete ? at : null,
    );
  }

  AttentionSwitchSession withActiveTime(int measuredMs) =>
      AttentionSwitchSession(
        id: id,
        seed: seed,
        tier: tier,
        mode: mode,
        actions: actions,
        activeMs: _checkedTime(measuredMs),
      );

  int _checkedTime(int measuredMs) {
    if (completedMs != null || measuredMs < activeMs) {
      throw const AttentionSwitchConflict();
    }
    return measuredMs;
  }

  @override
  bool isPrefixOf(AttentionSwitchSession other) =>
      id == other.id &&
      seed == other.seed &&
      tier == other.tier &&
      mode == other.mode &&
      revision <= other.revision &&
      actions.indexed.every((step) => step.$2 == other.actions[step.$1]);

  @override
  Map<String, Object?> toRow() => {
    'game': AttentionSwitchDeck.gameId,
    'id': id,
    'seed': seed,
    'tier': tier.name,
    'mode': mode.name,
    'actions': actions.map((step) => [step.input, step.activeMs]).toList(),
    'revision': revision,
    'generatorVersion': AttentionSwitchDeck.generatorVersion,
    'scoreVersion': AttentionSwitchRun.scoreVersion,
    'activeMs': activeMs,
    'completedMs': completedMs,
  };
}
