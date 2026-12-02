import '../framework/active_training_clock.dart';
import '../framework/choice_run.dart';
import '../framework/reference_session.dart';
import 'symbol_scanner_rules.dart';

abstract interface class SymbolScannerStore {
  Future<SymbolScannerSession?> activeSymbolScanner();
  Future<SymbolScannerSession?> latestSymbolScanner();
  Future<SymbolScannerSession> startSymbolScanner({
    required int seed,
    required SymbolScannerTier tier,
    required SymbolScannerMode mode,
  });
  Future<SymbolScannerSession> saveSymbolScanner(
    SymbolScannerSession previous,
    String action, {
    required int activeMs,
  });
  Future<SymbolScannerSession> saveSymbolScannerTime(
    SymbolScannerSession previous,
    int activeMs,
  );
  Future<void> discardSymbolScanner(SymbolScannerSession session);
}

final class SymbolScannerConflict implements Exception {
  const SymbolScannerConflict();
}

typedef ScanAction = ({String input, int activeMs});

final class SymbolScannerSession
    implements
        OrderedReferenceSession<SymbolScannerSession>,
        RoundCheckpoint<SymbolScannerRun> {
  SymbolScannerSession({
    required this.id,
    required this.seed,
    required this.tier,
    required this.mode,
    required Iterable<ScanAction> actions,
    required this.activeMs,
    this.completedMs,
  }) : actions = List.unmodifiable(actions) {
    final completion = completedMs;
    if (!_id.hasMatch(id) ||
        seed < 1 ||
        seed > SymbolScannerDeck.maxSeed ||
        this.actions.length > maxActions ||
        activeMs < 0 ||
        activeMs > ActiveTrainingClock.maxMilliseconds ||
        (completion != null &&
            (completion < 0 || completion > 253402300799999)) ||
        replay().complete != (completion != null)) {
      throw const FormatException('Invalid Symbol Scanner checkpoint.');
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

  factory SymbolScannerSession.decode(Map<String, dynamic> row) {
    final id = row['id'];
    final seed = row['seed'];
    final tier = SymbolScannerTier.values
        .where((tier) => tier.name == row['tier'])
        .firstOrNull;
    final mode = SymbolScannerMode.values
        .where((mode) => mode.name == row['mode'])
        .firstOrNull;
    final steps = row['actions'];
    final time = row['activeMs'];
    final completion = row['completedMs'];
    if (row.length != _fields.length ||
        !_fields.every(row.containsKey) ||
        row['game'] != SymbolScannerDeck.gameId ||
        row['generatorVersion'] != SymbolScannerDeck.generatorVersion ||
        row['scoreVersion'] != SymbolScannerRun.scoreVersion ||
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
      throw const FormatException('Unsupported Symbol Scanner checkpoint.');
    }
    return SymbolScannerSession(
      id: id,
      seed: seed,
      tier: tier,
      mode: mode,
      actions: steps.map((value) {
        if (value is! List ||
            value.length != 2 ||
            value[0] is! String ||
            value[1] is! int) {
          throw const FormatException('Invalid Symbol Scanner action.');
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
  final SymbolScannerTier tier;
  final SymbolScannerMode mode;
  final List<ScanAction> actions;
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
  SymbolScannerRun replay() {
    final run = SymbolScannerRun(
      SymbolScannerDeck(seed: seed, tier: tier),
      mode,
    );
    for (final step in actions) {
      if (step.activeMs > activeMs || !run.applyAt(step.input, step.activeMs)) {
        throw const FormatException('Invalid Symbol Scanner action history.');
      }
    }
    run.activeMs = activeMs;
    return run;
  }

  SymbolScannerSession advance(String requested, int at, int measuredMs) {
    final time = _checkedTime(measuredMs);
    final run = replay();
    var action = requested;
    final mark = int.tryParse(requested, radix: 36);
    if (run.timed &&
        run.started &&
        !run.reviewing &&
        mark != null &&
        mark >= 0 &&
        mark < run.line.glyphs.length &&
        SymbolScannerRun.mark(mark) == requested &&
        time >= run.rowOpenedMs + tier.rowMs) {
      action = SymbolScannerRun.nextLineAction;
    }
    if (!canEdit || !run.applyAt(action, time)) {
      throw const SymbolScannerConflict();
    }
    return SymbolScannerSession(
      id: id,
      seed: seed,
      tier: tier,
      mode: mode,
      actions: [...actions, (input: action, activeMs: time)],
      activeMs: time,
      completedMs: run.complete ? at : null,
    );
  }

  SymbolScannerSession withActiveTime(int measuredMs) => SymbolScannerSession(
    id: id,
    seed: seed,
    tier: tier,
    mode: mode,
    actions: actions,
    activeMs: _checkedTime(measuredMs),
  );

  int _checkedTime(int measuredMs) {
    if (completedMs != null || measuredMs < activeMs) {
      throw const SymbolScannerConflict();
    }
    return measuredMs;
  }

  @override
  bool isPrefixOf(SymbolScannerSession other) =>
      id == other.id &&
      seed == other.seed &&
      tier == other.tier &&
      mode == other.mode &&
      revision <= other.revision &&
      actions.indexed.every((step) => step.$2 == other.actions[step.$1]);

  @override
  Map<String, Object?> toRow() => {
    'game': SymbolScannerDeck.gameId,
    'id': id,
    'seed': seed,
    'tier': tier.name,
    'mode': mode.name,
    'actions': actions.map((step) => [step.input, step.activeMs]).toList(),
    'revision': revision,
    'generatorVersion': SymbolScannerDeck.generatorVersion,
    'scoreVersion': SymbolScannerRun.scoreVersion,
    'activeMs': activeMs,
    'completedMs': completedMs,
  };
}
