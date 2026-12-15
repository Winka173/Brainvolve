import '../framework/active_training_clock.dart';
import '../framework/choice_run.dart';
import '../framework/reference_session.dart';
import 'river_watch_rules.dart';
import '../math/quick_choice.dart';

abstract interface class RiverWatchStore {
  Future<RiverWatchSession?> activeRiverWatch();
  Future<RiverWatchSession?> latestRiverWatch();
  Future<RiverWatchSession> startRiverWatch({
    required int seed,
    required RiverWatchTier tier,
  });
  Future<RiverWatchSession> saveRiverWatch(
    RiverWatchSession previous,
    String action, {
    required int activeMs,
  });
  Future<RiverWatchSession> saveRiverWatchTime(
    RiverWatchSession previous,
    int activeMs,
  );
  Future<void> discardRiverWatch(RiverWatchSession session);
}

final class RiverWatchConflict implements Exception {
  const RiverWatchConflict();
}

final class RiverWatchSession
    implements
        OrderedReferenceSession<RiverWatchSession>,
        RoundCheckpoint<RiverWatchRun> {
  RiverWatchSession({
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
        seed > RiverWatchDeck.maxSeed ||
        actions.length > maxActions(tier) ||
        activeMs < 0 ||
        activeMs > ActiveTrainingClock.maxMilliseconds ||
        (completion != null &&
            (completion < 0 || completion > 253402300799999)) ||
        replay().complete != (completion != null)) {
      throw const FormatException('Invalid River Watch checkpoint.');
    }
  }

  /// Each puzzle allows the edit budget, a check and an advance.
  static int maxActions(RiverWatchTier tier) => tier.rounds * 2;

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

  factory RiverWatchSession.decode(Map<String, dynamic> row) {
    final id = row['id'];
    final seed = row['seed'];
    final tier = RiverWatchTier.values
        .where((tier) => tier.name == row['tier'])
        .firstOrNull;
    final actions = row['actions'];
    final time = row['activeMs'];
    final completion = row['completedMs'];
    if (row.length != _fields.length ||
        !_fields.every(row.containsKey) ||
        row['game'] != RiverWatchDeck.gameId ||
        row['generatorVersion'] != RiverWatchDeck.generatorVersion ||
        row['scoreVersion'] != riverWatchScoreVersion ||
        id is! String ||
        seed is! int ||
        tier == null ||
        actions is! String ||
        row['revision'] is! int ||
        row['revision'] != actions.length ||
        time is! int ||
        (completion != null && completion is! int)) {
      throw const FormatException('Unsupported River Watch checkpoint.');
    }
    return RiverWatchSession(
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
  final RiverWatchTier tier;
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
  RiverWatchRun replay() {
    final run = QuickChoiceRun(
      RiverWatchDeck(seed: seed, tier: tier).questions,
    );
    for (var index = 0; index < actions.length; index++) {
      if (!run.apply(actions[index])) {
        throw const FormatException('Invalid River Watch action history.');
      }
    }
    return run;
  }

  RiverWatchSession advance(String action, int at, int measuredMs) {
    final run = replay();
    if (!run.apply(action)) throw const RiverWatchConflict();
    return RiverWatchSession(
      id: id,
      seed: seed,
      tier: tier,
      actions: actions + action,
      activeMs: _checkedTime(measuredMs),
      completedMs: run.complete ? at : null,
    );
  }

  RiverWatchSession withActiveTime(int measuredMs) => RiverWatchSession(
    id: id,
    seed: seed,
    tier: tier,
    actions: actions,
    activeMs: _checkedTime(measuredMs),
  );

  int _checkedTime(int measuredMs) {
    if (completedMs != null || measuredMs < activeMs) {
      throw const RiverWatchConflict();
    }
    return measuredMs;
  }

  @override
  bool isPrefixOf(RiverWatchSession other) =>
      id == other.id &&
      seed == other.seed &&
      tier == other.tier &&
      other.actions.startsWith(actions);

  @override
  Map<String, Object?> toRow() => {
    'game': RiverWatchDeck.gameId,
    'id': id,
    'seed': seed,
    'tier': tier.name,
    'actions': actions,
    'revision': revision,
    'generatorVersion': RiverWatchDeck.generatorVersion,
    'scoreVersion': riverWatchScoreVersion,
    'completedMs': completedMs,
    'activeMs': activeMs,
  };
}
