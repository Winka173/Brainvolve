import '../framework/active_training_clock.dart';
import '../framework/choice_run.dart';
import '../framework/reference_session.dart';
import 'boolean_challenge_rules.dart';

abstract interface class BooleanChallengeStore {
  Future<BooleanChallengeSession?> activeBooleanChallenge();
  Future<BooleanChallengeSession?> latestBooleanChallenge();
  Future<BooleanChallengeSession> startBooleanChallenge({
    required int seed,
    required BooleanChallengeTier tier,
  });
  Future<BooleanChallengeSession> saveBooleanChallenge(
    BooleanChallengeSession previous,
    String action, {
    required int activeMs,
  });
  Future<BooleanChallengeSession> saveBooleanChallengeTime(
    BooleanChallengeSession previous,
    int activeMs,
  );
  Future<void> discardBooleanChallenge(BooleanChallengeSession session);
}

final class BooleanChallengeConflict implements Exception {
  const BooleanChallengeConflict();
}

final class BooleanChallengeSession
    implements
        OrderedReferenceSession<BooleanChallengeSession>,
        RoundCheckpoint<BooleanChallengeRun> {
  BooleanChallengeSession({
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
        seed > BooleanChallengeDeck.maxSeed ||
        actions.length > 2 * tier.rounds - 1 ||
        activeMs < 0 ||
        activeMs > ActiveTrainingClock.maxMilliseconds ||
        (completion != null &&
            (completion < 0 || completion > 253402300799999)) ||
        replay().complete != (completion != null)) {
      throw const FormatException('Invalid Boolean Challenge checkpoint.');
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

  factory BooleanChallengeSession.decode(Map<String, dynamic> row) {
    final id = row['id'];
    final seed = row['seed'];
    final tier = BooleanChallengeTier.values
        .where((tier) => tier.name == row['tier'])
        .firstOrNull;
    final actions = row['actions'];
    final time = row['activeMs'];
    final completion = row['completedMs'];
    if (row.length != _fields.length ||
        !_fields.every(row.containsKey) ||
        row['game'] != BooleanChallengeDeck.gameId ||
        row['generatorVersion'] != BooleanChallengeDeck.generatorVersion ||
        row['scoreVersion'] != BooleanChallengeRun.scoreVersion ||
        id is! String ||
        seed is! int ||
        tier == null ||
        actions is! String ||
        row['revision'] is! int ||
        row['revision'] != actions.length ||
        time is! int ||
        (completion != null && completion is! int)) {
      throw const FormatException('Unsupported Boolean Challenge checkpoint.');
    }
    return BooleanChallengeSession(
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
  final BooleanChallengeTier tier;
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
  BooleanChallengeRun replay() {
    final run = BooleanChallengeRun(
      BooleanChallengeDeck(seed: seed, tier: tier),
    );
    for (var index = 0; index < actions.length; index++) {
      if (!run.apply(actions[index])) {
        throw const FormatException(
          'Invalid Boolean Challenge action history.',
        );
      }
    }
    return run;
  }

  BooleanChallengeSession advance(String action, int at, int measuredMs) {
    final run = replay();
    if (!run.apply(action)) throw const BooleanChallengeConflict();
    return BooleanChallengeSession(
      id: id,
      seed: seed,
      tier: tier,
      actions: actions + action,
      activeMs: _checkedTime(measuredMs),
      completedMs: run.complete ? at : null,
    );
  }

  BooleanChallengeSession withActiveTime(int measuredMs) =>
      BooleanChallengeSession(
        id: id,
        seed: seed,
        tier: tier,
        actions: actions,
        activeMs: _checkedTime(measuredMs),
      );

  int _checkedTime(int measuredMs) {
    if (completedMs != null || measuredMs < activeMs) {
      throw const BooleanChallengeConflict();
    }
    return measuredMs;
  }

  @override
  bool isPrefixOf(BooleanChallengeSession other) =>
      id == other.id &&
      seed == other.seed &&
      tier == other.tier &&
      other.actions.startsWith(actions);

  @override
  Map<String, Object?> toRow() => {
    'game': BooleanChallengeDeck.gameId,
    'id': id,
    'seed': seed,
    'tier': tier.name,
    'actions': actions,
    'revision': revision,
    'generatorVersion': BooleanChallengeDeck.generatorVersion,
    'scoreVersion': BooleanChallengeRun.scoreVersion,
    'completedMs': completedMs,
    'activeMs': activeMs,
  };
}
