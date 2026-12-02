import '../framework/active_training_clock.dart';
import '../framework/choice_run.dart';
import '../framework/reference_session.dart';
import 'symbol_recall_rules.dart';

abstract interface class SymbolRecallStore {
  Future<SymbolRecallSession?> activeSymbolRecall();
  Future<SymbolRecallSession?> latestSymbolRecall();
  Future<SymbolRecallSession> startSymbolRecall({
    required int seed,
    required SymbolRecallTier tier,
  });
  Future<SymbolRecallSession> saveSymbolRecall(
    SymbolRecallSession previous,
    String action, {
    required int activeMs,
  });
  Future<SymbolRecallSession> saveSymbolRecallTime(
    SymbolRecallSession previous,
    int activeMs,
  );
  Future<void> discardSymbolRecall(SymbolRecallSession session);
}

final class SymbolRecallConflict implements Exception {
  const SymbolRecallConflict();
}

final class SymbolRecallSession
    implements
        OrderedReferenceSession<SymbolRecallSession>,
        RoundCheckpoint<SymbolRecallRun> {
  SymbolRecallSession({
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
        seed > SymbolRecallDeck.maxSeed ||
        actions.length > maxActions ||
        activeMs < 0 ||
        activeMs > ActiveTrainingClock.maxMilliseconds ||
        (completion != null &&
            (completion < 0 || completion > 253402300799999)) ||
        replay().complete != (completion != null)) {
      throw const FormatException('Invalid Symbol Recall checkpoint.');
    }
  }

  static const maxActions = 1024;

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

  factory SymbolRecallSession.decode(Map<String, dynamic> row) {
    final id = row['id'];
    final seed = row['seed'];
    final tier = SymbolRecallTier.values
        .where((tier) => tier.name == row['tier'])
        .firstOrNull;
    final actions = row['actions'];
    final time = row['activeMs'];
    final completion = row['completedMs'];
    if (row.length != _fields.length ||
        !_fields.every(row.containsKey) ||
        row['game'] != SymbolRecallDeck.gameId ||
        row['generatorVersion'] != SymbolRecallDeck.generatorVersion ||
        row['scoreVersion'] != SymbolRecallRun.scoreVersion ||
        id is! String ||
        seed is! int ||
        tier == null ||
        actions is! String ||
        row['revision'] is! int ||
        row['revision'] != actions.length ||
        time is! int ||
        (completion != null && completion is! int)) {
      throw const FormatException('Unsupported Symbol Recall checkpoint.');
    }
    return SymbolRecallSession(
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
  final SymbolRecallTier tier;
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
  SymbolRecallRun replay() {
    final run = SymbolRecallRun(SymbolRecallDeck(seed: seed, tier: tier));
    for (var index = 0; index < actions.length; index++) {
      if (!run.apply(actions[index])) {
        throw const FormatException('Invalid Symbol Recall action history.');
      }
    }
    return run;
  }

  SymbolRecallSession advance(String action, int at, int measuredMs) {
    final run = replay();
    if (!canEdit || !run.apply(action)) throw const SymbolRecallConflict();
    return SymbolRecallSession(
      id: id,
      seed: seed,
      tier: tier,
      actions: actions + action,
      activeMs: _checkedTime(measuredMs),
      completedMs: run.complete ? at : null,
    );
  }

  SymbolRecallSession withActiveTime(int measuredMs) => SymbolRecallSession(
    id: id,
    seed: seed,
    tier: tier,
    actions: actions,
    activeMs: _checkedTime(measuredMs),
  );

  int _checkedTime(int measuredMs) {
    if (completedMs != null || measuredMs < activeMs) {
      throw const SymbolRecallConflict();
    }
    return measuredMs;
  }

  @override
  bool isPrefixOf(SymbolRecallSession other) =>
      id == other.id &&
      seed == other.seed &&
      tier == other.tier &&
      other.actions.startsWith(actions);

  @override
  Map<String, Object?> toRow() => {
    'game': SymbolRecallDeck.gameId,
    'id': id,
    'seed': seed,
    'tier': tier.name,
    'actions': actions,
    'revision': revision,
    'generatorVersion': SymbolRecallDeck.generatorVersion,
    'scoreVersion': SymbolRecallRun.scoreVersion,
    'completedMs': completedMs,
    'activeMs': activeMs,
  };
}
