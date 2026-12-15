import '../framework/active_training_clock.dart';
import '../framework/choice_run.dart';
import '../framework/reference_session.dart';
import 'number_link_rules.dart';

abstract interface class NumberLinkStore {
  Future<NumberLinkSession?> activeNumberLink();
  Future<NumberLinkSession?> latestNumberLink();
  Future<NumberLinkSession> startNumberLink({
    required int seed,
    required NumberLinkTier tier,
  });
  Future<NumberLinkSession> saveNumberLink(
    NumberLinkSession previous,
    String action, {
    required int activeMs,
  });
  Future<NumberLinkSession> saveNumberLinkTime(
    NumberLinkSession previous,
    int activeMs,
  );
  Future<void> discardNumberLink(NumberLinkSession session);
}

final class NumberLinkConflict implements Exception {
  const NumberLinkConflict();
}

final class NumberLinkSession
    implements
        OrderedReferenceSession<NumberLinkSession>,
        RoundCheckpoint<NumberLinkRun> {
  NumberLinkSession({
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
        seed > NumberLinkDeck.maxSeed ||
        actions.length > maxActions(tier) ||
        activeMs < 0 ||
        activeMs > ActiveTrainingClock.maxMilliseconds ||
        (completion != null &&
            (completion < 0 || completion > 253402300799999)) ||
        replay().complete != (completion != null)) {
      throw const FormatException('Invalid Number Link checkpoint.');
    }
  }

  /// Each puzzle allows the edit budget, a check and an advance.
  static int maxActions(NumberLinkTier tier) =>
      tier.rounds * (NumberLinkRun.maxActionsPerPuzzle + 1);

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

  factory NumberLinkSession.decode(Map<String, dynamic> row) {
    final id = row['id'];
    final seed = row['seed'];
    final tier = NumberLinkTier.values
        .where((tier) => tier.name == row['tier'])
        .firstOrNull;
    final actions = row['actions'];
    final time = row['activeMs'];
    final completion = row['completedMs'];
    if (row.length != _fields.length ||
        !_fields.every(row.containsKey) ||
        row['game'] != NumberLinkDeck.gameId ||
        row['generatorVersion'] != NumberLinkDeck.generatorVersion ||
        row['scoreVersion'] != numberLinkScoreVersion ||
        id is! String ||
        seed is! int ||
        tier == null ||
        actions is! String ||
        row['revision'] is! int ||
        row['revision'] != actions.length ||
        time is! int ||
        (completion != null && completion is! int)) {
      throw const FormatException('Unsupported Number Link checkpoint.');
    }
    return NumberLinkSession(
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
  final NumberLinkTier tier;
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
  NumberLinkRun replay() {
    final run = NumberLinkRun(NumberLinkDeck(seed: seed, tier: tier));
    for (var index = 0; index < actions.length; index++) {
      if (!run.apply(actions[index])) {
        throw const FormatException('Invalid Number Link action history.');
      }
    }
    return run;
  }

  NumberLinkSession advance(String action, int at, int measuredMs) {
    final run = replay();
    if (!run.apply(action)) throw const NumberLinkConflict();
    return NumberLinkSession(
      id: id,
      seed: seed,
      tier: tier,
      actions: actions + action,
      activeMs: _checkedTime(measuredMs),
      completedMs: run.complete ? at : null,
    );
  }

  NumberLinkSession withActiveTime(int measuredMs) => NumberLinkSession(
    id: id,
    seed: seed,
    tier: tier,
    actions: actions,
    activeMs: _checkedTime(measuredMs),
  );

  int _checkedTime(int measuredMs) {
    if (completedMs != null || measuredMs < activeMs) {
      throw const NumberLinkConflict();
    }
    return measuredMs;
  }

  @override
  bool isPrefixOf(NumberLinkSession other) =>
      id == other.id &&
      seed == other.seed &&
      tier == other.tier &&
      other.actions.startsWith(actions);

  @override
  Map<String, Object?> toRow() => {
    'game': NumberLinkDeck.gameId,
    'id': id,
    'seed': seed,
    'tier': tier.name,
    'actions': actions,
    'revision': revision,
    'generatorVersion': NumberLinkDeck.generatorVersion,
    'scoreVersion': numberLinkScoreVersion,
    'completedMs': completedMs,
    'activeMs': activeMs,
  };
}
