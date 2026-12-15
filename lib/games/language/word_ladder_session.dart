import '../framework/active_training_clock.dart';
import '../framework/choice_run.dart';
import '../framework/reference_session.dart';
import 'word_ladder_rules.dart';
import 'word_builder_rules.dart';

abstract interface class WordLadderStore {
  Future<WordLadderSession?> activeWordLadder();
  Future<WordLadderSession?> latestWordLadder();
  Future<WordLadderSession> startWordLadder({
    required int seed,
    required WordLadderTier tier,
    required WordLanguage language,
  });
  Future<WordLadderSession> saveWordLadder(
    WordLadderSession previous,
    String action, {
    required int activeMs,
  });
  Future<WordLadderSession> saveWordLadderTime(
    WordLadderSession previous,
    int activeMs,
  );
  Future<void> discardWordLadder(WordLadderSession session);
}

final class WordLadderConflict implements Exception {
  const WordLadderConflict();
}

final class WordLadderSession
    implements
        OrderedReferenceSession<WordLadderSession>,
        RoundCheckpoint<WordLadderRun> {
  WordLadderSession({
    required this.id,
    required this.seed,
    required this.tier,
    required this.language,
    required this.actions,
    required this.activeMs,
    this.completedMs,
  }) {
    final completion = completedMs;
    if (!_id.hasMatch(id) ||
        seed < 1 ||
        seed > WordLadderDeck.maxSeed ||
        actions.length > maxActions ||
        activeMs < 0 ||
        activeMs > ActiveTrainingClock.maxMilliseconds ||
        (completion != null &&
            (completion < 0 || completion > 253402300799999)) ||
        replay().complete != (completion != null)) {
      throw const FormatException('Invalid Word Ladder checkpoint.');
    }
  }

  // One pick per rung and one advance per ladder.
  static const maxActions = 20;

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

  factory WordLadderSession.decode(Map<String, dynamic> row) {
    final id = row['id'];
    final seed = row['seed'];
    final tier = WordLadderTier.values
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
        row['game'] != WordLadderDeck.gameId ||
        row['generatorVersion'] != WordLadderDeck.generatorVersion ||
        row['scoreVersion'] != WordLadderRun.scoreVersion ||
        id is! String ||
        seed is! int ||
        tier == null ||
        language == null ||
        actions is! String ||
        row['revision'] is! int ||
        row['revision'] != actions.length ||
        time is! int ||
        (completion != null && completion is! int)) {
      throw const FormatException('Unsupported Word Ladder checkpoint.');
    }
    return WordLadderSession(
      id: id,
      seed: seed,
      tier: tier,
      language: language,
      actions: actions,
      activeMs: time,
      completedMs: completion as int?,
    );
  }

  @override
  final String id;
  @override
  final int seed;
  final WordLadderTier tier;
  final WordLanguage language;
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
  WordLadderRun replay() {
    final run = WordLadderRun(
      WordLadderDeck(seed: seed, tier: tier, language: language),
    );
    for (var index = 0; index < actions.length; index++) {
      if (!run.apply(actions[index])) {
        throw const FormatException('Invalid Word Ladder action history.');
      }
    }
    return run;
  }

  WordLadderSession advance(String action, int at, int measuredMs) {
    final run = replay();
    if (!canEdit || !run.apply(action)) throw const WordLadderConflict();
    return WordLadderSession(
      id: id,
      seed: seed,
      tier: tier,
      language: language,
      actions: actions + action,
      activeMs: _checkedTime(measuredMs),
      completedMs: run.complete ? at : null,
    );
  }

  WordLadderSession withActiveTime(int measuredMs) => WordLadderSession(
    id: id,
    seed: seed,
    tier: tier,
    language: language,
    actions: actions,
    activeMs: _checkedTime(measuredMs),
  );

  int _checkedTime(int measuredMs) {
    if (completedMs != null || measuredMs < activeMs) {
      throw const WordLadderConflict();
    }
    return measuredMs;
  }

  @override
  bool isPrefixOf(WordLadderSession other) =>
      id == other.id &&
      seed == other.seed &&
      tier == other.tier &&
      language == other.language &&
      other.actions.startsWith(actions);

  @override
  Map<String, Object?> toRow() => {
    'game': WordLadderDeck.gameId,
    'id': id,
    'seed': seed,
    'tier': tier.name,
    'language': language.name,
    'actions': actions,
    'revision': revision,
    'generatorVersion': WordLadderDeck.generatorVersion,
    'scoreVersion': WordLadderRun.scoreVersion,
    'completedMs': completedMs,
    'activeMs': activeMs,
  };
}
