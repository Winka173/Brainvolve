import '../framework/active_training_clock.dart';
import '../framework/choice_run.dart';
import '../framework/reference_session.dart';
import 'word_categories_rules.dart';

abstract interface class WordCategoriesStore {
  Future<WordCategoriesSession?> activeWordCategories();
  Future<WordCategoriesSession?> latestWordCategories();
  Future<WordCategoriesSession> startWordCategories({
    required int seed,
    required WordCategoriesTier tier,
  });
  Future<WordCategoriesSession> saveWordCategories(
    WordCategoriesSession previous,
    String action, {
    required int activeMs,
  });
  Future<WordCategoriesSession> saveWordCategoriesTime(
    WordCategoriesSession previous,
    int activeMs,
  );
  Future<void> discardWordCategories(WordCategoriesSession session);
}

final class WordCategoriesConflict implements Exception {
  const WordCategoriesConflict();
}

final class WordCategoriesSession
    implements
        OrderedReferenceSession<WordCategoriesSession>,
        RoundCheckpoint<WordCategoriesRun> {
  WordCategoriesSession({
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
        seed > WordCategoriesDeck.maxSeed ||
        actions.length > 2 * tier.rounds ||
        activeMs < 0 ||
        activeMs > ActiveTrainingClock.maxMilliseconds ||
        (completion != null &&
            (completion < 0 || completion > 253402300799999)) ||
        replay().complete != (completion != null)) {
      throw const FormatException('Invalid Word Categories checkpoint.');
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

  factory WordCategoriesSession.decode(Map<String, dynamic> row) {
    final id = row['id'];
    final seed = row['seed'];
    final tier = WordCategoriesTier.values
        .where((tier) => tier.name == row['tier'])
        .firstOrNull;
    final actions = row['actions'];
    final time = row['activeMs'];
    final completion = row['completedMs'];
    if (row.length != _fields.length ||
        !_fields.every(row.containsKey) ||
        row['game'] != WordCategoriesDeck.gameId ||
        row['generatorVersion'] != WordCategoriesDeck.generatorVersion ||
        row['scoreVersion'] != WordCategoriesRun.scoreVersion ||
        id is! String ||
        seed is! int ||
        tier == null ||
        actions is! String ||
        row['revision'] is! int ||
        row['revision'] != actions.length ||
        time is! int ||
        (completion != null && completion is! int)) {
      throw const FormatException('Unsupported Word Categories checkpoint.');
    }
    return WordCategoriesSession(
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
  final WordCategoriesTier tier;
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
  WordCategoriesRun replay() {
    final run = WordCategoriesRun(WordCategoriesDeck(seed: seed, tier: tier));
    for (var index = 0; index < actions.length; index++) {
      if (!run.apply(actions[index])) {
        throw const FormatException('Invalid Word Categories action history.');
      }
    }
    return run;
  }

  WordCategoriesSession advance(String action, int at, int measuredMs) {
    final run = replay();
    if (!run.apply(action)) throw const WordCategoriesConflict();
    return WordCategoriesSession(
      id: id,
      seed: seed,
      tier: tier,
      actions: actions + action,
      activeMs: _checkedTime(measuredMs),
      completedMs: run.complete ? at : null,
    );
  }

  WordCategoriesSession withActiveTime(int measuredMs) => WordCategoriesSession(
    id: id,
    seed: seed,
    tier: tier,
    actions: actions,
    activeMs: _checkedTime(measuredMs),
  );

  int _checkedTime(int measuredMs) {
    if (completedMs != null || measuredMs < activeMs) {
      throw const WordCategoriesConflict();
    }
    return measuredMs;
  }

  @override
  bool isPrefixOf(WordCategoriesSession other) =>
      id == other.id &&
      seed == other.seed &&
      tier == other.tier &&
      other.actions.startsWith(actions);

  @override
  Map<String, Object?> toRow() => {
    'game': WordCategoriesDeck.gameId,
    'id': id,
    'seed': seed,
    'tier': tier.name,
    'actions': actions,
    'revision': revision,
    'generatorVersion': WordCategoriesDeck.generatorVersion,
    'scoreVersion': WordCategoriesRun.scoreVersion,
    'completedMs': completedMs,
    'activeMs': activeMs,
  };
}
