import '../framework/active_training_clock.dart';
import '../framework/choice_run.dart';
import '../framework/reference_session.dart';
import 'number_balance_rules.dart';

abstract interface class NumberBalanceStore {
  Future<NumberBalanceSession?> activeNumberBalance();
  Future<NumberBalanceSession?> latestNumberBalance();
  Future<NumberBalanceSession> startNumberBalance({
    required int seed,
    required NumberBalanceTier tier,
  });
  Future<NumberBalanceSession> saveNumberBalance(
    NumberBalanceSession previous,
    String action, {
    required int activeMs,
  });
  Future<NumberBalanceSession> saveNumberBalanceTime(
    NumberBalanceSession previous,
    int activeMs,
  );
  Future<void> discardNumberBalance(NumberBalanceSession session);
}

final class NumberBalanceConflict implements Exception {
  const NumberBalanceConflict();
}

final class NumberBalanceSession
    implements
        OrderedReferenceSession<NumberBalanceSession>,
        RoundCheckpoint<NumberBalanceRun> {
  NumberBalanceSession({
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
        seed > NumberBalanceDeck.maxSeed ||
        actions.length > 1024 ||
        activeMs < 0 ||
        activeMs > ActiveTrainingClock.maxMilliseconds ||
        (completion != null &&
            (completion < 0 || completion > 253402300799999)) ||
        replay().complete != (completion != null)) {
      throw const FormatException('Invalid Number Balance checkpoint.');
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

  factory NumberBalanceSession.decode(Map<String, dynamic> row) {
    final id = row['id'];
    final seed = row['seed'];
    final tier = NumberBalanceTier.values
        .where((tier) => tier.name == row['tier'])
        .firstOrNull;
    final actions = row['actions'];
    final time = row['activeMs'];
    final completion = row['completedMs'];
    if (row.length != _fields.length ||
        !_fields.every(row.containsKey) ||
        row['game'] != NumberBalanceDeck.gameId ||
        row['generatorVersion'] != NumberBalanceDeck.generatorVersion ||
        row['scoreVersion'] != NumberBalanceRun.scoreVersion ||
        id is! String ||
        seed is! int ||
        tier == null ||
        actions is! String ||
        row['revision'] is! int ||
        row['revision'] != actions.length ||
        time is! int ||
        (completion != null && completion is! int)) {
      throw const FormatException('Unsupported Number Balance checkpoint.');
    }
    return NumberBalanceSession(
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
  final NumberBalanceTier tier;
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
  NumberBalanceRun replay() {
    final run = NumberBalanceRun(NumberBalanceDeck(seed: seed, tier: tier));
    for (var index = 0; index < actions.length; index++) {
      if (!run.apply(actions[index])) {
        throw const FormatException('Invalid Number Balance action history.');
      }
    }
    return run;
  }

  NumberBalanceSession advance(String action, int at, int measuredMs) {
    final run = replay();
    if (!run.apply(action)) throw const NumberBalanceConflict();
    return NumberBalanceSession(
      id: id,
      seed: seed,
      tier: tier,
      actions: actions + action,
      activeMs: _checkedTime(measuredMs),
      completedMs: run.complete ? at : null,
    );
  }

  NumberBalanceSession withActiveTime(int measuredMs) => NumberBalanceSession(
    id: id,
    seed: seed,
    tier: tier,
    actions: actions,
    activeMs: _checkedTime(measuredMs),
  );

  int _checkedTime(int measuredMs) {
    if (completedMs != null || measuredMs < activeMs) {
      throw const NumberBalanceConflict();
    }
    return measuredMs;
  }

  @override
  bool isPrefixOf(NumberBalanceSession other) =>
      id == other.id &&
      seed == other.seed &&
      tier == other.tier &&
      other.actions.startsWith(actions);

  @override
  Map<String, Object?> toRow() => {
    'game': NumberBalanceDeck.gameId,
    'id': id,
    'seed': seed,
    'tier': tier.name,
    'actions': actions,
    'revision': revision,
    'generatorVersion': NumberBalanceDeck.generatorVersion,
    'scoreVersion': NumberBalanceRun.scoreVersion,
    'completedMs': completedMs,
    'activeMs': activeMs,
  };
}
