import '../framework/active_training_clock.dart';
import '../framework/choice_run.dart';
import '../framework/reference_session.dart';
import 'bridge_builder_rules.dart';

abstract interface class BridgeBuilderStore {
  Future<BridgeBuilderSession?> activeBridgeBuilder();
  Future<BridgeBuilderSession?> latestBridgeBuilder();
  Future<BridgeBuilderSession> startBridgeBuilder({
    required int seed,
    required BridgeBuilderTier tier,
  });
  Future<BridgeBuilderSession> saveBridgeBuilder(
    BridgeBuilderSession previous,
    String action, {
    required int activeMs,
  });
  Future<BridgeBuilderSession> saveBridgeBuilderTime(
    BridgeBuilderSession previous,
    int activeMs,
  );
  Future<void> discardBridgeBuilder(BridgeBuilderSession session);
}

final class BridgeBuilderConflict implements Exception {
  const BridgeBuilderConflict();
}

final class BridgeBuilderSession
    implements
        OrderedReferenceSession<BridgeBuilderSession>,
        RoundCheckpoint<BridgeBuilderRun> {
  BridgeBuilderSession({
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
        seed > BridgeBuilderDeck.maxSeed ||
        actions.length > maxActions(tier) ||
        activeMs < 0 ||
        activeMs > ActiveTrainingClock.maxMilliseconds ||
        (completion != null &&
            (completion < 0 || completion > 253402300799999)) ||
        replay().complete != (completion != null)) {
      throw const FormatException('Invalid Bridge Builder checkpoint.');
    }
  }

  /// Each puzzle allows the edit budget, a check and an advance.
  static int maxActions(BridgeBuilderTier tier) =>
      tier.rounds * (BridgeBuilderRun.editLimit + 2) - 1;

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

  factory BridgeBuilderSession.decode(Map<String, dynamic> row) {
    final id = row['id'];
    final seed = row['seed'];
    final tier = BridgeBuilderTier.values
        .where((tier) => tier.name == row['tier'])
        .firstOrNull;
    final actions = row['actions'];
    final time = row['activeMs'];
    final completion = row['completedMs'];
    if (row.length != _fields.length ||
        !_fields.every(row.containsKey) ||
        row['game'] != BridgeBuilderDeck.gameId ||
        row['generatorVersion'] != BridgeBuilderDeck.generatorVersion ||
        row['scoreVersion'] != BridgeBuilderRun.scoreVersion ||
        id is! String ||
        seed is! int ||
        tier == null ||
        actions is! String ||
        row['revision'] is! int ||
        row['revision'] != actions.length ||
        time is! int ||
        (completion != null && completion is! int)) {
      throw const FormatException('Unsupported Bridge Builder checkpoint.');
    }
    return BridgeBuilderSession(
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
  final BridgeBuilderTier tier;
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
  BridgeBuilderRun replay() {
    final run = BridgeBuilderRun(BridgeBuilderDeck(seed: seed, tier: tier));
    for (var index = 0; index < actions.length; index++) {
      if (!run.apply(actions[index])) {
        throw const FormatException('Invalid Bridge Builder action history.');
      }
    }
    return run;
  }

  BridgeBuilderSession advance(String action, int at, int measuredMs) {
    final run = replay();
    if (!run.apply(action)) throw const BridgeBuilderConflict();
    return BridgeBuilderSession(
      id: id,
      seed: seed,
      tier: tier,
      actions: actions + action,
      activeMs: _checkedTime(measuredMs),
      completedMs: run.complete ? at : null,
    );
  }

  BridgeBuilderSession withActiveTime(int measuredMs) => BridgeBuilderSession(
    id: id,
    seed: seed,
    tier: tier,
    actions: actions,
    activeMs: _checkedTime(measuredMs),
  );

  int _checkedTime(int measuredMs) {
    if (completedMs != null || measuredMs < activeMs) {
      throw const BridgeBuilderConflict();
    }
    return measuredMs;
  }

  @override
  bool isPrefixOf(BridgeBuilderSession other) =>
      id == other.id &&
      seed == other.seed &&
      tier == other.tier &&
      other.actions.startsWith(actions);

  @override
  Map<String, Object?> toRow() => {
    'game': BridgeBuilderDeck.gameId,
    'id': id,
    'seed': seed,
    'tier': tier.name,
    'actions': actions,
    'revision': revision,
    'generatorVersion': BridgeBuilderDeck.generatorVersion,
    'scoreVersion': BridgeBuilderRun.scoreVersion,
    'completedMs': completedMs,
    'activeMs': activeMs,
  };
}
