import '../framework/active_training_clock.dart';
import '../framework/choice_run.dart';
import '../framework/reference_session.dart';
import 'shape_sequence_rules.dart';

abstract interface class ShapeSequenceStore {
  Future<ShapeSequenceSession?> activeShapeSequence();
  Future<ShapeSequenceSession?> latestShapeSequence();
  Future<ShapeSequenceSession> startShapeSequence({
    required int seed,
    required ShapeSequenceTier tier,
  });
  Future<ShapeSequenceSession> saveShapeSequence(
    ShapeSequenceSession previous,
    String action, {
    required int activeMs,
  });
  Future<ShapeSequenceSession> saveShapeSequenceTime(
    ShapeSequenceSession previous,
    int activeMs,
  );
  Future<void> discardShapeSequence(ShapeSequenceSession session);
}

final class ShapeSequenceConflict implements Exception {
  const ShapeSequenceConflict();
}

final class ShapeSequenceSession
    implements
        OrderedReferenceSession<ShapeSequenceSession>,
        RoundCheckpoint<ShapeSequenceRun> {
  ShapeSequenceSession({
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
        seed > ShapeSequenceDeck.maxSeed ||
        actions.length > 2 * tier.rounds - 1 ||
        activeMs < 0 ||
        activeMs > ActiveTrainingClock.maxMilliseconds ||
        (completion != null &&
            (completion < 0 || completion > 253402300799999)) ||
        replay().complete != (completion != null)) {
      throw const FormatException('Invalid Shape Sequence checkpoint.');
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

  factory ShapeSequenceSession.decode(Map<String, dynamic> row) {
    final id = row['id'];
    final seed = row['seed'];
    final tier = ShapeSequenceTier.values
        .where((tier) => tier.name == row['tier'])
        .firstOrNull;
    final actions = row['actions'];
    final time = row['activeMs'];
    final completion = row['completedMs'];
    if (row.length != _fields.length ||
        !_fields.every(row.containsKey) ||
        row['game'] != ShapeSequenceDeck.gameId ||
        row['generatorVersion'] != ShapeSequenceDeck.generatorVersion ||
        row['scoreVersion'] != ShapeSequenceRun.scoreVersion ||
        id is! String ||
        seed is! int ||
        tier == null ||
        actions is! String ||
        row['revision'] is! int ||
        row['revision'] != actions.length ||
        time is! int ||
        (completion != null && completion is! int)) {
      throw const FormatException('Unsupported Shape Sequence checkpoint.');
    }
    return ShapeSequenceSession(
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
  final ShapeSequenceTier tier;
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
  ShapeSequenceRun replay() {
    final run = ShapeSequenceRun(ShapeSequenceDeck(seed: seed, tier: tier));
    for (var index = 0; index < actions.length; index++) {
      if (!run.apply(actions[index])) {
        throw const FormatException('Invalid Shape Sequence action history.');
      }
    }
    return run;
  }

  ShapeSequenceSession advance(String action, int at, int measuredMs) {
    final run = replay();
    if (!run.apply(action)) throw const ShapeSequenceConflict();
    return ShapeSequenceSession(
      id: id,
      seed: seed,
      tier: tier,
      actions: actions + action,
      activeMs: _checkedTime(measuredMs),
      completedMs: run.complete ? at : null,
    );
  }

  ShapeSequenceSession withActiveTime(int measuredMs) => ShapeSequenceSession(
    id: id,
    seed: seed,
    tier: tier,
    actions: actions,
    activeMs: _checkedTime(measuredMs),
  );

  int _checkedTime(int measuredMs) {
    if (completedMs != null || measuredMs < activeMs) {
      throw const ShapeSequenceConflict();
    }
    return measuredMs;
  }

  @override
  bool isPrefixOf(ShapeSequenceSession other) =>
      id == other.id &&
      seed == other.seed &&
      tier == other.tier &&
      other.actions.startsWith(actions);

  @override
  Map<String, Object?> toRow() => {
    'game': ShapeSequenceDeck.gameId,
    'id': id,
    'seed': seed,
    'tier': tier.name,
    'actions': actions,
    'revision': revision,
    'generatorVersion': ShapeSequenceDeck.generatorVersion,
    'scoreVersion': ShapeSequenceRun.scoreVersion,
    'completedMs': completedMs,
    'activeMs': activeMs,
  };
}
