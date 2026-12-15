import '../framework/active_training_clock.dart';
import '../framework/choice_run.dart';
import '../framework/reference_session.dart';
import 'dot_estimate_rules.dart';
import 'quick_choice.dart';

abstract interface class DotEstimateStore {
  Future<DotEstimateSession?> activeDotEstimate();
  Future<DotEstimateSession?> latestDotEstimate();
  Future<DotEstimateSession> startDotEstimate({
    required int seed,
    required DotEstimateTier tier,
  });
  Future<DotEstimateSession> saveDotEstimate(
    DotEstimateSession previous,
    String action, {
    required int activeMs,
  });
  Future<DotEstimateSession> saveDotEstimateTime(
    DotEstimateSession previous,
    int activeMs,
  );
  Future<void> discardDotEstimate(DotEstimateSession session);
}

final class DotEstimateConflict implements Exception {
  const DotEstimateConflict();
}

final class DotEstimateSession
    implements
        OrderedReferenceSession<DotEstimateSession>,
        RoundCheckpoint<DotEstimateRun> {
  DotEstimateSession({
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
        seed > DotEstimateDeck.maxSeed ||
        actions.length > maxActions(tier) ||
        activeMs < 0 ||
        activeMs > ActiveTrainingClock.maxMilliseconds ||
        (completion != null &&
            (completion < 0 || completion > 253402300799999)) ||
        replay().complete != (completion != null)) {
      throw const FormatException('Invalid Dot Estimate checkpoint.');
    }
  }

  /// Each puzzle allows the edit budget, a check and an advance.
  static int maxActions(DotEstimateTier tier) => tier.rounds * 2;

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

  factory DotEstimateSession.decode(Map<String, dynamic> row) {
    final id = row['id'];
    final seed = row['seed'];
    final tier = DotEstimateTier.values
        .where((tier) => tier.name == row['tier'])
        .firstOrNull;
    final actions = row['actions'];
    final time = row['activeMs'];
    final completion = row['completedMs'];
    if (row.length != _fields.length ||
        !_fields.every(row.containsKey) ||
        row['game'] != DotEstimateDeck.gameId ||
        row['generatorVersion'] != DotEstimateDeck.generatorVersion ||
        row['scoreVersion'] != dotEstimateScoreVersion ||
        id is! String ||
        seed is! int ||
        tier == null ||
        actions is! String ||
        row['revision'] is! int ||
        row['revision'] != actions.length ||
        time is! int ||
        (completion != null && completion is! int)) {
      throw const FormatException('Unsupported Dot Estimate checkpoint.');
    }
    return DotEstimateSession(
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
  final DotEstimateTier tier;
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
  DotEstimateRun replay() {
    final run = QuickChoiceRun(
      DotEstimateDeck(seed: seed, tier: tier).questions,
    );
    for (var index = 0; index < actions.length; index++) {
      if (!run.apply(actions[index])) {
        throw const FormatException('Invalid Dot Estimate action history.');
      }
    }
    return run;
  }

  DotEstimateSession advance(String action, int at, int measuredMs) {
    final run = replay();
    if (!run.apply(action)) throw const DotEstimateConflict();
    return DotEstimateSession(
      id: id,
      seed: seed,
      tier: tier,
      actions: actions + action,
      activeMs: _checkedTime(measuredMs),
      completedMs: run.complete ? at : null,
    );
  }

  DotEstimateSession withActiveTime(int measuredMs) => DotEstimateSession(
    id: id,
    seed: seed,
    tier: tier,
    actions: actions,
    activeMs: _checkedTime(measuredMs),
  );

  int _checkedTime(int measuredMs) {
    if (completedMs != null || measuredMs < activeMs) {
      throw const DotEstimateConflict();
    }
    return measuredMs;
  }

  @override
  bool isPrefixOf(DotEstimateSession other) =>
      id == other.id &&
      seed == other.seed &&
      tier == other.tier &&
      other.actions.startsWith(actions);

  @override
  Map<String, Object?> toRow() => {
    'game': DotEstimateDeck.gameId,
    'id': id,
    'seed': seed,
    'tier': tier.name,
    'actions': actions,
    'revision': revision,
    'generatorVersion': DotEstimateDeck.generatorVersion,
    'scoreVersion': dotEstimateScoreVersion,
    'completedMs': completedMs,
    'activeMs': activeMs,
  };
}
