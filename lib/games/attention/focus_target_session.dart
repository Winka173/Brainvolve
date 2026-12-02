import '../framework/active_training_clock.dart';
import '../framework/choice_run.dart';
import '../framework/reference_session.dart';
import 'focus_target_rules.dart';

abstract interface class FocusTargetStore {
  Future<FocusTargetSession?> activeFocusTarget();
  Future<FocusTargetSession?> latestFocusTarget();
  Future<FocusTargetSession> startFocusTarget({
    required int seed,
    required FocusTargetTier tier,
  });
  Future<FocusTargetSession> saveFocusTarget(
    FocusTargetSession previous,
    String action, {
    required int activeMs,
  });
  Future<FocusTargetSession> saveFocusTargetTime(
    FocusTargetSession previous,
    int activeMs,
  );
  Future<void> discardFocusTarget(FocusTargetSession session);
}

final class FocusTargetConflict implements Exception {
  const FocusTargetConflict();
}

final class FocusTargetSession
    implements
        OrderedReferenceSession<FocusTargetSession>,
        RoundCheckpoint<FocusTargetRun> {
  FocusTargetSession({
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
        seed > FocusTargetDeck.maxSeed ||
        actions.length > maxActions ||
        activeMs < 0 ||
        activeMs > ActiveTrainingClock.maxMilliseconds ||
        (completion != null &&
            (completion < 0 || completion > 253402300799999)) ||
        replay().complete != (completion != null)) {
      throw const FormatException('Invalid Focus Target checkpoint.');
    }
  }

  static final _id = RegExp(r'^[0-9a-f]{32}$');
  static const maxActions = 3600;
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

  factory FocusTargetSession.decode(Map<String, dynamic> row) {
    final id = row['id'];
    final seed = row['seed'];
    final tier = FocusTargetTier.values
        .where((tier) => tier.name == row['tier'])
        .firstOrNull;
    final actions = row['actions'];
    final time = row['activeMs'];
    final completion = row['completedMs'];
    if (row.length != _fields.length ||
        !_fields.every(row.containsKey) ||
        row['game'] != FocusTargetDeck.gameId ||
        row['generatorVersion'] != FocusTargetDeck.generatorVersion ||
        row['scoreVersion'] != FocusTargetRun.scoreVersion ||
        id is! String ||
        seed is! int ||
        tier == null ||
        actions is! String ||
        row['revision'] is! int ||
        row['revision'] != actions.length ||
        time is! int ||
        (completion != null && completion is! int)) {
      throw const FormatException('Unsupported Focus Target checkpoint.');
    }
    return FocusTargetSession(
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
  final FocusTargetTier tier;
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
  bool get canEdit => completedMs == null && revision < maxActions;

  @override
  FocusTargetRun replay() {
    final run = FocusTargetRun(FocusTargetDeck(seed: seed, tier: tier));
    for (var index = 0; index < actions.length; index++) {
      if (!run.apply(actions[index])) {
        throw const FormatException('Invalid Focus Target action history.');
      }
    }
    return run;
  }

  FocusTargetSession advance(String action, int at, int measuredMs) {
    final run = replay();
    if (!canEdit || !run.apply(action)) throw const FocusTargetConflict();
    return FocusTargetSession(
      id: id,
      seed: seed,
      tier: tier,
      actions: actions + action,
      activeMs: _checkedTime(measuredMs),
      completedMs: run.complete ? at : null,
    );
  }

  FocusTargetSession withActiveTime(int measuredMs) => FocusTargetSession(
    id: id,
    seed: seed,
    tier: tier,
    actions: actions,
    activeMs: _checkedTime(measuredMs),
  );

  int _checkedTime(int measuredMs) {
    if (completedMs != null || measuredMs < activeMs) {
      throw const FocusTargetConflict();
    }
    return measuredMs;
  }

  @override
  bool isPrefixOf(FocusTargetSession other) =>
      id == other.id &&
      seed == other.seed &&
      tier == other.tier &&
      other.actions.startsWith(actions);

  @override
  Map<String, Object?> toRow() => {
    'game': FocusTargetDeck.gameId,
    'id': id,
    'seed': seed,
    'tier': tier.name,
    'actions': actions,
    'revision': revision,
    'generatorVersion': FocusTargetDeck.generatorVersion,
    'scoreVersion': FocusTargetRun.scoreVersion,
    'completedMs': completedMs,
    'activeMs': activeMs,
  };
}
