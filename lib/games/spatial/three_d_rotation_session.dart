import '../framework/active_training_clock.dart';
import '../framework/choice_run.dart';
import '../framework/reference_session.dart';
import 'three_d_rotation_rules.dart';

abstract interface class ThreeDRotationStore {
  Future<ThreeDRotationSession?> activeThreeDRotation();
  Future<ThreeDRotationSession?> latestThreeDRotation();
  Future<ThreeDRotationSession> startThreeDRotation({
    required int seed,
    required ThreeDRotationTier tier,
  });
  Future<ThreeDRotationSession> saveThreeDRotation(
    ThreeDRotationSession previous,
    String action, {
    required int activeMs,
  });
  Future<ThreeDRotationSession> saveThreeDRotationTime(
    ThreeDRotationSession previous,
    int activeMs,
  );
  Future<void> discardThreeDRotation(ThreeDRotationSession session);
}

final class ThreeDRotationConflict implements Exception {
  const ThreeDRotationConflict();
}

final class ThreeDRotationSession
    implements
        OrderedReferenceSession<ThreeDRotationSession>,
        RoundCheckpoint<ThreeDRotationRun> {
  ThreeDRotationSession({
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
        seed > ThreeDRotationDeck.maxSeed ||
        actions.length > 1024 ||
        activeMs < 0 ||
        activeMs > ActiveTrainingClock.maxMilliseconds ||
        (completion != null &&
            (completion < 0 || completion > 253402300799999)) ||
        replay().complete != (completion != null)) {
      throw const FormatException('Invalid 3D Rotation checkpoint.');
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

  factory ThreeDRotationSession.decode(Map<String, dynamic> row) {
    final id = row['id'];
    final seed = row['seed'];
    final tier = ThreeDRotationTier.values
        .where((tier) => tier.name == row['tier'])
        .firstOrNull;
    final actions = row['actions'];
    final time = row['activeMs'];
    final completion = row['completedMs'];
    if (row.length != _fields.length ||
        !_fields.every(row.containsKey) ||
        row['game'] != ThreeDRotationDeck.gameId ||
        row['generatorVersion'] != ThreeDRotationDeck.generatorVersion ||
        row['scoreVersion'] != ThreeDRotationRun.scoreVersion ||
        id is! String ||
        seed is! int ||
        tier == null ||
        actions is! String ||
        row['revision'] is! int ||
        row['revision'] != actions.length ||
        time is! int ||
        (completion != null && completion is! int)) {
      throw const FormatException('Unsupported 3D Rotation checkpoint.');
    }
    return ThreeDRotationSession(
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
  final ThreeDRotationTier tier;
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
  ThreeDRotationRun replay() {
    final run = ThreeDRotationRun(ThreeDRotationDeck(seed: seed, tier: tier));
    for (var index = 0; index < actions.length; index++) {
      if (!run.apply(actions[index])) {
        throw const FormatException('Invalid 3D Rotation action history.');
      }
    }
    return run;
  }

  ThreeDRotationSession advance(String action, int at, int measuredMs) {
    final run = replay();
    if (!run.apply(action)) throw const ThreeDRotationConflict();
    return ThreeDRotationSession(
      id: id,
      seed: seed,
      tier: tier,
      actions: actions + action,
      activeMs: _checkedTime(measuredMs),
      completedMs: run.complete ? at : null,
    );
  }

  ThreeDRotationSession withActiveTime(int measuredMs) => ThreeDRotationSession(
    id: id,
    seed: seed,
    tier: tier,
    actions: actions,
    activeMs: _checkedTime(measuredMs),
  );

  int _checkedTime(int measuredMs) {
    if (completedMs != null || measuredMs < activeMs) {
      throw const ThreeDRotationConflict();
    }
    return measuredMs;
  }

  @override
  bool isPrefixOf(ThreeDRotationSession other) =>
      id == other.id &&
      seed == other.seed &&
      tier == other.tier &&
      other.actions.startsWith(actions);

  @override
  Map<String, Object?> toRow() => {
    'game': ThreeDRotationDeck.gameId,
    'id': id,
    'seed': seed,
    'tier': tier.name,
    'actions': actions,
    'revision': revision,
    'generatorVersion': ThreeDRotationDeck.generatorVersion,
    'scoreVersion': ThreeDRotationRun.scoreVersion,
    'completedMs': completedMs,
    'activeMs': activeMs,
  };
}
