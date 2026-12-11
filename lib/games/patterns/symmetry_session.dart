import '../framework/active_training_clock.dart';
import '../framework/choice_run.dart';
import '../framework/reference_session.dart';
import 'symmetry_rules.dart';

abstract interface class SymmetryStore {
  Future<SymmetrySession?> activeSymmetry();
  Future<SymmetrySession?> latestSymmetry();
  Future<SymmetrySession> startSymmetry({
    required int seed,
    required SymmetryTier tier,
  });
  Future<SymmetrySession> saveSymmetry(
    SymmetrySession previous,
    String action, {
    required int activeMs,
  });
  Future<SymmetrySession> saveSymmetryTime(
    SymmetrySession previous,
    int activeMs,
  );
  Future<void> discardSymmetry(SymmetrySession session);
}

final class SymmetryConflict implements Exception {
  const SymmetryConflict();
}

final class SymmetrySession
    implements
        OrderedReferenceSession<SymmetrySession>,
        RoundCheckpoint<SymmetryRun> {
  SymmetrySession({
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
        seed > SymmetryDeck.maxSeed ||
        actions.length > 2 * tier.rounds - 1 ||
        activeMs < 0 ||
        activeMs > ActiveTrainingClock.maxMilliseconds ||
        (completion != null &&
            (completion < 0 || completion > 253402300799999)) ||
        replay().complete != (completion != null)) {
      throw const FormatException('Invalid Symmetry checkpoint.');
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

  factory SymmetrySession.decode(Map<String, dynamic> row) {
    final id = row['id'];
    final seed = row['seed'];
    final tier = SymmetryTier.values
        .where((tier) => tier.name == row['tier'])
        .firstOrNull;
    final actions = row['actions'];
    final time = row['activeMs'];
    final completion = row['completedMs'];
    if (row.length != _fields.length ||
        !_fields.every(row.containsKey) ||
        row['game'] != SymmetryDeck.gameId ||
        row['generatorVersion'] != SymmetryDeck.generatorVersion ||
        row['scoreVersion'] != SymmetryRun.scoreVersion ||
        id is! String ||
        seed is! int ||
        tier == null ||
        actions is! String ||
        row['revision'] is! int ||
        row['revision'] != actions.length ||
        time is! int ||
        (completion != null && completion is! int)) {
      throw const FormatException('Unsupported Symmetry checkpoint.');
    }
    return SymmetrySession(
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
  final SymmetryTier tier;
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
  SymmetryRun replay() {
    final run = SymmetryRun(SymmetryDeck(seed: seed, tier: tier));
    for (var index = 0; index < actions.length; index++) {
      if (!run.apply(actions[index])) {
        throw const FormatException('Invalid Symmetry action history.');
      }
    }
    return run;
  }

  SymmetrySession advance(String action, int at, int measuredMs) {
    final run = replay();
    if (!run.apply(action)) throw const SymmetryConflict();
    return SymmetrySession(
      id: id,
      seed: seed,
      tier: tier,
      actions: actions + action,
      activeMs: _checkedTime(measuredMs),
      completedMs: run.complete ? at : null,
    );
  }

  SymmetrySession withActiveTime(int measuredMs) => SymmetrySession(
    id: id,
    seed: seed,
    tier: tier,
    actions: actions,
    activeMs: _checkedTime(measuredMs),
  );

  int _checkedTime(int measuredMs) {
    if (completedMs != null || measuredMs < activeMs) {
      throw const SymmetryConflict();
    }
    return measuredMs;
  }

  @override
  bool isPrefixOf(SymmetrySession other) =>
      id == other.id &&
      seed == other.seed &&
      tier == other.tier &&
      other.actions.startsWith(actions);

  @override
  Map<String, Object?> toRow() => {
    'game': SymmetryDeck.gameId,
    'id': id,
    'seed': seed,
    'tier': tier.name,
    'actions': actions,
    'revision': revision,
    'generatorVersion': SymmetryDeck.generatorVersion,
    'scoreVersion': SymmetryRun.scoreVersion,
    'completedMs': completedMs,
    'activeMs': activeMs,
  };
}
