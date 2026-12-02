import '../framework/active_training_clock.dart';
import '../framework/choice_run.dart';
import '../framework/reference_session.dart';
import 'rule_discovery_rules.dart';

abstract interface class RuleDiscoveryStore {
  Future<RuleDiscoverySession?> activeRuleDiscovery();
  Future<RuleDiscoverySession?> latestRuleDiscovery();
  Future<RuleDiscoverySession> startRuleDiscovery({
    required int seed,
    required RuleDiscoveryTier tier,
  });
  Future<RuleDiscoverySession> saveRuleDiscovery(
    RuleDiscoverySession previous,
    String action, {
    required int activeMs,
  });
  Future<RuleDiscoverySession> saveRuleDiscoveryTime(
    RuleDiscoverySession previous,
    int activeMs,
  );
  Future<void> discardRuleDiscovery(RuleDiscoverySession session);
}

final class RuleDiscoveryConflict implements Exception {
  const RuleDiscoveryConflict();
}

final class RuleDiscoverySession
    implements
        OrderedReferenceSession<RuleDiscoverySession>,
        RoundCheckpoint<RuleDiscoveryRun> {
  RuleDiscoverySession({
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
        seed > RuleDiscoveryDeck.maxSeed ||
        actions.length > maxActions ||
        activeMs < 0 ||
        activeMs > ActiveTrainingClock.maxMilliseconds ||
        (completion != null &&
            (completion < 0 || completion > 253402300799999)) ||
        replay().complete != (completion != null)) {
      throw const FormatException('Invalid Rule Discovery checkpoint.');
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

  factory RuleDiscoverySession.decode(Map<String, dynamic> row) {
    final id = row['id'];
    final seed = row['seed'];
    final tier = RuleDiscoveryTier.values
        .where((tier) => tier.name == row['tier'])
        .firstOrNull;
    final actions = row['actions'];
    final time = row['activeMs'];
    final completion = row['completedMs'];
    if (row.length != _fields.length ||
        !_fields.every(row.containsKey) ||
        row['game'] != RuleDiscoveryDeck.gameId ||
        row['generatorVersion'] != RuleDiscoveryDeck.generatorVersion ||
        row['scoreVersion'] != RuleDiscoveryRun.scoreVersion ||
        id is! String ||
        seed is! int ||
        tier == null ||
        actions is! String ||
        row['revision'] is! int ||
        row['revision'] != actions.length ||
        time is! int ||
        (completion != null && completion is! int)) {
      throw const FormatException('Unsupported Rule Discovery checkpoint.');
    }
    return RuleDiscoverySession(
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
  final RuleDiscoveryTier tier;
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
  RuleDiscoveryRun replay() {
    final run = RuleDiscoveryRun(RuleDiscoveryDeck(seed: seed, tier: tier));
    for (var index = 0; index < actions.length; index++) {
      if (!run.apply(actions[index])) {
        throw const FormatException('Invalid Rule Discovery action history.');
      }
    }
    return run;
  }

  RuleDiscoverySession advance(String action, int at, int measuredMs) {
    final run = replay();
    if (!canEdit || !run.apply(action)) throw const RuleDiscoveryConflict();
    return RuleDiscoverySession(
      id: id,
      seed: seed,
      tier: tier,
      actions: actions + action,
      activeMs: _checkedTime(measuredMs),
      completedMs: run.complete ? at : null,
    );
  }

  RuleDiscoverySession withActiveTime(int measuredMs) => RuleDiscoverySession(
    id: id,
    seed: seed,
    tier: tier,
    actions: actions,
    activeMs: _checkedTime(measuredMs),
  );

  int _checkedTime(int measuredMs) {
    if (completedMs != null || measuredMs < activeMs) {
      throw const RuleDiscoveryConflict();
    }
    return measuredMs;
  }

  @override
  bool isPrefixOf(RuleDiscoverySession other) =>
      id == other.id &&
      seed == other.seed &&
      tier == other.tier &&
      other.actions.startsWith(actions);

  @override
  Map<String, Object?> toRow() => {
    'game': RuleDiscoveryDeck.gameId,
    'id': id,
    'seed': seed,
    'tier': tier.name,
    'actions': actions,
    'revision': revision,
    'generatorVersion': RuleDiscoveryDeck.generatorVersion,
    'scoreVersion': RuleDiscoveryRun.scoreVersion,
    'completedMs': completedMs,
    'activeMs': activeMs,
  };
}
