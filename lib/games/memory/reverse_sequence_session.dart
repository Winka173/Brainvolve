import '../framework/active_training_clock.dart';
import '../framework/choice_run.dart';
import '../framework/reference_session.dart';
import 'reverse_sequence_rules.dart';

abstract interface class ReverseSequenceStore {
  Future<ReverseSequenceSession?> activeReverseSequence();
  Future<ReverseSequenceSession?> latestReverseSequence();
  Future<ReverseSequenceSession> startReverseSequence({
    required int seed,
    required ReverseSequenceTier tier,
  });
  Future<ReverseSequenceSession> saveReverseSequence(
    ReverseSequenceSession previous,
    String action, {
    required int activeMs,
  });
  Future<ReverseSequenceSession> saveReverseSequenceTime(
    ReverseSequenceSession previous,
    int activeMs,
  );
  Future<void> discardReverseSequence(ReverseSequenceSession session);
}

final class ReverseSequenceConflict implements Exception {
  const ReverseSequenceConflict();
}

final class ReverseSequenceSession
    implements
        OrderedReferenceSession<ReverseSequenceSession>,
        RoundCheckpoint<ReverseSequenceRun> {
  ReverseSequenceSession({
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
        seed > ReverseSequenceDeck.maxSeed ||
        actions.length > maxActions ||
        activeMs < 0 ||
        activeMs > ActiveTrainingClock.maxMilliseconds ||
        (completion != null &&
            (completion < 0 || completion > 253402300799999)) ||
        replay().complete != (completion != null)) {
      throw const FormatException('Invalid Reverse Sequence checkpoint.');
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

  factory ReverseSequenceSession.decode(Map<String, dynamic> row) {
    final id = row['id'];
    final seed = row['seed'];
    final tier = ReverseSequenceTier.values
        .where((tier) => tier.name == row['tier'])
        .firstOrNull;
    final actions = row['actions'];
    final time = row['activeMs'];
    final completion = row['completedMs'];
    if (row.length != _fields.length ||
        !_fields.every(row.containsKey) ||
        row['game'] != ReverseSequenceDeck.gameId ||
        row['generatorVersion'] != ReverseSequenceDeck.generatorVersion ||
        row['scoreVersion'] != ReverseSequenceRun.scoreVersion ||
        id is! String ||
        seed is! int ||
        tier == null ||
        actions is! String ||
        row['revision'] is! int ||
        row['revision'] != actions.length ||
        time is! int ||
        (completion != null && completion is! int)) {
      throw const FormatException('Unsupported Reverse Sequence checkpoint.');
    }
    return ReverseSequenceSession(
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
  final ReverseSequenceTier tier;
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
  ReverseSequenceRun replay() {
    final run = ReverseSequenceRun(ReverseSequenceDeck(seed: seed, tier: tier));
    for (var index = 0; index < actions.length; index++) {
      if (!run.apply(actions[index])) {
        throw const FormatException('Invalid Reverse Sequence action history.');
      }
    }
    return run;
  }

  ReverseSequenceSession advance(String action, int at, int measuredMs) {
    final run = replay();
    if (!canEdit || !run.apply(action)) throw const ReverseSequenceConflict();
    return ReverseSequenceSession(
      id: id,
      seed: seed,
      tier: tier,
      actions: actions + action,
      activeMs: _checkedTime(measuredMs),
      completedMs: run.complete ? at : null,
    );
  }

  ReverseSequenceSession withActiveTime(int measuredMs) =>
      ReverseSequenceSession(
        id: id,
        seed: seed,
        tier: tier,
        actions: actions,
        activeMs: _checkedTime(measuredMs),
      );

  int _checkedTime(int measuredMs) {
    if (completedMs != null || measuredMs < activeMs) {
      throw const ReverseSequenceConflict();
    }
    return measuredMs;
  }

  @override
  bool isPrefixOf(ReverseSequenceSession other) =>
      id == other.id &&
      seed == other.seed &&
      tier == other.tier &&
      other.actions.startsWith(actions);

  @override
  Map<String, Object?> toRow() => {
    'game': ReverseSequenceDeck.gameId,
    'id': id,
    'seed': seed,
    'tier': tier.name,
    'actions': actions,
    'revision': revision,
    'generatorVersion': ReverseSequenceDeck.generatorVersion,
    'scoreVersion': ReverseSequenceRun.scoreVersion,
    'completedMs': completedMs,
    'activeMs': activeMs,
  };
}
