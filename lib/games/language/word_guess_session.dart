import '../framework/active_training_clock.dart';
import '../framework/choice_run.dart';
import '../framework/reference_session.dart';
import 'word_guess_rules.dart';
import 'word_builder_rules.dart';

abstract interface class WordGuessStore {
  Future<WordGuessSession?> activeWordGuess();
  Future<WordGuessSession?> latestWordGuess();
  Future<WordGuessSession> startWordGuess({
    required int seed,
    required WordGuessTier tier,
    required WordLanguage language,
  });
  Future<WordGuessSession> saveWordGuess(
    WordGuessSession previous,
    String action, {
    required int activeMs,
  });
  Future<WordGuessSession> saveWordGuessTime(
    WordGuessSession previous,
    int activeMs,
  );
  Future<void> discardWordGuess(WordGuessSession session);
}

final class WordGuessConflict implements Exception {
  const WordGuessConflict();
}

final class WordGuessSession
    implements
        OrderedReferenceSession<WordGuessSession>,
        RoundCheckpoint<WordGuessRun> {
  WordGuessSession({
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
        seed > WordGuessDeck.maxSeed ||
        actions.length > maxActions ||
        activeMs < 0 ||
        activeMs > ActiveTrainingClock.maxMilliseconds ||
        (completion != null &&
            (completion < 0 || completion > 253402300799999)) ||
        replay().complete != (completion != null)) {
      throw const FormatException('Invalid Word Guess checkpoint.');
    }
  }

  // Three words of six five-letter guesses need about 110 actions; this
  // leaves generous room for corrections while keeping snapshots small.
  static const maxActions = 900;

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

  factory WordGuessSession.decode(Map<String, dynamic> row) {
    final id = row['id'];
    final seed = row['seed'];
    final tier = WordGuessTier.values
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
        row['game'] != WordGuessDeck.gameId ||
        row['generatorVersion'] != WordGuessDeck.generatorVersion ||
        row['scoreVersion'] != WordGuessRun.scoreVersion ||
        id is! String ||
        seed is! int ||
        tier == null ||
        language == null ||
        actions is! String ||
        row['revision'] is! int ||
        row['revision'] != actions.length ||
        time is! int ||
        (completion != null && completion is! int)) {
      throw const FormatException('Unsupported Word Guess checkpoint.');
    }
    return WordGuessSession(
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
  final WordGuessTier tier;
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
  WordGuessRun replay() {
    final run = WordGuessRun(
      WordGuessDeck(seed: seed, tier: tier, language: language),
      tier.guesses,
    );
    for (var index = 0; index < actions.length; index++) {
      if (!run.apply(actions[index])) {
        throw const FormatException('Invalid Word Guess action history.');
      }
    }
    return run;
  }

  WordGuessSession advance(String action, int at, int measuredMs) {
    final run = replay();
    if (!canEdit || !run.apply(action)) throw const WordGuessConflict();
    return WordGuessSession(
      id: id,
      seed: seed,
      tier: tier,
      language: language,
      actions: actions + action,
      activeMs: _checkedTime(measuredMs),
      completedMs: run.complete ? at : null,
    );
  }

  WordGuessSession withActiveTime(int measuredMs) => WordGuessSession(
    id: id,
    seed: seed,
    tier: tier,
    language: language,
    actions: actions,
    activeMs: _checkedTime(measuredMs),
  );

  int _checkedTime(int measuredMs) {
    if (completedMs != null || measuredMs < activeMs) {
      throw const WordGuessConflict();
    }
    return measuredMs;
  }

  @override
  bool isPrefixOf(WordGuessSession other) =>
      id == other.id &&
      seed == other.seed &&
      tier == other.tier &&
      language == other.language &&
      other.actions.startsWith(actions);

  @override
  Map<String, Object?> toRow() => {
    'game': WordGuessDeck.gameId,
    'id': id,
    'seed': seed,
    'tier': tier.name,
    'language': language.name,
    'actions': actions,
    'revision': revision,
    'generatorVersion': WordGuessDeck.generatorVersion,
    'scoreVersion': WordGuessRun.scoreVersion,
    'completedMs': completedMs,
    'activeMs': activeMs,
  };
}
