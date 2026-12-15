import '../framework/active_training_clock.dart';
import '../framework/choice_run.dart';
import '../framework/reference_session.dart';
import 'letter_hive_rules.dart';
import 'word_builder_rules.dart';

abstract interface class LetterHiveStore {
  Future<LetterHiveSession?> activeLetterHive();
  Future<LetterHiveSession?> latestLetterHive();
  Future<LetterHiveSession> startLetterHive({
    required int seed,
    required LetterHiveTier tier,
    required WordLanguage language,
  });
  Future<LetterHiveSession> saveLetterHive(
    LetterHiveSession previous,
    String action, {
    required int activeMs,
  });
  Future<LetterHiveSession> saveLetterHiveTime(
    LetterHiveSession previous,
    int activeMs,
  );
  Future<void> discardLetterHive(LetterHiveSession session);
}

final class LetterHiveConflict implements Exception {
  const LetterHiveConflict();
}

final class LetterHiveSession
    implements
        OrderedReferenceSession<LetterHiveSession>,
        RoundCheckpoint<LetterHiveRun> {
  LetterHiveSession({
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
        seed > LetterHiveDeck.maxSeed ||
        actions.length > maxActions ||
        activeMs < 0 ||
        activeMs > ActiveTrainingClock.maxMilliseconds ||
        (completion != null &&
            (completion < 0 || completion > 253402300799999)) ||
        replay().complete != (completion != null)) {
      throw const FormatException('Invalid Letter Hive checkpoint.');
    }
  }

  // Three hives of up to 40 tries of 12 letters stay below this.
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

  factory LetterHiveSession.decode(Map<String, dynamic> row) {
    final id = row['id'];
    final seed = row['seed'];
    final tier = LetterHiveTier.values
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
        row['game'] != LetterHiveDeck.gameId ||
        row['generatorVersion'] != LetterHiveDeck.generatorVersion ||
        row['scoreVersion'] != LetterHiveRun.scoreVersion ||
        id is! String ||
        seed is! int ||
        tier == null ||
        language == null ||
        actions is! String ||
        row['revision'] is! int ||
        row['revision'] != actions.length ||
        time is! int ||
        (completion != null && completion is! int)) {
      throw const FormatException('Unsupported Letter Hive checkpoint.');
    }
    return LetterHiveSession(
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
  final LetterHiveTier tier;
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
  LetterHiveRun replay() {
    final run = LetterHiveRun(
      LetterHiveDeck(seed: seed, tier: tier, language: language),
      tier,
    );
    for (var index = 0; index < actions.length; index++) {
      if (!run.apply(actions[index])) {
        throw const FormatException('Invalid Letter Hive action history.');
      }
    }
    return run;
  }

  LetterHiveSession advance(String action, int at, int measuredMs) {
    final run = replay();
    if (!canEdit || !run.apply(action)) throw const LetterHiveConflict();
    return LetterHiveSession(
      id: id,
      seed: seed,
      tier: tier,
      language: language,
      actions: actions + action,
      activeMs: _checkedTime(measuredMs),
      completedMs: run.complete ? at : null,
    );
  }

  LetterHiveSession withActiveTime(int measuredMs) => LetterHiveSession(
    id: id,
    seed: seed,
    tier: tier,
    language: language,
    actions: actions,
    activeMs: _checkedTime(measuredMs),
  );

  int _checkedTime(int measuredMs) {
    if (completedMs != null || measuredMs < activeMs) {
      throw const LetterHiveConflict();
    }
    return measuredMs;
  }

  @override
  bool isPrefixOf(LetterHiveSession other) =>
      id == other.id &&
      seed == other.seed &&
      tier == other.tier &&
      language == other.language &&
      other.actions.startsWith(actions);

  @override
  Map<String, Object?> toRow() => {
    'game': LetterHiveDeck.gameId,
    'id': id,
    'seed': seed,
    'tier': tier.name,
    'language': language.name,
    'actions': actions,
    'revision': revision,
    'generatorVersion': LetterHiveDeck.generatorVersion,
    'scoreVersion': LetterHiveRun.scoreVersion,
    'completedMs': completedMs,
    'activeMs': activeMs,
  };
}
