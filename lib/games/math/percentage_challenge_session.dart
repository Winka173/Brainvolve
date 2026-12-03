import '../framework/active_training_clock.dart';
import '../framework/choice_run.dart';
import '../framework/reference_session.dart';
import 'percentage_challenge_rules.dart';

abstract interface class PercentageChallengeStore {
  Future<PercentageChallengeSession?> activePercentageChallenge();
  Future<PercentageChallengeSession?> latestPercentageChallenge();
  Future<PercentageChallengeSession> startPercentageChallenge({
    required int seed,
    required PercentageChallengeTier tier,
  });
  Future<PercentageChallengeSession> savePercentageChallenge(
    PercentageChallengeSession previous,
    String action, {
    required int activeMs,
  });
  Future<PercentageChallengeSession> savePercentageChallengeTime(
    PercentageChallengeSession previous,
    int activeMs,
  );
  Future<void> discardPercentageChallenge(PercentageChallengeSession session);
}

final class PercentageChallengeConflict implements Exception {
  const PercentageChallengeConflict();
}

final class PercentageChallengeSession
    implements
        OrderedReferenceSession<PercentageChallengeSession>,
        RoundCheckpoint<PercentageChallengeRun> {
  PercentageChallengeSession({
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
        seed > PercentageChallengeDeck.maxSeed ||
        actions.length > 1024 ||
        activeMs < 0 ||
        activeMs > ActiveTrainingClock.maxMilliseconds ||
        (completion != null &&
            (completion < 0 || completion > 253402300799999)) ||
        replay().complete != (completion != null)) {
      throw const FormatException('Invalid Percentage Challenge checkpoint.');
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

  factory PercentageChallengeSession.decode(Map<String, dynamic> row) {
    final id = row['id'];
    final seed = row['seed'];
    final tier = PercentageChallengeTier.values
        .where((tier) => tier.name == row['tier'])
        .firstOrNull;
    final actions = row['actions'];
    final time = row['activeMs'];
    final completion = row['completedMs'];
    if (row.length != _fields.length ||
        !_fields.every(row.containsKey) ||
        row['game'] != PercentageChallengeDeck.gameId ||
        row['generatorVersion'] != PercentageChallengeDeck.generatorVersion ||
        row['scoreVersion'] != PercentageChallengeRun.scoreVersion ||
        id is! String ||
        seed is! int ||
        tier == null ||
        actions is! String ||
        row['revision'] is! int ||
        row['revision'] != actions.length ||
        time is! int ||
        (completion != null && completion is! int)) {
      throw const FormatException(
        'Unsupported Percentage Challenge checkpoint.',
      );
    }
    return PercentageChallengeSession(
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
  final PercentageChallengeTier tier;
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
  PercentageChallengeRun replay() {
    final run = PercentageChallengeRun(
      PercentageChallengeDeck(seed: seed, tier: tier),
    );
    for (var index = 0; index < actions.length; index++) {
      if (!run.apply(actions[index])) {
        throw const FormatException(
          'Invalid Percentage Challenge action history.',
        );
      }
    }
    return run;
  }

  PercentageChallengeSession advance(String action, int at, int measuredMs) {
    final run = replay();
    if (!run.apply(action)) throw const PercentageChallengeConflict();
    return PercentageChallengeSession(
      id: id,
      seed: seed,
      tier: tier,
      actions: actions + action,
      activeMs: _checkedTime(measuredMs),
      completedMs: run.complete ? at : null,
    );
  }

  PercentageChallengeSession withActiveTime(int measuredMs) =>
      PercentageChallengeSession(
        id: id,
        seed: seed,
        tier: tier,
        actions: actions,
        activeMs: _checkedTime(measuredMs),
      );

  int _checkedTime(int measuredMs) {
    if (completedMs != null || measuredMs < activeMs) {
      throw const PercentageChallengeConflict();
    }
    return measuredMs;
  }

  @override
  bool isPrefixOf(PercentageChallengeSession other) =>
      id == other.id &&
      seed == other.seed &&
      tier == other.tier &&
      other.actions.startsWith(actions);

  @override
  Map<String, Object?> toRow() => {
    'game': PercentageChallengeDeck.gameId,
    'id': id,
    'seed': seed,
    'tier': tier.name,
    'actions': actions,
    'revision': revision,
    'generatorVersion': PercentageChallengeDeck.generatorVersion,
    'scoreVersion': PercentageChallengeRun.scoreVersion,
    'completedMs': completedMs,
    'activeMs': activeMs,
  };
}
