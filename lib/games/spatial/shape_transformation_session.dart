import '../framework/active_training_clock.dart';
import '../framework/choice_run.dart';
import '../framework/reference_session.dart';
import 'shape_transformation_rules.dart';

abstract interface class ShapeTransformationStore {
  Future<ShapeTransformationSession?> activeShapeTransformation();
  Future<ShapeTransformationSession?> latestShapeTransformation();
  Future<ShapeTransformationSession> startShapeTransformation({
    required int seed,
    required ShapeTransformationTier tier,
  });
  Future<ShapeTransformationSession> saveShapeTransformation(
    ShapeTransformationSession previous,
    String action, {
    required int activeMs,
  });
  Future<ShapeTransformationSession> saveShapeTransformationTime(
    ShapeTransformationSession previous,
    int activeMs,
  );
  Future<void> discardShapeTransformation(ShapeTransformationSession session);
}

final class ShapeTransformationConflict implements Exception {
  const ShapeTransformationConflict();
}

final class ShapeTransformationSession
    implements
        OrderedReferenceSession<ShapeTransformationSession>,
        RoundCheckpoint<ShapeTransformationRun> {
  ShapeTransformationSession({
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
        seed > ShapeTransformationDeck.maxSeed ||
        actions.length > 2 * tier.rounds - 1 ||
        activeMs < 0 ||
        activeMs > ActiveTrainingClock.maxMilliseconds ||
        (completion != null &&
            (completion < 0 || completion > 253402300799999)) ||
        replay().complete != (completion != null)) {
      throw const FormatException('Invalid Shape Transformation checkpoint.');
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

  factory ShapeTransformationSession.decode(Map<String, dynamic> row) {
    final id = row['id'];
    final seed = row['seed'];
    final tier = ShapeTransformationTier.values
        .where((tier) => tier.name == row['tier'])
        .firstOrNull;
    final actions = row['actions'];
    final time = row['activeMs'];
    final completion = row['completedMs'];
    if (row.length != _fields.length ||
        !_fields.every(row.containsKey) ||
        row['game'] != ShapeTransformationDeck.gameId ||
        row['generatorVersion'] != ShapeTransformationDeck.generatorVersion ||
        row['scoreVersion'] != ShapeTransformationRun.scoreVersion ||
        id is! String ||
        seed is! int ||
        tier == null ||
        actions is! String ||
        row['revision'] is! int ||
        row['revision'] != actions.length ||
        time is! int ||
        (completion != null && completion is! int)) {
      throw const FormatException(
        'Unsupported Shape Transformation checkpoint.',
      );
    }
    return ShapeTransformationSession(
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
  final ShapeTransformationTier tier;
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
  ShapeTransformationRun replay() {
    final run = ShapeTransformationRun(
      ShapeTransformationDeck(seed: seed, tier: tier),
    );
    for (var index = 0; index < actions.length; index++) {
      if (!run.apply(actions[index])) {
        throw const FormatException(
          'Invalid Shape Transformation action history.',
        );
      }
    }
    return run;
  }

  ShapeTransformationSession advance(String action, int at, int measuredMs) {
    final run = replay();
    if (!run.apply(action)) throw const ShapeTransformationConflict();
    return ShapeTransformationSession(
      id: id,
      seed: seed,
      tier: tier,
      actions: actions + action,
      activeMs: _checkedTime(measuredMs),
      completedMs: run.complete ? at : null,
    );
  }

  ShapeTransformationSession withActiveTime(int measuredMs) =>
      ShapeTransformationSession(
        id: id,
        seed: seed,
        tier: tier,
        actions: actions,
        activeMs: _checkedTime(measuredMs),
      );

  int _checkedTime(int measuredMs) {
    if (completedMs != null || measuredMs < activeMs) {
      throw const ShapeTransformationConflict();
    }
    return measuredMs;
  }

  @override
  bool isPrefixOf(ShapeTransformationSession other) =>
      id == other.id &&
      seed == other.seed &&
      tier == other.tier &&
      other.actions.startsWith(actions);

  @override
  Map<String, Object?> toRow() => {
    'game': ShapeTransformationDeck.gameId,
    'id': id,
    'seed': seed,
    'tier': tier.name,
    'actions': actions,
    'revision': revision,
    'generatorVersion': ShapeTransformationDeck.generatorVersion,
    'scoreVersion': ShapeTransformationRun.scoreVersion,
    'completedMs': completedMs,
    'activeMs': activeMs,
  };
}
