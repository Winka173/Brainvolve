import '../framework/active_training_clock.dart';
import '../framework/choice_run.dart';
import '../framework/reference_session.dart';
import 'vocabulary_recall_rules.dart';

abstract interface class VocabularyRecallStore {
  Future<VocabularyRecallSession?> activeVocabularyRecall();
  Future<VocabularyRecallSession?> latestVocabularyRecall();
  Future<VocabularyRecallSession> startVocabularyRecall({
    required int seed,
    required VocabularyRecallTier tier,
  });
  Future<VocabularyRecallSession> saveVocabularyRecall(
    VocabularyRecallSession previous,
    String action, {
    required int activeMs,
  });
  Future<VocabularyRecallSession> saveVocabularyRecallTime(
    VocabularyRecallSession previous,
    int activeMs,
  );
  Future<void> discardVocabularyRecall(VocabularyRecallSession session);
}

final class VocabularyRecallConflict implements Exception {
  const VocabularyRecallConflict();
}

final class VocabularyRecallSession
    implements
        OrderedReferenceSession<VocabularyRecallSession>,
        RoundCheckpoint<VocabularyRecallRun> {
  VocabularyRecallSession({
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
        seed > VocabularyRecallDeck.maxSeed ||
        actions.length > 2 * tier.rounds ||
        activeMs < 0 ||
        activeMs > ActiveTrainingClock.maxMilliseconds ||
        (completion != null &&
            (completion < 0 || completion > 253402300799999)) ||
        replay().complete != (completion != null)) {
      throw const FormatException('Invalid Vocabulary Recall checkpoint.');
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

  factory VocabularyRecallSession.decode(Map<String, dynamic> row) {
    final id = row['id'];
    final seed = row['seed'];
    final tier = VocabularyRecallTier.values
        .where((tier) => tier.name == row['tier'])
        .firstOrNull;
    final actions = row['actions'];
    final time = row['activeMs'];
    final completion = row['completedMs'];
    if (row.length != _fields.length ||
        !_fields.every(row.containsKey) ||
        row['game'] != VocabularyRecallDeck.gameId ||
        row['generatorVersion'] != VocabularyRecallDeck.generatorVersion ||
        row['scoreVersion'] != VocabularyRecallRun.scoreVersion ||
        id is! String ||
        seed is! int ||
        tier == null ||
        actions is! String ||
        row['revision'] is! int ||
        row['revision'] != actions.length ||
        time is! int ||
        (completion != null && completion is! int)) {
      throw const FormatException('Unsupported Vocabulary Recall checkpoint.');
    }
    return VocabularyRecallSession(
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
  final VocabularyRecallTier tier;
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
  VocabularyRecallRun replay() {
    final run = VocabularyRecallRun(
      VocabularyRecallDeck(seed: seed, tier: tier),
    );
    for (var index = 0; index < actions.length; index++) {
      if (!run.apply(actions[index])) {
        throw const FormatException(
          'Invalid Vocabulary Recall action history.',
        );
      }
    }
    return run;
  }

  VocabularyRecallSession advance(String action, int at, int measuredMs) {
    final run = replay();
    if (!run.apply(action)) throw const VocabularyRecallConflict();
    return VocabularyRecallSession(
      id: id,
      seed: seed,
      tier: tier,
      actions: actions + action,
      activeMs: _checkedTime(measuredMs),
      completedMs: run.complete ? at : null,
    );
  }

  VocabularyRecallSession withActiveTime(int measuredMs) =>
      VocabularyRecallSession(
        id: id,
        seed: seed,
        tier: tier,
        actions: actions,
        activeMs: _checkedTime(measuredMs),
      );

  int _checkedTime(int measuredMs) {
    if (completedMs != null || measuredMs < activeMs) {
      throw const VocabularyRecallConflict();
    }
    return measuredMs;
  }

  @override
  bool isPrefixOf(VocabularyRecallSession other) =>
      id == other.id &&
      seed == other.seed &&
      tier == other.tier &&
      other.actions.startsWith(actions);

  @override
  Map<String, Object?> toRow() => {
    'game': VocabularyRecallDeck.gameId,
    'id': id,
    'seed': seed,
    'tier': tier.name,
    'actions': actions,
    'revision': revision,
    'generatorVersion': VocabularyRecallDeck.generatorVersion,
    'scoreVersion': VocabularyRecallRun.scoreVersion,
    'completedMs': completedMs,
    'activeMs': activeMs,
  };
}
