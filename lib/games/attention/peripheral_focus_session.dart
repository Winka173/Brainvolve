import '../framework/active_training_clock.dart';
import '../framework/choice_run.dart';
import '../framework/reference_session.dart';
import 'peripheral_focus_rules.dart';

abstract interface class PeripheralFocusStore {
  Future<PeripheralFocusSession?> activePeripheralFocus();
  Future<PeripheralFocusSession?> latestPeripheralFocus();
  Future<PeripheralFocusSession> startPeripheralFocus({
    required int seed,
    required PeripheralFocusTier tier,
    required PeripheralFocusMode mode,
  });
  Future<PeripheralFocusSession> savePeripheralFocus(
    PeripheralFocusSession previous,
    String action, {
    required int activeMs,
  });
  Future<PeripheralFocusSession> savePeripheralFocusTime(
    PeripheralFocusSession previous,
    int activeMs,
  );
  Future<void> discardPeripheralFocus(PeripheralFocusSession session);
}

final class PeripheralFocusConflict implements Exception {
  const PeripheralFocusConflict();
}

typedef PeripheralAction = ({String input, int activeMs});

final class PeripheralFocusSession
    implements
        OrderedReferenceSession<PeripheralFocusSession>,
        RoundCheckpoint<PeripheralFocusRun> {
  PeripheralFocusSession({
    required this.id,
    required this.seed,
    required this.tier,
    required this.mode,
    required Iterable<PeripheralAction> actions,
    required this.activeMs,
    this.completedMs,
  }) : actions = List.unmodifiable(actions) {
    final completion = completedMs;
    if (!_id.hasMatch(id) ||
        seed < 1 ||
        seed > PeripheralFocusDeck.maxSeed ||
        this.actions.length > maxActions ||
        activeMs < 0 ||
        activeMs > ActiveTrainingClock.maxMilliseconds ||
        (completion != null &&
            (completion < 0 || completion > 253402300799999)) ||
        replay().complete != (completion != null)) {
      throw const FormatException('Invalid Peripheral Focus checkpoint.');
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

  factory PeripheralFocusSession.decode(Map<String, dynamic> row) {
    final id = row['id'];
    final seed = row['seed'];
    final tier = PeripheralFocusTier.values
        .where((tier) => tier.name == row['tier'])
        .firstOrNull;
    final mode = PeripheralFocusMode.values
        .where((mode) => mode.name == row['mode'])
        .firstOrNull;
    final steps = row['actions'];
    final time = row['activeMs'];
    final completion = row['completedMs'];
    if (row.length != _fields.length ||
        !_fields.every(row.containsKey) ||
        row['game'] != PeripheralFocusDeck.gameId ||
        row['generatorVersion'] != PeripheralFocusDeck.generatorVersion ||
        row['scoreVersion'] != PeripheralFocusRun.scoreVersion ||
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
      throw const FormatException('Unsupported Peripheral Focus checkpoint.');
    }
    return PeripheralFocusSession(
      id: id,
      seed: seed,
      tier: tier,
      mode: mode,
      actions: steps.map((value) {
        if (value is! List ||
            value.length != 2 ||
            value[0] is! String ||
            value[1] is! int) {
          throw const FormatException('Invalid Peripheral Focus action.');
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
  final PeripheralFocusTier tier;
  final PeripheralFocusMode mode;
  final List<PeripheralAction> actions;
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
  PeripheralFocusRun replay() {
    final run = PeripheralFocusRun(
      PeripheralFocusDeck(seed: seed, tier: tier),
      mode,
    );
    for (final step in actions) {
      if (step.activeMs > activeMs || !run.applyAt(step.input, step.activeMs)) {
        throw const FormatException('Invalid Peripheral Focus action history.');
      }
    }
    run.activeMs = activeMs;
    return run;
  }

  PeripheralFocusSession advance(String requested, int at, int measuredMs) {
    final time = _checkedTime(measuredMs);
    final run = replay();
    if (!canEdit || !run.applyAt(requested, time)) {
      throw const PeripheralFocusConflict();
    }
    return PeripheralFocusSession(
      id: id,
      seed: seed,
      tier: tier,
      mode: mode,
      actions: [...actions, (input: requested, activeMs: time)],
      activeMs: time,
      completedMs: run.complete ? at : null,
    );
  }

  PeripheralFocusSession withActiveTime(int measuredMs) =>
      PeripheralFocusSession(
        id: id,
        seed: seed,
        tier: tier,
        mode: mode,
        actions: actions,
        activeMs: _checkedTime(measuredMs),
      );

  int _checkedTime(int measuredMs) {
    if (completedMs != null || measuredMs < activeMs) {
      throw const PeripheralFocusConflict();
    }
    return measuredMs;
  }

  @override
  bool isPrefixOf(PeripheralFocusSession other) =>
      id == other.id &&
      seed == other.seed &&
      tier == other.tier &&
      mode == other.mode &&
      revision <= other.revision &&
      actions.indexed.every((step) => step.$2 == other.actions[step.$1]);

  @override
  Map<String, Object?> toRow() => {
    'game': PeripheralFocusDeck.gameId,
    'id': id,
    'seed': seed,
    'tier': tier.name,
    'mode': mode.name,
    'actions': actions.map((step) => [step.input, step.activeMs]).toList(),
    'revision': revision,
    'generatorVersion': PeripheralFocusDeck.generatorVersion,
    'scoreVersion': PeripheralFocusRun.scoreVersion,
    'activeMs': activeMs,
    'completedMs': completedMs,
  };
}
