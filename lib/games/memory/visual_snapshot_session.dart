import '../framework/active_training_clock.dart';
import '../framework/choice_run.dart';
import '../framework/reference_session.dart';
import 'visual_snapshot_rules.dart';

abstract interface class VisualSnapshotStore {
  Future<VisualSnapshotSession?> activeVisualSnapshot();
  Future<VisualSnapshotSession?> latestVisualSnapshot();
  Future<VisualSnapshotSession> startVisualSnapshot({
    required int seed,
    required VisualSnapshotTier tier,
  });
  Future<VisualSnapshotSession> saveVisualSnapshot(
    VisualSnapshotSession previous,
    String action, {
    required int activeMs,
  });
  Future<VisualSnapshotSession> saveVisualSnapshotTime(
    VisualSnapshotSession previous,
    int activeMs,
  );
  Future<void> discardVisualSnapshot(VisualSnapshotSession session);
}

final class VisualSnapshotConflict implements Exception {
  const VisualSnapshotConflict();
}

final class VisualSnapshotSession
    implements
        OrderedReferenceSession<VisualSnapshotSession>,
        RoundCheckpoint<VisualSnapshotRun> {
  VisualSnapshotSession({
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
        seed > VisualSnapshotDeck.maxSeed ||
        actions.length > maxActions ||
        activeMs < 0 ||
        activeMs > ActiveTrainingClock.maxMilliseconds ||
        (completion != null &&
            (completion < 0 || completion > 253402300799999)) ||
        replay().complete != (completion != null)) {
      throw const FormatException('Invalid Visual Snapshot checkpoint.');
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

  factory VisualSnapshotSession.decode(Map<String, dynamic> row) {
    final id = row['id'];
    final seed = row['seed'];
    final tier = VisualSnapshotTier.values
        .where((tier) => tier.name == row['tier'])
        .firstOrNull;
    final actions = row['actions'];
    final time = row['activeMs'];
    final completion = row['completedMs'];
    if (row.length != _fields.length ||
        !_fields.every(row.containsKey) ||
        row['game'] != VisualSnapshotDeck.gameId ||
        row['generatorVersion'] != VisualSnapshotDeck.generatorVersion ||
        row['scoreVersion'] != VisualSnapshotRun.scoreVersion ||
        id is! String ||
        seed is! int ||
        tier == null ||
        actions is! List ||
        actions.length > maxActions ||
        actions.any((action) => action is! String || action.length > 3) ||
        row['revision'] is! int ||
        row['revision'] != actions.length ||
        time is! int ||
        (completion != null && completion is! int)) {
      throw const FormatException('Unsupported Visual Snapshot checkpoint.');
    }
    return VisualSnapshotSession(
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
  final VisualSnapshotTier tier;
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
  VisualSnapshotRun replay() {
    final run = VisualSnapshotRun(VisualSnapshotDeck(seed: seed, tier: tier));
    for (final action in actions) {
      if (!run.apply(action)) {
        throw const FormatException('Invalid Visual Snapshot action history.');
      }
    }
    return run;
  }

  VisualSnapshotSession advance(String action, int at, int measuredMs) {
    final run = replay();
    if (!canEdit || !run.apply(action)) throw const VisualSnapshotConflict();
    return VisualSnapshotSession(
      id: id,
      seed: seed,
      tier: tier,
      actions: [...actions, action],
      activeMs: _checkedTime(measuredMs),
      completedMs: run.complete ? at : null,
    );
  }

  VisualSnapshotSession withActiveTime(int measuredMs) => VisualSnapshotSession(
    id: id,
    seed: seed,
    tier: tier,
    actions: actions,
    activeMs: _checkedTime(measuredMs),
  );

  int _checkedTime(int measuredMs) {
    if (completedMs != null || measuredMs < activeMs) {
      throw const VisualSnapshotConflict();
    }
    return measuredMs;
  }

  @override
  bool isPrefixOf(VisualSnapshotSession other) =>
      id == other.id &&
      seed == other.seed &&
      tier == other.tier &&
      revision <= other.revision &&
      actions.indexed.every((action) => other.actions[action.$1] == action.$2);

  @override
  Map<String, Object?> toRow() => {
    'game': VisualSnapshotDeck.gameId,
    'id': id,
    'seed': seed,
    'tier': tier.name,
    'actions': actions,
    'revision': revision,
    'generatorVersion': VisualSnapshotDeck.generatorVersion,
    'scoreVersion': VisualSnapshotRun.scoreVersion,
    'activeMs': activeMs,
    'completedMs': completedMs,
  };
}
