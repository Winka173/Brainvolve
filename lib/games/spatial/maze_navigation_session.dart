import '../framework/active_training_clock.dart';
import '../framework/choice_run.dart';
import '../framework/reference_session.dart';
import 'maze_navigation_rules.dart';

abstract interface class MazeNavigationStore {
  Future<MazeNavigationSession?> activeMazeNavigation();
  Future<MazeNavigationSession?> latestMazeNavigation();
  Future<MazeNavigationSession> startMazeNavigation({
    required int seed,
    required MazeNavigationTier tier,
  });
  Future<MazeNavigationSession> saveMazeNavigation(
    MazeNavigationSession previous,
    String action, {
    required int activeMs,
  });
  Future<MazeNavigationSession> saveMazeNavigationTime(
    MazeNavigationSession previous,
    int activeMs,
  );
  Future<void> discardMazeNavigation(MazeNavigationSession session);
}

final class MazeNavigationConflict implements Exception {
  const MazeNavigationConflict();
}

final class MazeNavigationSession
    implements
        OrderedReferenceSession<MazeNavigationSession>,
        RoundCheckpoint<MazeNavigationRun> {
  MazeNavigationSession({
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
        seed > MazeNavigationDeck.maxSeed ||
        actions.length > maxActions(tier) ||
        activeMs < 0 ||
        activeMs > ActiveTrainingClock.maxMilliseconds ||
        (completion != null &&
            (completion < 0 || completion > 253402300799999)) ||
        replay().complete != (completion != null)) {
      throw const FormatException('Invalid Maze Navigation checkpoint.');
    }
  }

  /// Each maze allows its step limit and an advance.
  static int maxActions(MazeNavigationTier tier) =>
      tier.rounds *
          (MazeNavigationRun.stepAllowance * tier.size * tier.size + 1) -
      1;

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

  factory MazeNavigationSession.decode(Map<String, dynamic> row) {
    final id = row['id'];
    final seed = row['seed'];
    final tier = MazeNavigationTier.values
        .where((tier) => tier.name == row['tier'])
        .firstOrNull;
    final actions = row['actions'];
    final time = row['activeMs'];
    final completion = row['completedMs'];
    if (row.length != _fields.length ||
        !_fields.every(row.containsKey) ||
        row['game'] != MazeNavigationDeck.gameId ||
        row['generatorVersion'] != MazeNavigationDeck.generatorVersion ||
        row['scoreVersion'] != MazeNavigationRun.scoreVersion ||
        id is! String ||
        seed is! int ||
        tier == null ||
        actions is! String ||
        row['revision'] is! int ||
        row['revision'] != actions.length ||
        time is! int ||
        (completion != null && completion is! int)) {
      throw const FormatException('Unsupported Maze Navigation checkpoint.');
    }
    return MazeNavigationSession(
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
  final MazeNavigationTier tier;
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
  MazeNavigationRun replay() {
    final run = MazeNavigationRun(MazeNavigationDeck(seed: seed, tier: tier));
    for (var index = 0; index < actions.length; index++) {
      if (!run.apply(actions[index])) {
        throw const FormatException('Invalid Maze Navigation action history.');
      }
    }
    return run;
  }

  MazeNavigationSession advance(String action, int at, int measuredMs) {
    final run = replay();
    if (!run.apply(action)) throw const MazeNavigationConflict();
    return MazeNavigationSession(
      id: id,
      seed: seed,
      tier: tier,
      actions: actions + action,
      activeMs: _checkedTime(measuredMs),
      completedMs: run.complete ? at : null,
    );
  }

  MazeNavigationSession withActiveTime(int measuredMs) => MazeNavigationSession(
    id: id,
    seed: seed,
    tier: tier,
    actions: actions,
    activeMs: _checkedTime(measuredMs),
  );

  int _checkedTime(int measuredMs) {
    if (completedMs != null || measuredMs < activeMs) {
      throw const MazeNavigationConflict();
    }
    return measuredMs;
  }

  @override
  bool isPrefixOf(MazeNavigationSession other) =>
      id == other.id &&
      seed == other.seed &&
      tier == other.tier &&
      other.actions.startsWith(actions);

  @override
  Map<String, Object?> toRow() => {
    'game': MazeNavigationDeck.gameId,
    'id': id,
    'seed': seed,
    'tier': tier.name,
    'actions': actions,
    'revision': revision,
    'generatorVersion': MazeNavigationDeck.generatorVersion,
    'scoreVersion': MazeNavigationRun.scoreVersion,
    'completedMs': completedMs,
    'activeMs': activeMs,
  };
}
