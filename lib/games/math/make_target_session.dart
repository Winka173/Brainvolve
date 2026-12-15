import '../framework/active_training_clock.dart';
import '../framework/choice_run.dart';
import '../framework/reference_session.dart';
import 'make_target_rules.dart';
import 'quick_choice.dart';

abstract interface class MakeTargetStore {
  Future<MakeTargetSession?> activeMakeTarget();
  Future<MakeTargetSession?> latestMakeTarget();
  Future<MakeTargetSession> startMakeTarget({
    required int seed,
    required MakeTargetTier tier,
  });
  Future<MakeTargetSession> saveMakeTarget(
    MakeTargetSession previous,
    String action, {
    required int activeMs,
  });
  Future<MakeTargetSession> saveMakeTargetTime(
    MakeTargetSession previous,
    int activeMs,
  );
  Future<void> discardMakeTarget(MakeTargetSession session);
}

final class MakeTargetConflict implements Exception {
  const MakeTargetConflict();
}

final class MakeTargetSession
    implements
        OrderedReferenceSession<MakeTargetSession>,
        RoundCheckpoint<MakeTargetRun> {
  MakeTargetSession({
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
        seed > MakeTargetDeck.maxSeed ||
        actions.length > maxActions(tier) ||
        activeMs < 0 ||
        activeMs > ActiveTrainingClock.maxMilliseconds ||
        (completion != null &&
            (completion < 0 || completion > 253402300799999)) ||
        replay().complete != (completion != null)) {
      throw const FormatException('Invalid Make 24 checkpoint.');
    }
  }

  /// Each puzzle allows the edit budget, a check and an advance.
  static int maxActions(MakeTargetTier tier) => tier.rounds * 2;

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

  factory MakeTargetSession.decode(Map<String, dynamic> row) {
    final id = row['id'];
    final seed = row['seed'];
    final tier = MakeTargetTier.values
        .where((tier) => tier.name == row['tier'])
        .firstOrNull;
    final actions = row['actions'];
    final time = row['activeMs'];
    final completion = row['completedMs'];
    if (row.length != _fields.length ||
        !_fields.every(row.containsKey) ||
        row['game'] != MakeTargetDeck.gameId ||
        row['generatorVersion'] != MakeTargetDeck.generatorVersion ||
        row['scoreVersion'] != makeTargetScoreVersion ||
        id is! String ||
        seed is! int ||
        tier == null ||
        actions is! String ||
        row['revision'] is! int ||
        row['revision'] != actions.length ||
        time is! int ||
        (completion != null && completion is! int)) {
      throw const FormatException('Unsupported Make 24 checkpoint.');
    }
    return MakeTargetSession(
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
  final MakeTargetTier tier;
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
  MakeTargetRun replay() {
    final run = QuickChoiceRun(
      MakeTargetDeck(seed: seed, tier: tier).questions,
    );
    for (var index = 0; index < actions.length; index++) {
      if (!run.apply(actions[index])) {
        throw const FormatException('Invalid Make 24 action history.');
      }
    }
    return run;
  }

  MakeTargetSession advance(String action, int at, int measuredMs) {
    final run = replay();
    if (!run.apply(action)) throw const MakeTargetConflict();
    return MakeTargetSession(
      id: id,
      seed: seed,
      tier: tier,
      actions: actions + action,
      activeMs: _checkedTime(measuredMs),
      completedMs: run.complete ? at : null,
    );
  }

  MakeTargetSession withActiveTime(int measuredMs) => MakeTargetSession(
    id: id,
    seed: seed,
    tier: tier,
    actions: actions,
    activeMs: _checkedTime(measuredMs),
  );

  int _checkedTime(int measuredMs) {
    if (completedMs != null || measuredMs < activeMs) {
      throw const MakeTargetConflict();
    }
    return measuredMs;
  }

  @override
  bool isPrefixOf(MakeTargetSession other) =>
      id == other.id &&
      seed == other.seed &&
      tier == other.tier &&
      other.actions.startsWith(actions);

  @override
  Map<String, Object?> toRow() => {
    'game': MakeTargetDeck.gameId,
    'id': id,
    'seed': seed,
    'tier': tier.name,
    'actions': actions,
    'revision': revision,
    'generatorVersion': MakeTargetDeck.generatorVersion,
    'scoreVersion': makeTargetScoreVersion,
    'completedMs': completedMs,
    'activeMs': activeMs,
  };
}
