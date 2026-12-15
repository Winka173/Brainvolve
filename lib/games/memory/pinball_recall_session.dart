import '../framework/active_training_clock.dart';
import '../framework/choice_run.dart';
import '../framework/reference_session.dart';
import 'pinball_recall_rules.dart';
import '../math/quick_choice.dart';

abstract interface class PinballRecallStore {
  Future<PinballRecallSession?> activePinballRecall();
  Future<PinballRecallSession?> latestPinballRecall();
  Future<PinballRecallSession> startPinballRecall({
    required int seed,
    required PinballRecallTier tier,
  });
  Future<PinballRecallSession> savePinballRecall(
    PinballRecallSession previous,
    String action, {
    required int activeMs,
  });
  Future<PinballRecallSession> savePinballRecallTime(
    PinballRecallSession previous,
    int activeMs,
  );
  Future<void> discardPinballRecall(PinballRecallSession session);
}

final class PinballRecallConflict implements Exception {
  const PinballRecallConflict();
}

final class PinballRecallSession
    implements
        OrderedReferenceSession<PinballRecallSession>,
        RoundCheckpoint<PinballRecallRun> {
  PinballRecallSession({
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
        seed > PinballRecallDeck.maxSeed ||
        actions.length > maxActions(tier) ||
        activeMs < 0 ||
        activeMs > ActiveTrainingClock.maxMilliseconds ||
        (completion != null &&
            (completion < 0 || completion > 253402300799999)) ||
        replay().complete != (completion != null)) {
      throw const FormatException('Invalid Pinball Recall checkpoint.');
    }
  }

  /// Each puzzle allows the edit budget, a check and an advance.
  static int maxActions(PinballRecallTier tier) => tier.rounds * 2;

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

  factory PinballRecallSession.decode(Map<String, dynamic> row) {
    final id = row['id'];
    final seed = row['seed'];
    final tier = PinballRecallTier.values
        .where((tier) => tier.name == row['tier'])
        .firstOrNull;
    final actions = row['actions'];
    final time = row['activeMs'];
    final completion = row['completedMs'];
    if (row.length != _fields.length ||
        !_fields.every(row.containsKey) ||
        row['game'] != PinballRecallDeck.gameId ||
        row['generatorVersion'] != PinballRecallDeck.generatorVersion ||
        row['scoreVersion'] != pinballRecallScoreVersion ||
        id is! String ||
        seed is! int ||
        tier == null ||
        actions is! String ||
        row['revision'] is! int ||
        row['revision'] != actions.length ||
        time is! int ||
        (completion != null && completion is! int)) {
      throw const FormatException('Unsupported Pinball Recall checkpoint.');
    }
    return PinballRecallSession(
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
  final PinballRecallTier tier;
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
  PinballRecallRun replay() {
    final run = QuickChoiceRun(
      PinballRecallDeck(seed: seed, tier: tier).questions,
    );
    for (var index = 0; index < actions.length; index++) {
      if (!run.apply(actions[index])) {
        throw const FormatException('Invalid Pinball Recall action history.');
      }
    }
    return run;
  }

  PinballRecallSession advance(String action, int at, int measuredMs) {
    final run = replay();
    if (!run.apply(action)) throw const PinballRecallConflict();
    return PinballRecallSession(
      id: id,
      seed: seed,
      tier: tier,
      actions: actions + action,
      activeMs: _checkedTime(measuredMs),
      completedMs: run.complete ? at : null,
    );
  }

  PinballRecallSession withActiveTime(int measuredMs) => PinballRecallSession(
    id: id,
    seed: seed,
    tier: tier,
    actions: actions,
    activeMs: _checkedTime(measuredMs),
  );

  int _checkedTime(int measuredMs) {
    if (completedMs != null || measuredMs < activeMs) {
      throw const PinballRecallConflict();
    }
    return measuredMs;
  }

  @override
  bool isPrefixOf(PinballRecallSession other) =>
      id == other.id &&
      seed == other.seed &&
      tier == other.tier &&
      other.actions.startsWith(actions);

  @override
  Map<String, Object?> toRow() => {
    'game': PinballRecallDeck.gameId,
    'id': id,
    'seed': seed,
    'tier': tier.name,
    'actions': actions,
    'revision': revision,
    'generatorVersion': PinballRecallDeck.generatorVersion,
    'scoreVersion': pinballRecallScoreVersion,
    'completedMs': completedMs,
    'activeMs': activeMs,
  };
}
