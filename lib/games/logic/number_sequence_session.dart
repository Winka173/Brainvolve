import '../framework/active_training_clock.dart';
import '../framework/choice_run.dart';
import '../framework/reference_session.dart';
import 'number_sequence_rules.dart';

abstract interface class NumberSequenceStore {
  Future<NumberSequenceSession?> activeNumberSequence();
  Future<NumberSequenceSession?> latestNumberSequence();
  Future<NumberSequenceSession> startNumberSequence({
    required int seed,
    required NumberSequenceTier tier,
  });
  Future<NumberSequenceSession> saveNumberSequence(
    NumberSequenceSession previous,
    String action, {
    required int activeMs,
  });
  Future<NumberSequenceSession> saveNumberSequenceTime(
    NumberSequenceSession previous,
    int activeMs,
  );
  Future<void> discardNumberSequence(NumberSequenceSession session);
}

final class NumberSequenceConflict implements Exception {
  const NumberSequenceConflict();
}

final class NumberSequenceSession
    implements
        OrderedReferenceSession<NumberSequenceSession>,
        RoundCheckpoint<NumberSequenceRun> {
  NumberSequenceSession({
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
        seed > NumberSequenceDeck.maxSeed ||
        actions.length > 2 * tier.rounds - 1 ||
        activeMs < 0 ||
        activeMs > ActiveTrainingClock.maxMilliseconds ||
        (completion != null &&
            (completion < 0 || completion > 253402300799999)) ||
        replay().complete != (completion != null)) {
      throw const FormatException('Invalid Number Sequence checkpoint.');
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

  factory NumberSequenceSession.decode(Map<String, dynamic> row) {
    final id = row['id'];
    final seed = row['seed'];
    final tier = NumberSequenceTier.values
        .where((tier) => tier.name == row['tier'])
        .firstOrNull;
    final actions = row['actions'];
    final time = row['activeMs'];
    final completion = row['completedMs'];
    if (row.length != _fields.length ||
        !_fields.every(row.containsKey) ||
        row['game'] != NumberSequenceDeck.gameId ||
        row['generatorVersion'] != NumberSequenceDeck.generatorVersion ||
        row['scoreVersion'] != NumberSequenceRun.scoreVersion ||
        id is! String ||
        seed is! int ||
        tier == null ||
        actions is! String ||
        row['revision'] is! int ||
        row['revision'] != actions.length ||
        time is! int ||
        (completion != null && completion is! int)) {
      throw const FormatException('Unsupported Number Sequence checkpoint.');
    }
    return NumberSequenceSession(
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
  final NumberSequenceTier tier;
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
  NumberSequenceRun replay() {
    final run = NumberSequenceRun(NumberSequenceDeck(seed: seed, tier: tier));
    for (var index = 0; index < actions.length; index++) {
      if (!run.apply(actions[index])) {
        throw const FormatException('Invalid Number Sequence action history.');
      }
    }
    return run;
  }

  NumberSequenceSession advance(String action, int at, int measuredMs) {
    final run = replay();
    if (!run.apply(action)) throw const NumberSequenceConflict();
    return NumberSequenceSession(
      id: id,
      seed: seed,
      tier: tier,
      actions: actions + action,
      activeMs: _checkedTime(measuredMs),
      completedMs: run.complete ? at : null,
    );
  }

  NumberSequenceSession withActiveTime(int measuredMs) => NumberSequenceSession(
    id: id,
    seed: seed,
    tier: tier,
    actions: actions,
    activeMs: _checkedTime(measuredMs),
  );

  int _checkedTime(int measuredMs) {
    if (completedMs != null || measuredMs < activeMs) {
      throw const NumberSequenceConflict();
    }
    return measuredMs;
  }

  @override
  bool isPrefixOf(NumberSequenceSession other) =>
      id == other.id &&
      seed == other.seed &&
      tier == other.tier &&
      other.actions.startsWith(actions);

  @override
  Map<String, Object?> toRow() => {
    'game': NumberSequenceDeck.gameId,
    'id': id,
    'seed': seed,
    'tier': tier.name,
    'actions': actions,
    'revision': revision,
    'generatorVersion': NumberSequenceDeck.generatorVersion,
    'scoreVersion': NumberSequenceRun.scoreVersion,
    'completedMs': completedMs,
    'activeMs': activeMs,
  };
}
