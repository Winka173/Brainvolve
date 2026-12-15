import '../framework/active_training_clock.dart';
import '../framework/choice_run.dart';
import '../framework/reference_session.dart';
import 'spatial_match_rules.dart';
import '../math/quick_choice.dart';

abstract interface class SpatialMatchStore {
  Future<SpatialMatchSession?> activeSpatialMatch();
  Future<SpatialMatchSession?> latestSpatialMatch();
  Future<SpatialMatchSession> startSpatialMatch({
    required int seed,
    required SpatialMatchTier tier,
  });
  Future<SpatialMatchSession> saveSpatialMatch(
    SpatialMatchSession previous,
    String action, {
    required int activeMs,
  });
  Future<SpatialMatchSession> saveSpatialMatchTime(
    SpatialMatchSession previous,
    int activeMs,
  );
  Future<void> discardSpatialMatch(SpatialMatchSession session);
}

final class SpatialMatchConflict implements Exception {
  const SpatialMatchConflict();
}

final class SpatialMatchSession
    implements
        OrderedReferenceSession<SpatialMatchSession>,
        RoundCheckpoint<SpatialMatchRun> {
  SpatialMatchSession({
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
        seed > SpatialMatchDeck.maxSeed ||
        actions.length > maxActions(tier) ||
        activeMs < 0 ||
        activeMs > ActiveTrainingClock.maxMilliseconds ||
        (completion != null &&
            (completion < 0 || completion > 253402300799999)) ||
        replay().complete != (completion != null)) {
      throw const FormatException('Invalid Spatial Match checkpoint.');
    }
  }

  /// Each puzzle allows the edit budget, a check and an advance.
  static int maxActions(SpatialMatchTier tier) => tier.rounds * 2;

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

  factory SpatialMatchSession.decode(Map<String, dynamic> row) {
    final id = row['id'];
    final seed = row['seed'];
    final tier = SpatialMatchTier.values
        .where((tier) => tier.name == row['tier'])
        .firstOrNull;
    final actions = row['actions'];
    final time = row['activeMs'];
    final completion = row['completedMs'];
    if (row.length != _fields.length ||
        !_fields.every(row.containsKey) ||
        row['game'] != SpatialMatchDeck.gameId ||
        row['generatorVersion'] != SpatialMatchDeck.generatorVersion ||
        row['scoreVersion'] != spatialMatchScoreVersion ||
        id is! String ||
        seed is! int ||
        tier == null ||
        actions is! String ||
        row['revision'] is! int ||
        row['revision'] != actions.length ||
        time is! int ||
        (completion != null && completion is! int)) {
      throw const FormatException('Unsupported Spatial Match checkpoint.');
    }
    return SpatialMatchSession(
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
  final SpatialMatchTier tier;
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
  SpatialMatchRun replay() {
    final run = QuickChoiceRun(
      SpatialMatchDeck(seed: seed, tier: tier).questions,
    );
    for (var index = 0; index < actions.length; index++) {
      if (!run.apply(actions[index])) {
        throw const FormatException('Invalid Spatial Match action history.');
      }
    }
    return run;
  }

  SpatialMatchSession advance(String action, int at, int measuredMs) {
    final run = replay();
    if (!run.apply(action)) throw const SpatialMatchConflict();
    return SpatialMatchSession(
      id: id,
      seed: seed,
      tier: tier,
      actions: actions + action,
      activeMs: _checkedTime(measuredMs),
      completedMs: run.complete ? at : null,
    );
  }

  SpatialMatchSession withActiveTime(int measuredMs) => SpatialMatchSession(
    id: id,
    seed: seed,
    tier: tier,
    actions: actions,
    activeMs: _checkedTime(measuredMs),
  );

  int _checkedTime(int measuredMs) {
    if (completedMs != null || measuredMs < activeMs) {
      throw const SpatialMatchConflict();
    }
    return measuredMs;
  }

  @override
  bool isPrefixOf(SpatialMatchSession other) =>
      id == other.id &&
      seed == other.seed &&
      tier == other.tier &&
      other.actions.startsWith(actions);

  @override
  Map<String, Object?> toRow() => {
    'game': SpatialMatchDeck.gameId,
    'id': id,
    'seed': seed,
    'tier': tier.name,
    'actions': actions,
    'revision': revision,
    'generatorVersion': SpatialMatchDeck.generatorVersion,
    'scoreVersion': spatialMatchScoreVersion,
    'completedMs': completedMs,
    'activeMs': activeMs,
  };
}
