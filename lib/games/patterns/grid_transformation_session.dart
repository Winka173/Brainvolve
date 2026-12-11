import '../framework/active_training_clock.dart';
import '../framework/choice_run.dart';
import '../framework/reference_session.dart';
import 'grid_transformation_rules.dart';

abstract interface class GridTransformationStore {
  Future<GridTransformationSession?> activeGridTransformation();
  Future<GridTransformationSession?> latestGridTransformation();
  Future<GridTransformationSession> startGridTransformation({
    required int seed,
    required GridTransformationTier tier,
  });
  Future<GridTransformationSession> saveGridTransformation(
    GridTransformationSession previous,
    String action, {
    required int activeMs,
  });
  Future<GridTransformationSession> saveGridTransformationTime(
    GridTransformationSession previous,
    int activeMs,
  );
  Future<void> discardGridTransformation(GridTransformationSession session);
}

final class GridTransformationConflict implements Exception {
  const GridTransformationConflict();
}

final class GridTransformationSession
    implements
        OrderedReferenceSession<GridTransformationSession>,
        RoundCheckpoint<GridTransformationRun> {
  GridTransformationSession({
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
        seed > GridTransformationDeck.maxSeed ||
        actions.length > 2 * tier.rounds - 1 ||
        activeMs < 0 ||
        activeMs > ActiveTrainingClock.maxMilliseconds ||
        (completion != null &&
            (completion < 0 || completion > 253402300799999)) ||
        replay().complete != (completion != null)) {
      throw const FormatException('Invalid Grid Transformation checkpoint.');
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

  factory GridTransformationSession.decode(Map<String, dynamic> row) {
    final id = row['id'];
    final seed = row['seed'];
    final tier = GridTransformationTier.values
        .where((tier) => tier.name == row['tier'])
        .firstOrNull;
    final actions = row['actions'];
    final time = row['activeMs'];
    final completion = row['completedMs'];
    if (row.length != _fields.length ||
        !_fields.every(row.containsKey) ||
        row['game'] != GridTransformationDeck.gameId ||
        row['generatorVersion'] != GridTransformationDeck.generatorVersion ||
        row['scoreVersion'] != GridTransformationRun.scoreVersion ||
        id is! String ||
        seed is! int ||
        tier == null ||
        actions is! String ||
        row['revision'] is! int ||
        row['revision'] != actions.length ||
        time is! int ||
        (completion != null && completion is! int)) {
      throw const FormatException(
        'Unsupported Grid Transformation checkpoint.',
      );
    }
    return GridTransformationSession(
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
  final GridTransformationTier tier;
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
  GridTransformationRun replay() {
    final run = GridTransformationRun(
      GridTransformationDeck(seed: seed, tier: tier),
    );
    for (var index = 0; index < actions.length; index++) {
      if (!run.apply(actions[index])) {
        throw const FormatException(
          'Invalid Grid Transformation action history.',
        );
      }
    }
    return run;
  }

  GridTransformationSession advance(String action, int at, int measuredMs) {
    final run = replay();
    if (!run.apply(action)) throw const GridTransformationConflict();
    return GridTransformationSession(
      id: id,
      seed: seed,
      tier: tier,
      actions: actions + action,
      activeMs: _checkedTime(measuredMs),
      completedMs: run.complete ? at : null,
    );
  }

  GridTransformationSession withActiveTime(int measuredMs) =>
      GridTransformationSession(
        id: id,
        seed: seed,
        tier: tier,
        actions: actions,
        activeMs: _checkedTime(measuredMs),
      );

  int _checkedTime(int measuredMs) {
    if (completedMs != null || measuredMs < activeMs) {
      throw const GridTransformationConflict();
    }
    return measuredMs;
  }

  @override
  bool isPrefixOf(GridTransformationSession other) =>
      id == other.id &&
      seed == other.seed &&
      tier == other.tier &&
      other.actions.startsWith(actions);

  @override
  Map<String, Object?> toRow() => {
    'game': GridTransformationDeck.gameId,
    'id': id,
    'seed': seed,
    'tier': tier.name,
    'actions': actions,
    'revision': revision,
    'generatorVersion': GridTransformationDeck.generatorVersion,
    'scoreVersion': GridTransformationRun.scoreVersion,
    'completedMs': completedMs,
    'activeMs': activeMs,
  };
}
