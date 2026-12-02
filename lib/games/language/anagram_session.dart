import '../framework/active_training_clock.dart';
import '../framework/choice_run.dart';
import '../framework/reference_session.dart';
import 'anagram_rules.dart';
import 'word_builder_rules.dart';

abstract interface class AnagramStore {
  Future<AnagramSession?> activeAnagram();
  Future<AnagramSession?> latestAnagram();
  Future<AnagramSession> startAnagram({
    required int seed,
    required AnagramTier tier,
    required WordLanguage language,
  });
  Future<AnagramSession> saveAnagram(
    AnagramSession previous,
    String action, {
    required int activeMs,
  });
  Future<AnagramSession> saveAnagramTime(AnagramSession previous, int activeMs);
  Future<void> discardAnagram(AnagramSession session);
}

final class AnagramConflict implements Exception {
  const AnagramConflict();
}

final class AnagramSession
    implements
        OrderedReferenceSession<AnagramSession>,
        RoundCheckpoint<AnagramRun> {
  AnagramSession({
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
        seed > AnagramDeck.maxSeed ||
        actions.length > maxActions ||
        activeMs < 0 ||
        activeMs > ActiveTrainingClock.maxMilliseconds ||
        (completion != null &&
            (completion < 0 || completion > 253402300799999)) ||
        replay().complete != (completion != null)) {
      throw const FormatException('Invalid Anagram checkpoint.');
    }
  }

  static const maxActions = 1024;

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

  factory AnagramSession.decode(Map<String, dynamic> row) {
    final id = row['id'];
    final seed = row['seed'];
    final tier = AnagramTier.values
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
        row['game'] != AnagramDeck.gameId ||
        row['generatorVersion'] != AnagramDeck.generatorVersion ||
        row['scoreVersion'] != AnagramRun.scoreVersion ||
        id is! String ||
        seed is! int ||
        tier == null ||
        language == null ||
        actions is! String ||
        row['revision'] is! int ||
        row['revision'] != actions.length ||
        time is! int ||
        (completion != null && completion is! int)) {
      throw const FormatException('Unsupported Anagram checkpoint.');
    }
    return AnagramSession(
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
  final AnagramTier tier;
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
  AnagramRun replay() {
    final run = AnagramRun(
      AnagramDeck(seed: seed, tier: tier, language: language),
    );
    for (var index = 0; index < actions.length; index++) {
      if (!run.apply(actions[index])) {
        throw const FormatException('Invalid Anagram action history.');
      }
    }
    return run;
  }

  AnagramSession advance(String action, int at, int measuredMs) {
    final run = replay();
    if (!canEdit || !run.apply(action)) throw const AnagramConflict();
    return AnagramSession(
      id: id,
      seed: seed,
      tier: tier,
      language: language,
      actions: actions + action,
      activeMs: _checkedTime(measuredMs),
      completedMs: run.complete ? at : null,
    );
  }

  AnagramSession withActiveTime(int measuredMs) => AnagramSession(
    id: id,
    seed: seed,
    tier: tier,
    language: language,
    actions: actions,
    activeMs: _checkedTime(measuredMs),
  );

  int _checkedTime(int measuredMs) {
    if (completedMs != null || measuredMs < activeMs) {
      throw const AnagramConflict();
    }
    return measuredMs;
  }

  @override
  bool isPrefixOf(AnagramSession other) =>
      id == other.id &&
      seed == other.seed &&
      tier == other.tier &&
      language == other.language &&
      other.actions.startsWith(actions);

  @override
  Map<String, Object?> toRow() => {
    'game': AnagramDeck.gameId,
    'id': id,
    'seed': seed,
    'tier': tier.name,
    'language': language.name,
    'actions': actions,
    'revision': revision,
    'generatorVersion': AnagramDeck.generatorVersion,
    'scoreVersion': AnagramRun.scoreVersion,
    'completedMs': completedMs,
    'activeMs': activeMs,
  };
}
