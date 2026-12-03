import '../framework/active_training_clock.dart';
import '../framework/choice_run.dart';
import '../framework/reference_session.dart';
import 'perspective_match_rules.dart';

abstract interface class PerspectiveMatchStore {
  Future<PerspectiveMatchSession?> activePerspectiveMatch();
  Future<PerspectiveMatchSession?> latestPerspectiveMatch();
  Future<PerspectiveMatchSession> startPerspectiveMatch({
    required int seed,
    required PerspectiveMatchTier tier,
  });
  Future<PerspectiveMatchSession> savePerspectiveMatch(
    PerspectiveMatchSession previous,
    String action, {
    required int activeMs,
  });
  Future<PerspectiveMatchSession> savePerspectiveMatchTime(
    PerspectiveMatchSession previous,
    int activeMs,
  );
  Future<void> discardPerspectiveMatch(PerspectiveMatchSession session);
}

final class PerspectiveMatchConflict implements Exception {
  const PerspectiveMatchConflict();
}

final class PerspectiveMatchSession
    implements
        OrderedReferenceSession<PerspectiveMatchSession>,
        RoundCheckpoint<PerspectiveMatchRun> {
  PerspectiveMatchSession({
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
        seed > PerspectiveMatchDeck.maxSeed ||
        actions.length > 1024 ||
        activeMs < 0 ||
        activeMs > ActiveTrainingClock.maxMilliseconds ||
        (completion != null &&
            (completion < 0 || completion > 253402300799999)) ||
        replay().complete != (completion != null)) {
      throw const FormatException('Invalid Perspective Match checkpoint.');
    }
  }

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

  factory PerspectiveMatchSession.decode(Map<String, dynamic> row) {
    final id = row['id'];
    final seed = row['seed'];
    final tier = PerspectiveMatchTier.values
        .where((tier) => tier.name == row['tier'])
        .firstOrNull;
    final actions = row['actions'];
    final time = row['activeMs'];
    final completion = row['completedMs'];
    if (row.length != _fields.length ||
        !_fields.every(row.containsKey) ||
        row['game'] != PerspectiveMatchDeck.gameId ||
        row['generatorVersion'] != PerspectiveMatchDeck.generatorVersion ||
        row['scoreVersion'] != PerspectiveMatchRun.scoreVersion ||
        id is! String ||
        seed is! int ||
        tier == null ||
        actions is! String ||
        row['revision'] is! int ||
        row['revision'] != actions.length ||
        time is! int ||
        (completion != null && completion is! int)) {
      throw const FormatException('Unsupported Perspective Match checkpoint.');
    }
    return PerspectiveMatchSession(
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
  final PerspectiveMatchTier tier;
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
  PerspectiveMatchRun replay() {
    final run = PerspectiveMatchRun(
      PerspectiveMatchDeck(seed: seed, tier: tier),
    );
    for (var index = 0; index < actions.length; index++) {
      if (!run.apply(actions[index])) {
        throw const FormatException(
          'Invalid Perspective Match action history.',
        );
      }
    }
    return run;
  }

  PerspectiveMatchSession advance(String action, int at, int measuredMs) {
    final run = replay();
    if (!run.apply(action)) throw const PerspectiveMatchConflict();
    return PerspectiveMatchSession(
      id: id,
      seed: seed,
      tier: tier,
      actions: actions + action,
      activeMs: _checkedTime(measuredMs),
      completedMs: run.complete ? at : null,
    );
  }

  PerspectiveMatchSession withActiveTime(int measuredMs) =>
      PerspectiveMatchSession(
        id: id,
        seed: seed,
        tier: tier,
        actions: actions,
        activeMs: _checkedTime(measuredMs),
      );

  int _checkedTime(int measuredMs) {
    if (completedMs != null || measuredMs < activeMs) {
      throw const PerspectiveMatchConflict();
    }
    return measuredMs;
  }

  @override
  bool isPrefixOf(PerspectiveMatchSession other) =>
      id == other.id &&
      seed == other.seed &&
      tier == other.tier &&
      other.actions.startsWith(actions);

  @override
  Map<String, Object?> toRow() => {
    'game': PerspectiveMatchDeck.gameId,
    'id': id,
    'seed': seed,
    'tier': tier.name,
    'actions': actions,
    'revision': revision,
    'generatorVersion': PerspectiveMatchDeck.generatorVersion,
    'scoreVersion': PerspectiveMatchRun.scoreVersion,
    'completedMs': completedMs,
    'activeMs': activeMs,
  };
}
