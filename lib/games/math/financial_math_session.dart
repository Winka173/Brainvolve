import '../framework/active_training_clock.dart';
import '../framework/choice_run.dart';
import '../framework/reference_session.dart';
import 'financial_math_rules.dart';

abstract interface class FinancialMathStore {
  Future<FinancialMathSession?> activeFinancialMath();
  Future<FinancialMathSession?> latestFinancialMath();
  Future<FinancialMathSession> startFinancialMath({
    required int seed,
    required FinancialMathTier tier,
  });
  Future<FinancialMathSession> saveFinancialMath(
    FinancialMathSession previous,
    String action, {
    required int activeMs,
  });
  Future<FinancialMathSession> saveFinancialMathTime(
    FinancialMathSession previous,
    int activeMs,
  );
  Future<void> discardFinancialMath(FinancialMathSession session);
}

final class FinancialMathConflict implements Exception {
  const FinancialMathConflict();
}

final class FinancialMathSession
    implements
        OrderedReferenceSession<FinancialMathSession>,
        RoundCheckpoint<FinancialMathRun> {
  FinancialMathSession({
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
        seed > FinancialMathDeck.maxSeed ||
        actions.length > 1024 ||
        activeMs < 0 ||
        activeMs > ActiveTrainingClock.maxMilliseconds ||
        (completion != null &&
            (completion < 0 || completion > 253402300799999)) ||
        replay().complete != (completion != null)) {
      throw const FormatException('Invalid Financial Math checkpoint.');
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

  factory FinancialMathSession.decode(Map<String, dynamic> row) {
    final id = row['id'];
    final seed = row['seed'];
    final tier = FinancialMathTier.values
        .where((tier) => tier.name == row['tier'])
        .firstOrNull;
    final actions = row['actions'];
    final time = row['activeMs'];
    final completion = row['completedMs'];
    if (row.length != _fields.length ||
        !_fields.every(row.containsKey) ||
        row['game'] != FinancialMathDeck.gameId ||
        row['generatorVersion'] != FinancialMathDeck.generatorVersion ||
        row['scoreVersion'] != FinancialMathRun.scoreVersion ||
        id is! String ||
        seed is! int ||
        tier == null ||
        actions is! String ||
        row['revision'] is! int ||
        row['revision'] != actions.length ||
        time is! int ||
        (completion != null && completion is! int)) {
      throw const FormatException('Unsupported Financial Math checkpoint.');
    }
    return FinancialMathSession(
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
  final FinancialMathTier tier;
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
  FinancialMathRun replay() {
    final run = FinancialMathRun(FinancialMathDeck(seed: seed, tier: tier));
    for (var index = 0; index < actions.length; index++) {
      if (!run.apply(actions[index])) {
        throw const FormatException('Invalid Financial Math action history.');
      }
    }
    return run;
  }

  FinancialMathSession advance(String action, int at, int measuredMs) {
    final run = replay();
    if (!run.apply(action)) throw const FinancialMathConflict();
    return FinancialMathSession(
      id: id,
      seed: seed,
      tier: tier,
      actions: actions + action,
      activeMs: _checkedTime(measuredMs),
      completedMs: run.complete ? at : null,
    );
  }

  FinancialMathSession withActiveTime(int measuredMs) => FinancialMathSession(
    id: id,
    seed: seed,
    tier: tier,
    actions: actions,
    activeMs: _checkedTime(measuredMs),
  );

  int _checkedTime(int measuredMs) {
    if (completedMs != null || measuredMs < activeMs) {
      throw const FinancialMathConflict();
    }
    return measuredMs;
  }

  @override
  bool isPrefixOf(FinancialMathSession other) =>
      id == other.id &&
      seed == other.seed &&
      tier == other.tier &&
      other.actions.startsWith(actions);

  @override
  Map<String, Object?> toRow() => {
    'game': FinancialMathDeck.gameId,
    'id': id,
    'seed': seed,
    'tier': tier.name,
    'actions': actions,
    'revision': revision,
    'generatorVersion': FinancialMathDeck.generatorVersion,
    'scoreVersion': FinancialMathRun.scoreVersion,
    'completedMs': completedMs,
    'activeMs': activeMs,
  };
}
