import '../framework/active_training_clock.dart';
import '../framework/reference_session.dart';
import 'sequence_recall_rules.dart';

abstract interface class SequenceSessionStore {
  Future<SequenceSession?> activeSequence();
  Future<SequenceSession?> latestSequenceResult();
  Future<SequenceSession> startSequence({
    required int seed,
    required SequenceTier tier,
    required SequencePace pace,
  });
  Future<SequenceSession> saveSequence(
    SequenceSession previous,
    String action, {
    required int activeMs,
  });
  Future<SequenceSession> saveSequenceActiveTime(
    SequenceSession previous,
    int activeMs,
  );
  Future<void> discardSequence(SequenceSession session);
}

enum SequencePace { manual, automatic }

final class SequenceSessionConflict implements Exception {
  const SequenceSessionConflict();
}

final class SequenceSession
    implements
        OrderedReferenceSession<SequenceSession>,
        MeasuredReferenceSession {
  SequenceSession({
    required this.id,
    required this.seed,
    required this.tier,
    required this.pace,
    required this.history,
    required this.activeMs,
    this.completedMs,
  }) {
    final completion = completedMs;
    if (!_id.hasMatch(id) ||
        seed < 1 ||
        seed > SequenceDeck.maxSeed ||
        history.length > _maxActions ||
        activeMs < 0 ||
        activeMs > ActiveTrainingClock.maxMilliseconds ||
        (completion != null &&
            (completion < 0 || completion > 253402300799999)) ||
        (replay().phase == SequencePhase.complete) != (completion != null)) {
      throw const FormatException('Invalid Sequence Recall session.');
    }
  }

  static final _id = RegExp(r'^[0-9a-f]{32}$');
  static const _maxActions = 3600;
  static const _fields = {
    'game',
    'id',
    'seed',
    'tier',
    'pace',
    'history',
    'revision',
    'generatorVersion',
    'scoreVersion',
    'activeMs',
    'completedMs',
  };

  factory SequenceSession.decode(Map<String, dynamic> row) {
    final id = row['id'];
    final seed = row['seed'];
    final tier = SequenceTier.values
        .where((tier) => tier.name == row['tier'])
        .firstOrNull;
    final pace = SequencePace.values
        .where((pace) => pace.name == row['pace'])
        .firstOrNull;
    final history = row['history'];
    final time = row['activeMs'];
    final completion = row['completedMs'];
    if (row.length != _fields.length ||
        !_fields.every(row.containsKey) ||
        row['game'] != SequenceDeck.gameId ||
        row['generatorVersion'] != SequenceDeck.generatorVersion ||
        row['scoreVersion'] != SequenceRun.scoreVersion ||
        id is! String ||
        seed is! int ||
        tier == null ||
        pace == null ||
        history is! String ||
        row['revision'] is! int ||
        row['revision'] != history.length ||
        time is! int ||
        (completion != null && completion is! int)) {
      throw const FormatException('Unsupported Sequence Recall session.');
    }
    return SequenceSession(
      id: id,
      seed: seed,
      tier: tier,
      pace: pace,
      history: history,
      activeMs: time,
      completedMs: completion as int?,
    );
  }

  @override
  final String id;
  final int seed;
  final SequenceTier tier;
  final SequencePace pace;
  final String history;
  @override
  final int activeMs;
  @override
  final int? completedMs;
  @override
  int get revision => history.length;

  // At least 128 slots remain for all remaining required actions.
  bool get allowsUndo => revision < _maxActions - 128;

  SequenceRun replay() {
    final run = SequenceRun(SequenceDeck(seed: seed, tier: tier));
    for (var index = 0; index < history.length; index++) {
      final action = history[index];
      if ((action == SequenceRun.undo && index >= _maxActions - 128) ||
          !run.apply(action)) {
        throw const FormatException('Invalid Sequence Recall action history.');
      }
    }
    return run;
  }

  SequenceSession advance(String action, int at, int measuredMs) {
    final run = replay();
    if (action.length != 1 ||
        (action == SequenceRun.undo && !allowsUndo) ||
        !run.apply(action)) {
      throw const SequenceSessionConflict();
    }
    return SequenceSession(
      id: id,
      seed: seed,
      tier: tier,
      pace: pace,
      history: history + action,
      activeMs: _checkedTime(measuredMs),
      completedMs: run.phase == SequencePhase.complete ? at : null,
    );
  }

  SequenceSession withActiveTime(int measuredMs) => SequenceSession(
    id: id,
    seed: seed,
    tier: tier,
    pace: pace,
    history: history,
    activeMs: _checkedTime(measuredMs),
  );

  int _checkedTime(int measuredMs) {
    if (completedMs != null || measuredMs < activeMs) {
      throw const SequenceSessionConflict();
    }
    return measuredMs;
  }

  @override
  bool isPrefixOf(SequenceSession other) =>
      id == other.id &&
      seed == other.seed &&
      tier == other.tier &&
      pace == other.pace &&
      other.history.startsWith(history);

  @override
  Map<String, Object?> toRow() => {
    'game': SequenceDeck.gameId,
    'id': id,
    'seed': seed,
    'tier': tier.name,
    'pace': pace.name,
    'history': history,
    'revision': revision,
    'generatorVersion': SequenceDeck.generatorVersion,
    'scoreVersion': SequenceRun.scoreVersion,
    'completedMs': completedMs,
    'activeMs': activeMs,
  };
}
