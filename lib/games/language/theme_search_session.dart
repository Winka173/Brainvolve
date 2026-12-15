import '../framework/active_training_clock.dart';
import '../framework/choice_run.dart';
import '../framework/reference_session.dart';
import 'theme_search_rules.dart';
import 'word_builder_rules.dart';

abstract interface class ThemeSearchStore {
  Future<ThemeSearchSession?> activeThemeSearch();
  Future<ThemeSearchSession?> latestThemeSearch();
  Future<ThemeSearchSession> startThemeSearch({
    required int seed,
    required ThemeSearchTier tier,
    required WordLanguage language,
  });
  Future<ThemeSearchSession> saveThemeSearch(
    ThemeSearchSession previous,
    String action, {
    required int activeMs,
  });
  Future<ThemeSearchSession> saveThemeSearchTime(
    ThemeSearchSession previous,
    int activeMs,
  );
  Future<void> discardThemeSearch(ThemeSearchSession session);
}

final class ThemeSearchConflict implements Exception {
  const ThemeSearchConflict();
}

final class ThemeSearchSession
    implements
        OrderedReferenceSession<ThemeSearchSession>,
        RoundCheckpoint<ThemeSearchRun> {
  ThemeSearchSession({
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
        seed > ThemeSearchDeck.maxSeed ||
        actions.length > maxActions ||
        activeMs < 0 ||
        activeMs > ActiveTrainingClock.maxMilliseconds ||
        (completion != null &&
            (completion < 0 || completion > 253402300799999)) ||
        replay().complete != (completion != null)) {
      throw const FormatException('Invalid Theme Search checkpoint.');
    }
  }

  // Up to 60 picks per board, a finish and an advance each.
  static const maxActions = 200;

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

  factory ThemeSearchSession.decode(Map<String, dynamic> row) {
    final id = row['id'];
    final seed = row['seed'];
    final tier = ThemeSearchTier.values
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
        row['game'] != ThemeSearchDeck.gameId ||
        row['generatorVersion'] != ThemeSearchDeck.generatorVersion ||
        row['scoreVersion'] != ThemeSearchRun.scoreVersion ||
        id is! String ||
        seed is! int ||
        tier == null ||
        language == null ||
        actions is! String ||
        row['revision'] is! int ||
        row['revision'] != actions.length ||
        time is! int ||
        (completion != null && completion is! int)) {
      throw const FormatException('Unsupported Theme Search checkpoint.');
    }
    return ThemeSearchSession(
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
  final ThemeSearchTier tier;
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
  ThemeSearchRun replay() {
    final run = ThemeSearchRun(
      ThemeSearchDeck(seed: seed, tier: tier, language: language),
    );
    for (var index = 0; index < actions.length; index++) {
      if (!run.apply(actions[index])) {
        throw const FormatException('Invalid Theme Search action history.');
      }
    }
    return run;
  }

  ThemeSearchSession advance(String action, int at, int measuredMs) {
    final run = replay();
    if (!canEdit || !run.apply(action)) throw const ThemeSearchConflict();
    return ThemeSearchSession(
      id: id,
      seed: seed,
      tier: tier,
      language: language,
      actions: actions + action,
      activeMs: _checkedTime(measuredMs),
      completedMs: run.complete ? at : null,
    );
  }

  ThemeSearchSession withActiveTime(int measuredMs) => ThemeSearchSession(
    id: id,
    seed: seed,
    tier: tier,
    language: language,
    actions: actions,
    activeMs: _checkedTime(measuredMs),
  );

  int _checkedTime(int measuredMs) {
    if (completedMs != null || measuredMs < activeMs) {
      throw const ThemeSearchConflict();
    }
    return measuredMs;
  }

  @override
  bool isPrefixOf(ThemeSearchSession other) =>
      id == other.id &&
      seed == other.seed &&
      tier == other.tier &&
      language == other.language &&
      other.actions.startsWith(actions);

  @override
  Map<String, Object?> toRow() => {
    'game': ThemeSearchDeck.gameId,
    'id': id,
    'seed': seed,
    'tier': tier.name,
    'language': language.name,
    'actions': actions,
    'revision': revision,
    'generatorVersion': ThemeSearchDeck.generatorVersion,
    'scoreVersion': ThemeSearchRun.scoreVersion,
    'completedMs': completedMs,
    'activeMs': activeMs,
  };
}
