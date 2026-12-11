import '../framework/active_training_clock.dart';
import '../framework/choice_run.dart';
import '../framework/reference_session.dart';
import 'flow_network_rules.dart';

abstract interface class FlowNetworkStore {
  Future<FlowNetworkSession?> activeFlowNetwork();
  Future<FlowNetworkSession?> latestFlowNetwork();
  Future<FlowNetworkSession> startFlowNetwork({
    required int seed,
    required FlowNetworkTier tier,
  });
  Future<FlowNetworkSession> saveFlowNetwork(
    FlowNetworkSession previous,
    String action, {
    required int activeMs,
  });
  Future<FlowNetworkSession> saveFlowNetworkTime(
    FlowNetworkSession previous,
    int activeMs,
  );
  Future<void> discardFlowNetwork(FlowNetworkSession session);
}

final class FlowNetworkConflict implements Exception {
  const FlowNetworkConflict();
}

final class FlowNetworkSession
    implements
        OrderedReferenceSession<FlowNetworkSession>,
        RoundCheckpoint<FlowNetworkRun> {
  FlowNetworkSession({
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
        seed > FlowNetworkDeck.maxSeed ||
        actions.length > maxActions(tier) ||
        activeMs < 0 ||
        activeMs > ActiveTrainingClock.maxMilliseconds ||
        (completion != null &&
            (completion < 0 || completion > 253402300799999)) ||
        replay().complete != (completion != null)) {
      throw const FormatException('Invalid Flow Network checkpoint.');
    }
  }

  /// Each puzzle allows the edit budget, a check and an advance.
  static int maxActions(FlowNetworkTier tier) =>
      tier.rounds * (FlowNetworkRun.editLimit + 2) - 1;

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

  factory FlowNetworkSession.decode(Map<String, dynamic> row) {
    final id = row['id'];
    final seed = row['seed'];
    final tier = FlowNetworkTier.values
        .where((tier) => tier.name == row['tier'])
        .firstOrNull;
    final actions = row['actions'];
    final time = row['activeMs'];
    final completion = row['completedMs'];
    if (row.length != _fields.length ||
        !_fields.every(row.containsKey) ||
        row['game'] != FlowNetworkDeck.gameId ||
        row['generatorVersion'] != FlowNetworkDeck.generatorVersion ||
        row['scoreVersion'] != FlowNetworkRun.scoreVersion ||
        id is! String ||
        seed is! int ||
        tier == null ||
        actions is! String ||
        row['revision'] is! int ||
        row['revision'] != actions.length ||
        time is! int ||
        (completion != null && completion is! int)) {
      throw const FormatException('Unsupported Flow Network checkpoint.');
    }
    return FlowNetworkSession(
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
  final FlowNetworkTier tier;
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
  FlowNetworkRun replay() {
    final run = FlowNetworkRun(FlowNetworkDeck(seed: seed, tier: tier));
    for (var index = 0; index < actions.length; index++) {
      if (!run.apply(actions[index])) {
        throw const FormatException('Invalid Flow Network action history.');
      }
    }
    return run;
  }

  FlowNetworkSession advance(String action, int at, int measuredMs) {
    final run = replay();
    if (!run.apply(action)) throw const FlowNetworkConflict();
    return FlowNetworkSession(
      id: id,
      seed: seed,
      tier: tier,
      actions: actions + action,
      activeMs: _checkedTime(measuredMs),
      completedMs: run.complete ? at : null,
    );
  }

  FlowNetworkSession withActiveTime(int measuredMs) => FlowNetworkSession(
    id: id,
    seed: seed,
    tier: tier,
    actions: actions,
    activeMs: _checkedTime(measuredMs),
  );

  int _checkedTime(int measuredMs) {
    if (completedMs != null || measuredMs < activeMs) {
      throw const FlowNetworkConflict();
    }
    return measuredMs;
  }

  @override
  bool isPrefixOf(FlowNetworkSession other) =>
      id == other.id &&
      seed == other.seed &&
      tier == other.tier &&
      other.actions.startsWith(actions);

  @override
  Map<String, Object?> toRow() => {
    'game': FlowNetworkDeck.gameId,
    'id': id,
    'seed': seed,
    'tier': tier.name,
    'actions': actions,
    'revision': revision,
    'generatorVersion': FlowNetworkDeck.generatorVersion,
    'scoreVersion': FlowNetworkRun.scoreVersion,
    'completedMs': completedMs,
    'activeMs': activeMs,
  };
}
