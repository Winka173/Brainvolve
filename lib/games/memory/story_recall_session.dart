import '../framework/active_training_clock.dart';
import '../framework/choice_run.dart';
import '../framework/reference_session.dart';
import 'story_recall_rules.dart';
import '../language/word_builder_rules.dart';

abstract interface class StoryRecallStore {
  Future<StoryRecallSession?> activeStoryRecall();
  Future<StoryRecallSession?> latestStoryRecall();
  Future<StoryRecallSession> startStoryRecall({
    required int seed,
    required StoryRecallTier tier,
    required WordLanguage language,
  });
  Future<StoryRecallSession> saveStoryRecall(
    StoryRecallSession previous,
    String action, {
    required int activeMs,
  });
  Future<StoryRecallSession> saveStoryRecallTime(
    StoryRecallSession previous,
    int activeMs,
  );
  Future<void> discardStoryRecall(StoryRecallSession session);
}

final class StoryRecallConflict implements Exception {
  const StoryRecallConflict();
}

final class StoryRecallSession
    implements
        OrderedReferenceSession<StoryRecallSession>,
        RoundCheckpoint<StoryRecallRun> {
  StoryRecallSession({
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
        seed > StoryRecallDeck.maxSeed ||
        actions.length > tier.rounds * (tier.depth + 3) - 1 ||
        activeMs < 0 ||
        activeMs > ActiveTrainingClock.maxMilliseconds ||
        (completion != null &&
            (completion < 0 || completion > 253402300799999)) ||
        replay().complete != (completion != null)) {
      throw const FormatException('Invalid Story Recall checkpoint.');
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

  factory StoryRecallSession.decode(Map<String, dynamic> row) {
    final id = row['id'];
    final seed = row['seed'];
    final tier = StoryRecallTier.values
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
        row['game'] != StoryRecallDeck.gameId ||
        row['generatorVersion'] != StoryRecallDeck.generatorVersion ||
        row['scoreVersion'] != StoryRecallRun.scoreVersion ||
        id is! String ||
        seed is! int ||
        tier == null ||
        language == null ||
        actions is! String ||
        row['revision'] is! int ||
        row['revision'] != actions.length ||
        time is! int ||
        (completion != null && completion is! int)) {
      throw const FormatException('Unsupported Story Recall checkpoint.');
    }
    return StoryRecallSession(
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
  final StoryRecallTier tier;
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
  bool get canEdit => completedMs == null;

  @override
  StoryRecallRun replay() {
    final run = StoryRecallRun(
      StoryRecallDeck(seed: seed, tier: tier, language: language),
    );
    for (var index = 0; index < actions.length; index++) {
      if (!run.apply(actions[index])) {
        throw const FormatException('Invalid Story Recall action history.');
      }
    }
    return run;
  }

  StoryRecallSession advance(String action, int at, int measuredMs) {
    final run = replay();
    if (!canEdit || !run.apply(action)) throw const StoryRecallConflict();
    return StoryRecallSession(
      id: id,
      seed: seed,
      tier: tier,
      language: language,
      actions: actions + action,
      activeMs: _checkedTime(measuredMs),
      completedMs: run.complete ? at : null,
    );
  }

  StoryRecallSession withActiveTime(int measuredMs) => StoryRecallSession(
    id: id,
    seed: seed,
    tier: tier,
    language: language,
    actions: actions,
    activeMs: _checkedTime(measuredMs),
  );

  int _checkedTime(int measuredMs) {
    if (completedMs != null || measuredMs < activeMs) {
      throw const StoryRecallConflict();
    }
    return measuredMs;
  }

  @override
  bool isPrefixOf(StoryRecallSession other) =>
      id == other.id &&
      seed == other.seed &&
      tier == other.tier &&
      language == other.language &&
      other.actions.startsWith(actions);

  @override
  Map<String, Object?> toRow() => {
    'game': StoryRecallDeck.gameId,
    'id': id,
    'seed': seed,
    'tier': tier.name,
    'language': language.name,
    'actions': actions,
    'revision': revision,
    'generatorVersion': StoryRecallDeck.generatorVersion,
    'scoreVersion': StoryRecallRun.scoreVersion,
    'completedMs': completedMs,
    'activeMs': activeMs,
  };
}
