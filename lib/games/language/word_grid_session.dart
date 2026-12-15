import '../framework/active_training_clock.dart';
import '../framework/choice_run.dart';
import '../framework/reference_session.dart';
import 'word_grid_rules.dart';
import 'word_builder_rules.dart';

abstract interface class WordGridStore {
  Future<WordGridSession?> activeWordGrid();
  Future<WordGridSession?> latestWordGrid();
  Future<WordGridSession> startWordGrid({
    required int seed,
    required WordGridTier tier,
    required WordLanguage language,
  });
  Future<WordGridSession> saveWordGrid(
    WordGridSession previous,
    String action, {
    required int activeMs,
  });
  Future<WordGridSession> saveWordGridTime(
    WordGridSession previous,
    int activeMs,
  );
  Future<void> discardWordGrid(WordGridSession session);
}

final class WordGridConflict implements Exception {
  const WordGridConflict();
}

final class WordGridSession
    implements
        OrderedReferenceSession<WordGridSession>,
        RoundCheckpoint<WordGridRun> {
  WordGridSession({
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
        seed > WordGridDeck.maxSeed ||
        actions.length > maxActions ||
        activeMs < 0 ||
        activeMs > ActiveTrainingClock.maxMilliseconds ||
        (completion != null &&
            (completion < 0 || completion > 253402300799999)) ||
        replay().complete != (completion != null)) {
      throw const FormatException('Invalid Word Grid checkpoint.');
    }
  }

  // Three boards of up to 30 traces of 25 cells stay far below this.
  static const maxActions = 2400;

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

  factory WordGridSession.decode(Map<String, dynamic> row) {
    final id = row['id'];
    final seed = row['seed'];
    final tier = WordGridTier.values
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
        row['game'] != WordGridDeck.gameId ||
        row['generatorVersion'] != WordGridDeck.generatorVersion ||
        row['scoreVersion'] != WordGridRun.scoreVersion ||
        id is! String ||
        seed is! int ||
        tier == null ||
        language == null ||
        actions is! String ||
        row['revision'] is! int ||
        row['revision'] != actions.length ||
        time is! int ||
        (completion != null && completion is! int)) {
      throw const FormatException('Unsupported Word Grid checkpoint.');
    }
    return WordGridSession(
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
  final WordGridTier tier;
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
  WordGridRun replay() {
    final run = WordGridRun(
      WordGridDeck(seed: seed, tier: tier, language: language),
      tier,
    );
    for (var index = 0; index < actions.length; index++) {
      if (!run.apply(actions[index])) {
        throw const FormatException('Invalid Word Grid action history.');
      }
    }
    return run;
  }

  WordGridSession advance(String action, int at, int measuredMs) {
    final run = replay();
    if (!canEdit || !run.apply(action)) throw const WordGridConflict();
    return WordGridSession(
      id: id,
      seed: seed,
      tier: tier,
      language: language,
      actions: actions + action,
      activeMs: _checkedTime(measuredMs),
      completedMs: run.complete ? at : null,
    );
  }

  WordGridSession withActiveTime(int measuredMs) => WordGridSession(
    id: id,
    seed: seed,
    tier: tier,
    language: language,
    actions: actions,
    activeMs: _checkedTime(measuredMs),
  );

  int _checkedTime(int measuredMs) {
    if (completedMs != null || measuredMs < activeMs) {
      throw const WordGridConflict();
    }
    return measuredMs;
  }

  @override
  bool isPrefixOf(WordGridSession other) =>
      id == other.id &&
      seed == other.seed &&
      tier == other.tier &&
      language == other.language &&
      other.actions.startsWith(actions);

  @override
  Map<String, Object?> toRow() => {
    'game': WordGridDeck.gameId,
    'id': id,
    'seed': seed,
    'tier': tier.name,
    'language': language.name,
    'actions': actions,
    'revision': revision,
    'generatorVersion': WordGridDeck.generatorVersion,
    'scoreVersion': WordGridRun.scoreVersion,
    'completedMs': completedMs,
    'activeMs': activeMs,
  };
}
