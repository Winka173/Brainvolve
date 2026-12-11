import '../framework/active_training_clock.dart';
import '../framework/choice_run.dart';
import '../framework/reference_session.dart';
import 'resource_planner_rules.dart';

abstract interface class ResourcePlannerStore {
  Future<ResourcePlannerSession?> activeResourcePlanner();
  Future<ResourcePlannerSession?> latestResourcePlanner();
  Future<ResourcePlannerSession> startResourcePlanner({
    required int seed,
    required ResourcePlannerTier tier,
  });
  Future<ResourcePlannerSession> saveResourcePlanner(
    ResourcePlannerSession previous,
    String action, {
    required int activeMs,
  });
  Future<ResourcePlannerSession> saveResourcePlannerTime(
    ResourcePlannerSession previous,
    int activeMs,
  );
  Future<void> discardResourcePlanner(ResourcePlannerSession session);
}

final class ResourcePlannerConflict implements Exception {
  const ResourcePlannerConflict();
}

final class ResourcePlannerSession
    implements
        OrderedReferenceSession<ResourcePlannerSession>,
        RoundCheckpoint<ResourcePlannerRun> {
  ResourcePlannerSession({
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
        seed > ResourcePlannerDeck.maxSeed ||
        actions.length > maxActions(tier) ||
        activeMs < 0 ||
        activeMs > ActiveTrainingClock.maxMilliseconds ||
        (completion != null &&
            (completion < 0 || completion > 253402300799999)) ||
        replay().complete != (completion != null)) {
      throw const FormatException('Invalid Resource Planner checkpoint.');
    }
  }

  /// Each puzzle allows the edit budget, a check and an advance.
  static int maxActions(ResourcePlannerTier tier) =>
      tier.rounds * (ResourcePlannerRun.editLimit + 2) - 1;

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

  factory ResourcePlannerSession.decode(Map<String, dynamic> row) {
    final id = row['id'];
    final seed = row['seed'];
    final tier = ResourcePlannerTier.values
        .where((tier) => tier.name == row['tier'])
        .firstOrNull;
    final actions = row['actions'];
    final time = row['activeMs'];
    final completion = row['completedMs'];
    if (row.length != _fields.length ||
        !_fields.every(row.containsKey) ||
        row['game'] != ResourcePlannerDeck.gameId ||
        row['generatorVersion'] != ResourcePlannerDeck.generatorVersion ||
        row['scoreVersion'] != ResourcePlannerRun.scoreVersion ||
        id is! String ||
        seed is! int ||
        tier == null ||
        actions is! String ||
        row['revision'] is! int ||
        row['revision'] != actions.length ||
        time is! int ||
        (completion != null && completion is! int)) {
      throw const FormatException('Unsupported Resource Planner checkpoint.');
    }
    return ResourcePlannerSession(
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
  final ResourcePlannerTier tier;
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
  ResourcePlannerRun replay() {
    final run = ResourcePlannerRun(ResourcePlannerDeck(seed: seed, tier: tier));
    for (var index = 0; index < actions.length; index++) {
      if (!run.apply(actions[index])) {
        throw const FormatException('Invalid Resource Planner action history.');
      }
    }
    return run;
  }

  ResourcePlannerSession advance(String action, int at, int measuredMs) {
    final run = replay();
    if (!run.apply(action)) throw const ResourcePlannerConflict();
    return ResourcePlannerSession(
      id: id,
      seed: seed,
      tier: tier,
      actions: actions + action,
      activeMs: _checkedTime(measuredMs),
      completedMs: run.complete ? at : null,
    );
  }

  ResourcePlannerSession withActiveTime(int measuredMs) =>
      ResourcePlannerSession(
        id: id,
        seed: seed,
        tier: tier,
        actions: actions,
        activeMs: _checkedTime(measuredMs),
      );

  int _checkedTime(int measuredMs) {
    if (completedMs != null || measuredMs < activeMs) {
      throw const ResourcePlannerConflict();
    }
    return measuredMs;
  }

  @override
  bool isPrefixOf(ResourcePlannerSession other) =>
      id == other.id &&
      seed == other.seed &&
      tier == other.tier &&
      other.actions.startsWith(actions);

  @override
  Map<String, Object?> toRow() => {
    'game': ResourcePlannerDeck.gameId,
    'id': id,
    'seed': seed,
    'tier': tier.name,
    'actions': actions,
    'revision': revision,
    'generatorVersion': ResourcePlannerDeck.generatorVersion,
    'scoreVersion': ResourcePlannerRun.scoreVersion,
    'completedMs': completedMs,
    'activeMs': activeMs,
  };
}
