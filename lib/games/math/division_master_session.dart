import '../framework/active_training_clock.dart';
import '../framework/choice_run.dart';
import '../framework/reference_session.dart';
import 'division_master_rules.dart';

abstract interface class DivisionMasterStore {
  Future<DivisionMasterSession?> activeDivisionMaster();
  Future<DivisionMasterSession?> latestDivisionMaster();
  Future<DivisionMasterSession> startDivisionMaster({
    required int seed,
    required DivisionMasterTier tier,
  });
  Future<DivisionMasterSession> saveDivisionMaster(
    DivisionMasterSession previous,
    String action, {
    required int activeMs,
  });
  Future<DivisionMasterSession> saveDivisionMasterTime(
    DivisionMasterSession previous,
    int activeMs,
  );
  Future<void> discardDivisionMaster(DivisionMasterSession session);
}

final class DivisionMasterConflict implements Exception {
  const DivisionMasterConflict();
}

final class DivisionMasterSession
    implements
        OrderedReferenceSession<DivisionMasterSession>,
        RoundCheckpoint<DivisionMasterRun> {
  DivisionMasterSession({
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
        seed > DivisionMasterDeck.maxSeed ||
        actions.length > 2048 ||
        activeMs < 0 ||
        activeMs > ActiveTrainingClock.maxMilliseconds ||
        (completion != null &&
            (completion < 0 || completion > 253402300799999)) ||
        replay().complete != (completion != null)) {
      throw const FormatException('Invalid Division Master checkpoint.');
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

  factory DivisionMasterSession.decode(Map<String, dynamic> row) {
    final id = row['id'];
    final seed = row['seed'];
    final tier = DivisionMasterTier.values
        .where((tier) => tier.name == row['tier'])
        .firstOrNull;
    final actions = row['actions'];
    final time = row['activeMs'];
    final completion = row['completedMs'];
    if (row.length != _fields.length ||
        !_fields.every(row.containsKey) ||
        row['game'] != DivisionMasterDeck.gameId ||
        row['generatorVersion'] != DivisionMasterDeck.generatorVersion ||
        row['scoreVersion'] != DivisionMasterRun.scoreVersion ||
        id is! String ||
        seed is! int ||
        tier == null ||
        actions is! String ||
        row['revision'] is! int ||
        row['revision'] != actions.length ||
        time is! int ||
        (completion != null && completion is! int)) {
      throw const FormatException('Unsupported Division Master checkpoint.');
    }
    return DivisionMasterSession(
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
  final DivisionMasterTier tier;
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
  DivisionMasterRun replay() {
    final run = DivisionMasterRun(DivisionMasterDeck(seed: seed, tier: tier));
    for (var index = 0; index < actions.length; index++) {
      if (!run.apply(actions[index])) {
        throw const FormatException('Invalid Division Master action history.');
      }
    }
    return run;
  }

  DivisionMasterSession advance(String action, int at, int measuredMs) {
    final run = replay();
    if (!run.apply(action)) throw const DivisionMasterConflict();
    return DivisionMasterSession(
      id: id,
      seed: seed,
      tier: tier,
      actions: actions + action,
      activeMs: _checkedTime(measuredMs),
      completedMs: run.complete ? at : null,
    );
  }

  DivisionMasterSession withActiveTime(int measuredMs) => DivisionMasterSession(
    id: id,
    seed: seed,
    tier: tier,
    actions: actions,
    activeMs: _checkedTime(measuredMs),
  );

  int _checkedTime(int measuredMs) {
    if (completedMs != null || measuredMs < activeMs) {
      throw const DivisionMasterConflict();
    }
    return measuredMs;
  }

  @override
  bool isPrefixOf(DivisionMasterSession other) =>
      id == other.id &&
      seed == other.seed &&
      tier == other.tier &&
      other.actions.startsWith(actions);

  @override
  Map<String, Object?> toRow() => {
    'game': DivisionMasterDeck.gameId,
    'id': id,
    'seed': seed,
    'tier': tier.name,
    'actions': actions,
    'revision': revision,
    'generatorVersion': DivisionMasterDeck.generatorVersion,
    'scoreVersion': DivisionMasterRun.scoreVersion,
    'completedMs': completedMs,
    'activeMs': activeMs,
  };
}
