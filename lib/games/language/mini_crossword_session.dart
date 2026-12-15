import '../framework/active_training_clock.dart';
import '../framework/choice_run.dart';
import '../framework/reference_session.dart';
import 'mini_crossword_rules.dart';
import 'word_builder_rules.dart';

abstract interface class MiniCrosswordStore {
  Future<MiniCrosswordSession?> activeMiniCrossword();
  Future<MiniCrosswordSession?> latestMiniCrossword();
  Future<MiniCrosswordSession> startMiniCrossword({
    required int seed,
    required MiniCrosswordTier tier,
    required WordLanguage language,
  });
  Future<MiniCrosswordSession> saveMiniCrossword(
    MiniCrosswordSession previous,
    String action, {
    required int activeMs,
  });
  Future<MiniCrosswordSession> saveMiniCrosswordTime(
    MiniCrosswordSession previous,
    int activeMs,
  );
  Future<void> discardMiniCrossword(MiniCrosswordSession session);
}

final class MiniCrosswordConflict implements Exception {
  const MiniCrosswordConflict();
}

final class MiniCrosswordSession
    implements
        OrderedReferenceSession<MiniCrosswordSession>,
        RoundCheckpoint<MiniCrosswordRun> {
  MiniCrosswordSession({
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
        seed > MiniCrosswordDeck.maxSeed ||
        actions.length > maxActions ||
        activeMs < 0 ||
        activeMs > ActiveTrainingClock.maxMilliseconds ||
        (completion != null &&
            (completion < 0 || completion > 253402300799999)) ||
        replay().complete != (completion != null)) {
      throw const FormatException('Invalid Mini Crossword checkpoint.');
    }
  }

  // Letters, deletions and clue switches for two small crosswords.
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

  factory MiniCrosswordSession.decode(Map<String, dynamic> row) {
    final id = row['id'];
    final seed = row['seed'];
    final tier = MiniCrosswordTier.values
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
        row['game'] != MiniCrosswordDeck.gameId ||
        row['generatorVersion'] != MiniCrosswordDeck.generatorVersion ||
        row['scoreVersion'] != MiniCrosswordRun.scoreVersion ||
        id is! String ||
        seed is! int ||
        tier == null ||
        language == null ||
        actions is! String ||
        row['revision'] is! int ||
        row['revision'] != actions.length ||
        time is! int ||
        (completion != null && completion is! int)) {
      throw const FormatException('Unsupported Mini Crossword checkpoint.');
    }
    return MiniCrosswordSession(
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
  final MiniCrosswordTier tier;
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
  MiniCrosswordRun replay() {
    final run = MiniCrosswordRun(
      MiniCrosswordDeck(seed: seed, tier: tier, language: language),
    );
    for (var index = 0; index < actions.length; index++) {
      if (!run.apply(actions[index])) {
        throw const FormatException('Invalid Mini Crossword action history.');
      }
    }
    return run;
  }

  MiniCrosswordSession advance(String action, int at, int measuredMs) {
    final run = replay();
    if (!canEdit || !run.apply(action)) throw const MiniCrosswordConflict();
    return MiniCrosswordSession(
      id: id,
      seed: seed,
      tier: tier,
      language: language,
      actions: actions + action,
      activeMs: _checkedTime(measuredMs),
      completedMs: run.complete ? at : null,
    );
  }

  MiniCrosswordSession withActiveTime(int measuredMs) => MiniCrosswordSession(
    id: id,
    seed: seed,
    tier: tier,
    language: language,
    actions: actions,
    activeMs: _checkedTime(measuredMs),
  );

  int _checkedTime(int measuredMs) {
    if (completedMs != null || measuredMs < activeMs) {
      throw const MiniCrosswordConflict();
    }
    return measuredMs;
  }

  @override
  bool isPrefixOf(MiniCrosswordSession other) =>
      id == other.id &&
      seed == other.seed &&
      tier == other.tier &&
      language == other.language &&
      other.actions.startsWith(actions);

  @override
  Map<String, Object?> toRow() => {
    'game': MiniCrosswordDeck.gameId,
    'id': id,
    'seed': seed,
    'tier': tier.name,
    'language': language.name,
    'actions': actions,
    'revision': revision,
    'generatorVersion': MiniCrosswordDeck.generatorVersion,
    'scoreVersion': MiniCrosswordRun.scoreVersion,
    'completedMs': completedMs,
    'activeMs': activeMs,
  };
}
