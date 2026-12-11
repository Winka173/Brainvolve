import '../framework/active_training_clock.dart';
import '../framework/choice_run.dart';
import '../framework/reference_session.dart';
import 'block_construction_rules.dart';

abstract interface class BlockConstructionStore {
  Future<BlockConstructionSession?> activeBlockConstruction();
  Future<BlockConstructionSession?> latestBlockConstruction();
  Future<BlockConstructionSession> startBlockConstruction({
    required int seed,
    required BlockConstructionTier tier,
  });
  Future<BlockConstructionSession> saveBlockConstruction(
    BlockConstructionSession previous,
    String action, {
    required int activeMs,
  });
  Future<BlockConstructionSession> saveBlockConstructionTime(
    BlockConstructionSession previous,
    int activeMs,
  );
  Future<void> discardBlockConstruction(BlockConstructionSession session);
}

final class BlockConstructionConflict implements Exception {
  const BlockConstructionConflict();
}

final class BlockConstructionSession
    implements
        OrderedReferenceSession<BlockConstructionSession>,
        RoundCheckpoint<BlockConstructionRun> {
  BlockConstructionSession({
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
        seed > BlockConstructionDeck.maxSeed ||
        actions.length > maxActions(tier) ||
        activeMs < 0 ||
        activeMs > ActiveTrainingClock.maxMilliseconds ||
        (completion != null &&
            (completion < 0 || completion > 253402300799999)) ||
        replay().complete != (completion != null)) {
      throw const FormatException('Invalid Block Construction checkpoint.');
    }
  }

  /// Each model allows the edit budget, a check and an advance.
  static int maxActions(BlockConstructionTier tier) =>
      tier.rounds * (BlockConstructionRun.editLimit + 2) - 1;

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

  factory BlockConstructionSession.decode(Map<String, dynamic> row) {
    final id = row['id'];
    final seed = row['seed'];
    final tier = BlockConstructionTier.values
        .where((tier) => tier.name == row['tier'])
        .firstOrNull;
    final actions = row['actions'];
    final time = row['activeMs'];
    final completion = row['completedMs'];
    if (row.length != _fields.length ||
        !_fields.every(row.containsKey) ||
        row['game'] != BlockConstructionDeck.gameId ||
        row['generatorVersion'] != BlockConstructionDeck.generatorVersion ||
        row['scoreVersion'] != BlockConstructionRun.scoreVersion ||
        id is! String ||
        seed is! int ||
        tier == null ||
        actions is! String ||
        row['revision'] is! int ||
        row['revision'] != actions.length ||
        time is! int ||
        (completion != null && completion is! int)) {
      throw const FormatException('Unsupported Block Construction checkpoint.');
    }
    return BlockConstructionSession(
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
  final BlockConstructionTier tier;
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
  BlockConstructionRun replay() {
    final run = BlockConstructionRun(
      BlockConstructionDeck(seed: seed, tier: tier),
    );
    for (var index = 0; index < actions.length; index++) {
      if (!run.apply(actions[index])) {
        throw const FormatException(
          'Invalid Block Construction action history.',
        );
      }
    }
    return run;
  }

  BlockConstructionSession advance(String action, int at, int measuredMs) {
    final run = replay();
    if (!run.apply(action)) throw const BlockConstructionConflict();
    return BlockConstructionSession(
      id: id,
      seed: seed,
      tier: tier,
      actions: actions + action,
      activeMs: _checkedTime(measuredMs),
      completedMs: run.complete ? at : null,
    );
  }

  BlockConstructionSession withActiveTime(int measuredMs) =>
      BlockConstructionSession(
        id: id,
        seed: seed,
        tier: tier,
        actions: actions,
        activeMs: _checkedTime(measuredMs),
      );

  int _checkedTime(int measuredMs) {
    if (completedMs != null || measuredMs < activeMs) {
      throw const BlockConstructionConflict();
    }
    return measuredMs;
  }

  @override
  bool isPrefixOf(BlockConstructionSession other) =>
      id == other.id &&
      seed == other.seed &&
      tier == other.tier &&
      other.actions.startsWith(actions);

  @override
  Map<String, Object?> toRow() => {
    'game': BlockConstructionDeck.gameId,
    'id': id,
    'seed': seed,
    'tier': tier.name,
    'actions': actions,
    'revision': revision,
    'generatorVersion': BlockConstructionDeck.generatorVersion,
    'scoreVersion': BlockConstructionRun.scoreVersion,
    'completedMs': completedMs,
    'activeMs': activeMs,
  };
}
