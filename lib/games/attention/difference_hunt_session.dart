import '../framework/active_training_clock.dart';
import '../framework/choice_run.dart';
import '../framework/reference_session.dart';
import 'difference_hunt_rules.dart';

abstract interface class DifferenceHuntStore {
  Future<DifferenceHuntSession?> activeDifferenceHunt();
  Future<DifferenceHuntSession?> latestDifferenceHunt();
  Future<DifferenceHuntSession> startDifferenceHunt({
    required int seed,
    required DifferenceHuntTier tier,
  });
  Future<DifferenceHuntSession> saveDifferenceHunt(
    DifferenceHuntSession previous,
    String action, {
    required int activeMs,
  });
  Future<DifferenceHuntSession> saveDifferenceHuntTime(
    DifferenceHuntSession previous,
    int activeMs,
  );
  Future<void> discardDifferenceHunt(DifferenceHuntSession session);
}

final class DifferenceHuntConflict implements Exception {
  const DifferenceHuntConflict();
}

final class DifferenceHuntSession
    implements
        OrderedReferenceSession<DifferenceHuntSession>,
        RoundCheckpoint<DifferenceHuntRun> {
  DifferenceHuntSession({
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
        seed > DifferenceHuntDeck.maxSeed ||
        actions.length > maxActions ||
        activeMs < 0 ||
        activeMs > ActiveTrainingClock.maxMilliseconds ||
        (completion != null &&
            (completion < 0 || completion > 253402300799999)) ||
        replay().complete != (completion != null)) {
      throw const FormatException('Invalid Difference Hunt checkpoint.');
    }
  }

  static const maxActions = 1024;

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

  factory DifferenceHuntSession.decode(Map<String, dynamic> row) {
    final id = row['id'];
    final seed = row['seed'];
    final tier = DifferenceHuntTier.values
        .where((tier) => tier.name == row['tier'])
        .firstOrNull;
    final actions = row['actions'];
    final time = row['activeMs'];
    final completion = row['completedMs'];
    if (row.length != _fields.length ||
        !_fields.every(row.containsKey) ||
        row['game'] != DifferenceHuntDeck.gameId ||
        row['generatorVersion'] != DifferenceHuntDeck.generatorVersion ||
        row['scoreVersion'] != DifferenceHuntRun.scoreVersion ||
        id is! String ||
        seed is! int ||
        tier == null ||
        actions is! String ||
        row['revision'] is! int ||
        row['revision'] != actions.length ||
        time is! int ||
        (completion != null && completion is! int)) {
      throw const FormatException('Unsupported Difference Hunt checkpoint.');
    }
    return DifferenceHuntSession(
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
  final DifferenceHuntTier tier;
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
  DifferenceHuntRun replay() {
    final run = DifferenceHuntRun(DifferenceHuntDeck(seed: seed, tier: tier));
    for (var index = 0; index < actions.length; index++) {
      if (!run.apply(actions[index])) {
        throw const FormatException('Invalid Difference Hunt action history.');
      }
    }
    return run;
  }

  DifferenceHuntSession advance(String action, int at, int measuredMs) {
    final run = replay();
    if (!canEdit || !run.apply(action)) throw const DifferenceHuntConflict();
    return DifferenceHuntSession(
      id: id,
      seed: seed,
      tier: tier,
      actions: actions + action,
      activeMs: _checkedTime(measuredMs),
      completedMs: run.complete ? at : null,
    );
  }

  DifferenceHuntSession withActiveTime(int measuredMs) => DifferenceHuntSession(
    id: id,
    seed: seed,
    tier: tier,
    actions: actions,
    activeMs: _checkedTime(measuredMs),
  );

  int _checkedTime(int measuredMs) {
    if (completedMs != null || measuredMs < activeMs) {
      throw const DifferenceHuntConflict();
    }
    return measuredMs;
  }

  @override
  bool isPrefixOf(DifferenceHuntSession other) =>
      id == other.id &&
      seed == other.seed &&
      tier == other.tier &&
      other.actions.startsWith(actions);

  @override
  Map<String, Object?> toRow() => {
    'game': DifferenceHuntDeck.gameId,
    'id': id,
    'seed': seed,
    'tier': tier.name,
    'actions': actions,
    'revision': revision,
    'generatorVersion': DifferenceHuntDeck.generatorVersion,
    'scoreVersion': DifferenceHuntRun.scoreVersion,
    'completedMs': completedMs,
    'activeMs': activeMs,
  };
}
