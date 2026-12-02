import '../framework/active_training_clock.dart';
import '../framework/choice_run.dart';
import '../framework/reference_session.dart';
import '../language/word_builder_rules.dart';
import 'word_recall_rules.dart';

abstract interface class WordRecallStore {
  Future<WordRecallSession?> activeWordRecall();
  Future<WordRecallSession?> latestWordRecall();
  Future<WordRecallSession> startWordRecall({
    required int seed,
    required WordRecallTier tier,
    required WordLanguage language,
  });
  Future<WordRecallSession> saveWordRecall(
    WordRecallSession previous,
    String action, {
    required int activeMs,
  });
  Future<WordRecallSession> saveWordRecallTime(
    WordRecallSession previous,
    int activeMs,
  );
  Future<void> discardWordRecall(WordRecallSession session);
}

final class WordRecallConflict implements Exception {
  const WordRecallConflict();
}

final class WordRecallSession
    implements
        OrderedReferenceSession<WordRecallSession>,
        RoundCheckpoint<WordRecallRun> {
  WordRecallSession({
    required this.id,
    required this.seed,
    required this.tier,
    required this.language,
    required List<String> actions,
    required this.activeMs,
    this.completedMs,
  }) : actions = List.unmodifiable(actions) {
    final completion = completedMs;
    if (!_id.hasMatch(id) ||
        seed < 1 ||
        seed > WordRecallDeck.maxSeed ||
        actions.length > tier.rounds * (tier.words + 4) - 1 ||
        activeMs < 0 ||
        activeMs > ActiveTrainingClock.maxMilliseconds ||
        (completion != null &&
            (completion < 0 || completion > 253402300799999)) ||
        replay().complete != (completion != null)) {
      throw const FormatException('Invalid Word Recall checkpoint.');
    }
  }

  static final _id = RegExp(r'^[0-9a-f]{32}$');
  static const _fields = {
    'game',
    'id',
    'seed',
    'tier',
    'language',
    'actions',
    'revision',
    'generatorVersion',
    'scoreVersion',
    'activeMs',
    'completedMs',
  };

  factory WordRecallSession.decode(Map<String, dynamic> row) {
    final id = row['id'];
    final seed = row['seed'];
    final tier = WordRecallTier.values
        .where((tier) => tier.name == row['tier'])
        .firstOrNull;
    final language = WordLanguage.values
        .where((language) => language.name == row['language'])
        .firstOrNull;
    final actions = row['actions'];
    final time = row['activeMs'];
    final completion = row['completedMs'];
    if (row.length != _fields.length ||
        !_fields.every(row.containsKey) ||
        row['game'] != WordRecallDeck.gameId ||
        row['generatorVersion'] != WordRecallDeck.generatorVersion ||
        row['scoreVersion'] != WordRecallRun.scoreVersion ||
        id is! String ||
        seed is! int ||
        tier == null ||
        language == null ||
        actions is! List ||
        actions.length > tier.rounds * (tier.words + 4) - 1 ||
        actions.any((action) => action is! String || action.length > 32) ||
        row['revision'] is! int ||
        row['revision'] != actions.length ||
        time is! int ||
        (completion != null && completion is! int)) {
      throw const FormatException('Unsupported Word Recall checkpoint.');
    }
    return WordRecallSession(
      id: id,
      seed: seed,
      tier: tier,
      language: language,
      actions: actions.cast<String>(),
      activeMs: time,
      completedMs: completion as int?,
    );
  }

  @override
  final String id;
  @override
  final int seed;
  final WordRecallTier tier;
  final WordLanguage language;
  final List<String> actions;
  @override
  final int activeMs;
  @override
  final int? completedMs;
  @override
  int get tierIndex => tier.index;
  @override
  int get revision => actions.length;
  @override
  bool get canEdit => completedMs == null;

  @override
  WordRecallRun replay() {
    final run = WordRecallRun(
      WordRecallDeck(seed: seed, tier: tier, language: language),
    );
    for (final action in actions) {
      if (!run.apply(action)) {
        throw const FormatException('Invalid Word Recall action history.');
      }
    }
    return run;
  }

  WordRecallSession advance(String action, int at, int measuredMs) {
    final run = replay();
    if (!run.apply(action)) throw const WordRecallConflict();
    return WordRecallSession(
      id: id,
      seed: seed,
      tier: tier,
      language: language,
      actions: [...actions, action],
      activeMs: _checkedTime(measuredMs),
      completedMs: run.complete ? at : null,
    );
  }

  WordRecallSession withActiveTime(int measuredMs) => WordRecallSession(
    id: id,
    seed: seed,
    tier: tier,
    language: language,
    actions: actions,
    activeMs: _checkedTime(measuredMs),
  );

  int _checkedTime(int measuredMs) {
    if (!canEdit || measuredMs < activeMs) throw const WordRecallConflict();
    return measuredMs;
  }

  @override
  bool isPrefixOf(WordRecallSession other) =>
      id == other.id &&
      seed == other.seed &&
      tier == other.tier &&
      language == other.language &&
      revision <= other.revision &&
      actions.indexed.every((action) => other.actions[action.$1] == action.$2);

  @override
  Map<String, Object?> toRow() => {
    'game': WordRecallDeck.gameId,
    'id': id,
    'seed': seed,
    'tier': tier.name,
    'language': language.name,
    'actions': actions,
    'revision': revision,
    'generatorVersion': WordRecallDeck.generatorVersion,
    'scoreVersion': WordRecallRun.scoreVersion,
    'activeMs': activeMs,
    'completedMs': completedMs,
  };
}
