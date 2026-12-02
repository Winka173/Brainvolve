import '../framework/active_training_clock.dart';
import '../framework/choice_run.dart';
import '../framework/reference_session.dart';
import 'memory_matrix_rules.dart';

abstract interface class MemoryMatrixStore {
  Future<MemoryMatrixSession?> activeMemoryMatrix();
  Future<MemoryMatrixSession?> latestMemoryMatrix();
  Future<MemoryMatrixSession> startMemoryMatrix({
    required int seed,
    required MemoryMatrixTier tier,
  });
  Future<MemoryMatrixSession> saveMemoryMatrix(
    MemoryMatrixSession previous,
    String action, {
    required int activeMs,
  });
  Future<MemoryMatrixSession> saveMemoryMatrixTime(
    MemoryMatrixSession previous,
    int activeMs,
  );
  Future<void> discardMemoryMatrix(MemoryMatrixSession session);
}

final class MemoryMatrixConflict implements Exception {
  const MemoryMatrixConflict();
}

final class MemoryMatrixSession
    implements
        OrderedReferenceSession<MemoryMatrixSession>,
        RoundCheckpoint<MemoryMatrixRun> {
  MemoryMatrixSession({
    required this.id,
    required this.seed,
    required this.tier,
    required List<String> actions,
    required this.activeMs,
    this.completedMs,
  }) : actions = List.unmodifiable(actions) {
    final completion = completedMs;
    if (!_id.hasMatch(id) ||
        seed < 1 ||
        seed > MemoryMatrixDeck.maxSeed ||
        actions.length > maxActions ||
        activeMs < 0 ||
        activeMs > ActiveTrainingClock.maxMilliseconds ||
        (completion != null &&
            (completion < 0 || completion > 253402300799999)) ||
        replay().complete != (completion != null)) {
      throw const FormatException('Invalid Memory Matrix checkpoint.');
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

  factory MemoryMatrixSession.decode(Map<String, dynamic> row) {
    final id = row['id'];
    final seed = row['seed'];
    final tier = MemoryMatrixTier.values
        .where((tier) => tier.name == row['tier'])
        .firstOrNull;
    final actions = row['actions'];
    final time = row['activeMs'];
    final completion = row['completedMs'];
    if (row.length != _fields.length ||
        !_fields.every(row.containsKey) ||
        row['game'] != MemoryMatrixDeck.gameId ||
        row['generatorVersion'] != MemoryMatrixDeck.generatorVersion ||
        row['scoreVersion'] != MemoryMatrixRun.scoreVersion ||
        id is! String ||
        seed is! int ||
        tier == null ||
        actions is! List ||
        actions.length > maxActions ||
        actions.any((action) => action is! String || action.length > 2) ||
        row['revision'] is! int ||
        row['revision'] != actions.length ||
        time is! int ||
        (completion != null && completion is! int)) {
      throw const FormatException('Unsupported Memory Matrix checkpoint.');
    }
    return MemoryMatrixSession(
      id: id,
      seed: seed,
      tier: tier,
      actions: actions.cast<String>(),
      activeMs: time,
      completedMs: completion as int?,
    );
  }

  @override
  final String id;
  @override
  final int seed;
  final MemoryMatrixTier tier;
  final List<String> actions;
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
  MemoryMatrixRun replay() {
    final run = MemoryMatrixRun(MemoryMatrixDeck(seed: seed, tier: tier));
    for (final action in actions) {
      if (!run.apply(action)) {
        throw const FormatException('Invalid Memory Matrix action history.');
      }
    }
    return run;
  }

  MemoryMatrixSession advance(String action, int at, int measuredMs) {
    final run = replay();
    if (!canEdit || !run.apply(action)) throw const MemoryMatrixConflict();
    return MemoryMatrixSession(
      id: id,
      seed: seed,
      tier: tier,
      actions: [...actions, action],
      activeMs: _checkedTime(measuredMs),
      completedMs: run.complete ? at : null,
    );
  }

  MemoryMatrixSession withActiveTime(int measuredMs) => MemoryMatrixSession(
    id: id,
    seed: seed,
    tier: tier,
    actions: actions,
    activeMs: _checkedTime(measuredMs),
  );

  int _checkedTime(int measuredMs) {
    if (completedMs != null || measuredMs < activeMs) {
      throw const MemoryMatrixConflict();
    }
    return measuredMs;
  }

  @override
  bool isPrefixOf(MemoryMatrixSession other) =>
      id == other.id &&
      seed == other.seed &&
      tier == other.tier &&
      revision <= other.revision &&
      actions.indexed.every((action) => other.actions[action.$1] == action.$2);

  @override
  Map<String, Object?> toRow() => {
    'game': MemoryMatrixDeck.gameId,
    'id': id,
    'seed': seed,
    'tier': tier.name,
    'actions': actions,
    'revision': revision,
    'generatorVersion': MemoryMatrixDeck.generatorVersion,
    'scoreVersion': MemoryMatrixRun.scoreVersion,
    'activeMs': activeMs,
    'completedMs': completedMs,
  };
}
