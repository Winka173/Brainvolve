import '../framework/active_training_clock.dart';
import '../framework/choice_run.dart';
import '../framework/reference_session.dart';
import 'spelling_challenge_rules.dart';

abstract interface class SpellingChallengeStore {
  Future<SpellingChallengeSession?> activeSpellingChallenge();
  Future<SpellingChallengeSession?> latestSpellingChallenge();
  Future<SpellingChallengeSession> startSpellingChallenge({
    required int seed,
    required SpellingChallengeTier tier,
  });
  Future<SpellingChallengeSession> saveSpellingChallenge(
    SpellingChallengeSession previous,
    String action, {
    required int activeMs,
  });
  Future<SpellingChallengeSession> saveSpellingChallengeTime(
    SpellingChallengeSession previous,
    int activeMs,
  );
  Future<void> discardSpellingChallenge(SpellingChallengeSession session);
}

final class SpellingChallengeConflict implements Exception {
  const SpellingChallengeConflict();
}

final class SpellingChallengeSession
    implements
        OrderedReferenceSession<SpellingChallengeSession>,
        RoundCheckpoint<SpellingChallengeRun> {
  SpellingChallengeSession({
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
        seed > SpellingChallengeDeck.maxSeed ||
        actions.length > 2 * tier.rounds ||
        activeMs < 0 ||
        activeMs > ActiveTrainingClock.maxMilliseconds ||
        (completion != null &&
            (completion < 0 || completion > 253402300799999)) ||
        replay().complete != (completion != null)) {
      throw const FormatException('Invalid Spelling Challenge checkpoint.');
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

  factory SpellingChallengeSession.decode(Map<String, dynamic> row) {
    final id = row['id'];
    final seed = row['seed'];
    final tier = SpellingChallengeTier.values
        .where((tier) => tier.name == row['tier'])
        .firstOrNull;
    final actions = row['actions'];
    final time = row['activeMs'];
    final completion = row['completedMs'];
    if (row.length != _fields.length ||
        !_fields.every(row.containsKey) ||
        row['game'] != SpellingChallengeDeck.gameId ||
        row['generatorVersion'] != SpellingChallengeDeck.generatorVersion ||
        row['scoreVersion'] != SpellingChallengeRun.scoreVersion ||
        id is! String ||
        seed is! int ||
        tier == null ||
        actions is! String ||
        row['revision'] is! int ||
        row['revision'] != actions.length ||
        time is! int ||
        (completion != null && completion is! int)) {
      throw const FormatException('Unsupported Spelling Challenge checkpoint.');
    }
    return SpellingChallengeSession(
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
  final SpellingChallengeTier tier;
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
  SpellingChallengeRun replay() {
    final run = SpellingChallengeRun(
      SpellingChallengeDeck(seed: seed, tier: tier),
    );
    for (var index = 0; index < actions.length; index++) {
      if (!run.apply(actions[index])) {
        throw const FormatException(
          'Invalid Spelling Challenge action history.',
        );
      }
    }
    return run;
  }

  SpellingChallengeSession advance(String action, int at, int measuredMs) {
    final run = replay();
    if (!run.apply(action)) throw const SpellingChallengeConflict();
    return SpellingChallengeSession(
      id: id,
      seed: seed,
      tier: tier,
      actions: actions + action,
      activeMs: _checkedTime(measuredMs),
      completedMs: run.complete ? at : null,
    );
  }

  SpellingChallengeSession withActiveTime(int measuredMs) =>
      SpellingChallengeSession(
        id: id,
        seed: seed,
        tier: tier,
        actions: actions,
        activeMs: _checkedTime(measuredMs),
      );

  int _checkedTime(int measuredMs) {
    if (completedMs != null || measuredMs < activeMs) {
      throw const SpellingChallengeConflict();
    }
    return measuredMs;
  }

  @override
  bool isPrefixOf(SpellingChallengeSession other) =>
      id == other.id &&
      seed == other.seed &&
      tier == other.tier &&
      other.actions.startsWith(actions);

  @override
  Map<String, Object?> toRow() => {
    'game': SpellingChallengeDeck.gameId,
    'id': id,
    'seed': seed,
    'tier': tier.name,
    'actions': actions,
    'revision': revision,
    'generatorVersion': SpellingChallengeDeck.generatorVersion,
    'scoreVersion': SpellingChallengeRun.scoreVersion,
    'completedMs': completedMs,
    'activeMs': activeMs,
  };
}
