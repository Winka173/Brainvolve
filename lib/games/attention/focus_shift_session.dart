import '../framework/active_training_clock.dart';
import '../framework/choice_run.dart';
import '../framework/reference_session.dart';
import 'focus_shift_rules.dart';

abstract interface class FocusShiftStore {
  Future<FocusShiftSession?> activeFocusShift();
  Future<FocusShiftSession?> latestFocusShift();
  Future<FocusShiftSession> startFocusShift({
    required int seed,
    required FocusShiftTier tier,
  });
  Future<FocusShiftSession> saveFocusShift(
    FocusShiftSession previous,
    String action, {
    required int activeMs,
  });
  Future<FocusShiftSession> saveFocusShiftTime(
    FocusShiftSession previous,
    int activeMs,
  );
  Future<void> discardFocusShift(FocusShiftSession session);
}

final class FocusShiftConflict implements Exception {
  const FocusShiftConflict();
}

final class FocusShiftSession
    implements
        OrderedReferenceSession<FocusShiftSession>,
        RoundCheckpoint<FocusShiftRun> {
  FocusShiftSession({
    required this.id,
    required this.seed,
    required this.tier,
    required this.actions,
    required this.activeMs,
    this.completedMs,
  }) {
    final completion = completedMs;
    if (!_id.hasMatch(id) ||
        seed < 1 ||
        seed > FocusShiftDeck.maxSeed ||
        actions.length > 2 * tier.rounds - 1 ||
        activeMs < 0 ||
        activeMs > ActiveTrainingClock.maxMilliseconds ||
        (completion != null &&
            (completion < 0 || completion > 253402300799999)) ||
        replay().complete != (completion != null)) {
      throw const FormatException('Invalid Focus Shift checkpoint.');
    }
  }

  static final _id = RegExp(r'^[0-9a-f]{32}$');
  static const _fields = {
    'game',
    'id',
    'seed',
    'tier',
    'actions',
    'revision',
    'generatorVersion',
    'scoreVersion',
    'activeMs',
    'completedMs',
  };

  factory FocusShiftSession.decode(Map<String, dynamic> row) {
    final id = row['id'];
    final seed = row['seed'];
    final tier = FocusShiftTier.values
        .where((tier) => tier.name == row['tier'])
        .firstOrNull;
    final actions = row['actions'];
    final time = row['activeMs'];
    final completion = row['completedMs'];
    if (row.length != _fields.length ||
        !_fields.every(row.containsKey) ||
        row['game'] != FocusShiftDeck.gameId ||
        row['generatorVersion'] != FocusShiftDeck.generatorVersion ||
        row['scoreVersion'] != FocusShiftRun.scoreVersion ||
        id is! String ||
        seed is! int ||
        tier == null ||
        actions is! String ||
        row['revision'] is! int ||
        row['revision'] != actions.length ||
        time is! int ||
        (completion != null && completion is! int)) {
      throw const FormatException('Unsupported Focus Shift checkpoint.');
    }
    return FocusShiftSession(
      id: id,
      seed: seed,
      tier: tier,
      actions: actions,
      activeMs: time,
      completedMs: completion as int?,
    );
  }

  @override
  final String id;
  @override
  final int seed;
  final FocusShiftTier tier;
  @override
  int get tierIndex => tier.index;
  final String actions;
  @override
  final int activeMs;
  @override
  final int? completedMs;
  @override
  int get revision => actions.length;
  @override
  bool get canEdit => completedMs == null;

  @override
  FocusShiftRun replay() {
    final run = FocusShiftRun(FocusShiftDeck(seed: seed, tier: tier));
    for (var index = 0; index < actions.length; index++) {
      if (!run.apply(actions[index])) {
        throw const FormatException('Invalid Focus Shift action history.');
      }
    }
    return run;
  }

  FocusShiftSession advance(String action, int at, int measuredMs) {
    final run = replay();
    if (!run.apply(action)) throw const FocusShiftConflict();
    return FocusShiftSession(
      id: id,
      seed: seed,
      tier: tier,
      actions: actions + action,
      activeMs: _checkedTime(measuredMs),
      completedMs: run.complete ? at : null,
    );
  }

  FocusShiftSession withActiveTime(int measuredMs) => FocusShiftSession(
    id: id,
    seed: seed,
    tier: tier,
    actions: actions,
    activeMs: _checkedTime(measuredMs),
  );

  int _checkedTime(int measuredMs) {
    if (completedMs != null || measuredMs < activeMs) {
      throw const FocusShiftConflict();
    }
    return measuredMs;
  }

  @override
  bool isPrefixOf(FocusShiftSession other) =>
      id == other.id &&
      seed == other.seed &&
      tier == other.tier &&
      other.actions.startsWith(actions);

  @override
  Map<String, Object?> toRow() => {
    'game': FocusShiftDeck.gameId,
    'id': id,
    'seed': seed,
    'tier': tier.name,
    'actions': actions,
    'revision': revision,
    'generatorVersion': FocusShiftDeck.generatorVersion,
    'scoreVersion': FocusShiftRun.scoreVersion,
    'completedMs': completedMs,
    'activeMs': activeMs,
  };
}
