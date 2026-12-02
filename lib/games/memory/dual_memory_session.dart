import '../framework/active_training_clock.dart';
import '../framework/choice_run.dart';
import '../framework/reference_session.dart';
import 'dual_memory_rules.dart';

abstract interface class DualMemoryStore {
  Future<DualMemorySession?> activeDualMemory();
  Future<DualMemorySession?> latestDualMemory();
  Future<DualMemorySession> startDualMemory({
    required int seed,
    required DualMemoryTier tier,
  });
  Future<DualMemorySession> saveDualMemory(
    DualMemorySession previous,
    String action, {
    required int activeMs,
  });
  Future<DualMemorySession> saveDualMemoryTime(
    DualMemorySession previous,
    int activeMs,
  );
  Future<void> discardDualMemory(DualMemorySession session);
}

final class DualMemoryConflict implements Exception {
  const DualMemoryConflict();
}

final class DualMemorySession
    implements
        OrderedReferenceSession<DualMemorySession>,
        RoundCheckpoint<DualMemoryRun> {
  DualMemorySession({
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
        seed > DualMemoryDeck.maxSeed ||
        actions.length > tier.rounds * (tier.tags + 3) - 1 ||
        activeMs < 0 ||
        activeMs > ActiveTrainingClock.maxMilliseconds ||
        (completion != null &&
            (completion < 0 || completion > 253402300799999)) ||
        replay().complete != (completion != null)) {
      throw const FormatException('Invalid Dual Memory checkpoint.');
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

  factory DualMemorySession.decode(Map<String, dynamic> row) {
    final id = row['id'];
    final seed = row['seed'];
    final tier = DualMemoryTier.values
        .where((tier) => tier.name == row['tier'])
        .firstOrNull;
    final actions = row['actions'];
    final time = row['activeMs'];
    final completion = row['completedMs'];
    if (row.length != _fields.length ||
        !_fields.every(row.containsKey) ||
        row['game'] != DualMemoryDeck.gameId ||
        row['generatorVersion'] != DualMemoryDeck.generatorVersion ||
        row['scoreVersion'] != DualMemoryRun.scoreVersion ||
        id is! String ||
        seed is! int ||
        tier == null ||
        actions is! String ||
        row['revision'] is! int ||
        row['revision'] != actions.length ||
        time is! int ||
        (completion != null && completion is! int)) {
      throw const FormatException('Unsupported Dual Memory checkpoint.');
    }
    return DualMemorySession(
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
  final DualMemoryTier tier;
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
  DualMemoryRun replay() {
    final run = DualMemoryRun(DualMemoryDeck(seed: seed, tier: tier));
    for (var index = 0; index < actions.length; index++) {
      if (!run.apply(actions[index])) {
        throw const FormatException('Invalid Dual Memory action history.');
      }
    }
    return run;
  }

  DualMemorySession advance(String action, int at, int measuredMs) {
    final run = replay();
    if (!canEdit || !run.apply(action)) throw const DualMemoryConflict();
    return DualMemorySession(
      id: id,
      seed: seed,
      tier: tier,
      actions: actions + action,
      activeMs: _checkedTime(measuredMs),
      completedMs: run.complete ? at : null,
    );
  }

  DualMemorySession withActiveTime(int measuredMs) => DualMemorySession(
    id: id,
    seed: seed,
    tier: tier,
    actions: actions,
    activeMs: _checkedTime(measuredMs),
  );

  int _checkedTime(int measuredMs) {
    if (completedMs != null || measuredMs < activeMs) {
      throw const DualMemoryConflict();
    }
    return measuredMs;
  }

  @override
  bool isPrefixOf(DualMemorySession other) =>
      id == other.id &&
      seed == other.seed &&
      tier == other.tier &&
      other.actions.startsWith(actions);

  @override
  Map<String, Object?> toRow() => {
    'game': DualMemoryDeck.gameId,
    'id': id,
    'seed': seed,
    'tier': tier.name,
    'actions': actions,
    'revision': revision,
    'generatorVersion': DualMemoryDeck.generatorVersion,
    'scoreVersion': DualMemoryRun.scoreVersion,
    'completedMs': completedMs,
    'activeMs': activeMs,
  };
}
