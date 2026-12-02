import '../framework/active_training_clock.dart';
import '../framework/choice_run.dart';
import '../framework/reference_session.dart';
import 'truth_lies_rules.dart';

abstract interface class TruthLiesStore {
  Future<TruthLiesSession?> activeTruthLies();
  Future<TruthLiesSession?> latestTruthLies();
  Future<TruthLiesSession> startTruthLies({
    required int seed,
    required TruthLiesTier tier,
  });
  Future<TruthLiesSession> saveTruthLies(
    TruthLiesSession previous,
    String action, {
    required int activeMs,
  });
  Future<TruthLiesSession> saveTruthLiesTime(
    TruthLiesSession previous,
    int activeMs,
  );
  Future<void> discardTruthLies(TruthLiesSession session);
}

final class TruthLiesConflict implements Exception {
  const TruthLiesConflict();
}

final class TruthLiesSession
    implements
        OrderedReferenceSession<TruthLiesSession>,
        RoundCheckpoint<TruthLiesRun> {
  TruthLiesSession({
    required this.id,
    required this.seed,
    required this.tier,
    required List<String> actions,
    required this.activeMs,
    this.completedMs,
  }) : actions = List.unmodifiable(actions) {
    final completion = completedMs;
    if (!_id.hasMatch(id) ||
        seed < 1 ||
        seed > TruthLiesDeck.maxSeed ||
        actions.length > maxActions ||
        activeMs < 0 ||
        activeMs > ActiveTrainingClock.maxMilliseconds ||
        (completion != null &&
            (completion < 0 || completion > 253402300799999)) ||
        replay().complete != (completion != null)) {
      throw const FormatException('Invalid Truth & Lies checkpoint.');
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

  factory TruthLiesSession.decode(Map<String, dynamic> row) {
    final id = row['id'];
    final seed = row['seed'];
    final tier = TruthLiesTier.values
        .where((tier) => tier.name == row['tier'])
        .firstOrNull;
    final actions = row['actions'];
    final time = row['activeMs'];
    final completion = row['completedMs'];
    if (row.length != _fields.length ||
        !_fields.every(row.containsKey) ||
        row['game'] != TruthLiesDeck.gameId ||
        row['generatorVersion'] != TruthLiesDeck.generatorVersion ||
        row['scoreVersion'] != TruthLiesRun.scoreVersion ||
        id is! String ||
        seed is! int ||
        tier == null ||
        actions is! List ||
        actions.length > maxActions ||
        actions.any((action) => action is! String || action.length > 2) ||
        row['revision'] is! int ||
        row['revision'] != actions.length ||
        time is! int ||
        (completion != null && completion is! int)) {
      throw const FormatException('Unsupported Truth & Lies checkpoint.');
    }
    return TruthLiesSession(
      id: id,
      seed: seed,
      tier: tier,
      actions: actions.cast<String>(),
      activeMs: time,
      completedMs: completion as int?,
    );
  }

  @override
  final String id;
  @override
  final int seed;
  final TruthLiesTier tier;
  final List<String> actions;
  @override
  final int activeMs;
  @override
  final int? completedMs;
  @override
  int get tierIndex => tier.index;
  @override
  int get revision => actions.length;
  @override
  bool get canEdit => completedMs == null && revision < maxActions;

  @override
  TruthLiesRun replay() {
    final run = TruthLiesRun(TruthLiesDeck(seed: seed, tier: tier));
    for (final action in actions) {
      if (!run.apply(action)) {
        throw const FormatException('Invalid Truth & Lies action history.');
      }
    }
    return run;
  }

  TruthLiesSession advance(String action, int at, int measuredMs) {
    final run = replay();
    if (!canEdit || !run.apply(action)) throw const TruthLiesConflict();
    return TruthLiesSession(
      id: id,
      seed: seed,
      tier: tier,
      actions: [...actions, action],
      activeMs: _checkedTime(measuredMs),
      completedMs: run.complete ? at : null,
    );
  }

  TruthLiesSession withActiveTime(int measuredMs) => TruthLiesSession(
    id: id,
    seed: seed,
    tier: tier,
    actions: actions,
    activeMs: _checkedTime(measuredMs),
  );

  int _checkedTime(int measuredMs) {
    if (completedMs != null || measuredMs < activeMs) {
      throw const TruthLiesConflict();
    }
    return measuredMs;
  }

  @override
  bool isPrefixOf(TruthLiesSession other) =>
      id == other.id &&
      seed == other.seed &&
      tier == other.tier &&
      revision <= other.revision &&
      actions.indexed.every((action) => other.actions[action.$1] == action.$2);

  @override
  Map<String, Object?> toRow() => {
    'game': TruthLiesDeck.gameId,
    'id': id,
    'seed': seed,
    'tier': tier.name,
    'actions': actions,
    'revision': revision,
    'generatorVersion': TruthLiesDeck.generatorVersion,
    'scoreVersion': TruthLiesRun.scoreVersion,
    'activeMs': activeMs,
    'completedMs': completedMs,
  };
}
