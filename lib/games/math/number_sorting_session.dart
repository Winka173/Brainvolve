import '../framework/active_training_clock.dart';
import '../framework/choice_run.dart';
import '../framework/reference_session.dart';
import 'number_sorting_rules.dart';

abstract interface class NumberSortingStore {
  Future<NumberSortingSession?> activeNumberSorting();
  Future<NumberSortingSession?> latestNumberSorting();
  Future<NumberSortingSession> startNumberSorting({
    required int seed,
    required NumberSortingTier tier,
  });
  Future<NumberSortingSession> saveNumberSorting(
    NumberSortingSession previous,
    String action, {
    required int activeMs,
  });
  Future<NumberSortingSession> saveNumberSortingTime(
    NumberSortingSession previous,
    int activeMs,
  );
  Future<void> discardNumberSorting(NumberSortingSession session);
}

final class NumberSortingConflict implements Exception {
  const NumberSortingConflict();
}

final class NumberSortingSession
    implements
        OrderedReferenceSession<NumberSortingSession>,
        RoundCheckpoint<NumberSortingRun> {
  NumberSortingSession({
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
        seed > NumberSortingDeck.maxSeed ||
        actions.length > 1024 ||
        activeMs < 0 ||
        activeMs > ActiveTrainingClock.maxMilliseconds ||
        (completion != null &&
            (completion < 0 || completion > 253402300799999)) ||
        replay().complete != (completion != null)) {
      throw const FormatException('Invalid Number Sorting checkpoint.');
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

  factory NumberSortingSession.decode(Map<String, dynamic> row) {
    final id = row['id'];
    final seed = row['seed'];
    final tier = NumberSortingTier.values
        .where((tier) => tier.name == row['tier'])
        .firstOrNull;
    final actions = row['actions'];
    final time = row['activeMs'];
    final completion = row['completedMs'];
    if (row.length != _fields.length ||
        !_fields.every(row.containsKey) ||
        row['game'] != NumberSortingDeck.gameId ||
        row['generatorVersion'] != NumberSortingDeck.generatorVersion ||
        row['scoreVersion'] != NumberSortingRun.scoreVersion ||
        id is! String ||
        seed is! int ||
        tier == null ||
        actions is! String ||
        row['revision'] is! int ||
        row['revision'] != actions.length ||
        time is! int ||
        (completion != null && completion is! int)) {
      throw const FormatException('Unsupported Number Sorting checkpoint.');
    }
    return NumberSortingSession(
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
  final NumberSortingTier tier;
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
  NumberSortingRun replay() {
    final run = NumberSortingRun(NumberSortingDeck(seed: seed, tier: tier));
    for (var index = 0; index < actions.length; index++) {
      if (!run.apply(actions[index])) {
        throw const FormatException('Invalid Number Sorting action history.');
      }
    }
    return run;
  }

  NumberSortingSession advance(String action, int at, int measuredMs) {
    final run = replay();
    if (!run.apply(action)) throw const NumberSortingConflict();
    return NumberSortingSession(
      id: id,
      seed: seed,
      tier: tier,
      actions: actions + action,
      activeMs: _checkedTime(measuredMs),
      completedMs: run.complete ? at : null,
    );
  }

  NumberSortingSession withActiveTime(int measuredMs) => NumberSortingSession(
    id: id,
    seed: seed,
    tier: tier,
    actions: actions,
    activeMs: _checkedTime(measuredMs),
  );

  int _checkedTime(int measuredMs) {
    if (completedMs != null || measuredMs < activeMs) {
      throw const NumberSortingConflict();
    }
    return measuredMs;
  }

  @override
  bool isPrefixOf(NumberSortingSession other) =>
      id == other.id &&
      seed == other.seed &&
      tier == other.tier &&
      other.actions.startsWith(actions);

  @override
  Map<String, Object?> toRow() => {
    'game': NumberSortingDeck.gameId,
    'id': id,
    'seed': seed,
    'tier': tier.name,
    'actions': actions,
    'revision': revision,
    'generatorVersion': NumberSortingDeck.generatorVersion,
    'scoreVersion': NumberSortingRun.scoreVersion,
    'completedMs': completedMs,
    'activeMs': activeMs,
  };
}
