import '../framework/active_training_clock.dart';
import '../framework/choice_run.dart';
import '../framework/reference_session.dart';
import 'pattern_sorting_rules.dart';

abstract interface class PatternSortingStore {
  Future<PatternSortingSession?> activePatternSorting();
  Future<PatternSortingSession?> latestPatternSorting();
  Future<PatternSortingSession> startPatternSorting({
    required int seed,
    required PatternSortingTier tier,
  });
  Future<PatternSortingSession> savePatternSorting(
    PatternSortingSession previous,
    String action, {
    required int activeMs,
  });
  Future<PatternSortingSession> savePatternSortingTime(
    PatternSortingSession previous,
    int activeMs,
  );
  Future<void> discardPatternSorting(PatternSortingSession session);
}

final class PatternSortingConflict implements Exception {
  const PatternSortingConflict();
}

final class PatternSortingSession
    implements
        OrderedReferenceSession<PatternSortingSession>,
        RoundCheckpoint<PatternSortingRun> {
  PatternSortingSession({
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
        seed > PatternSortingDeck.maxSeed ||
        actions.length > maxActions(tier) ||
        activeMs < 0 ||
        activeMs > ActiveTrainingClock.maxMilliseconds ||
        (completion != null &&
            (completion < 0 || completion > 253402300799999)) ||
        replay().complete != (completion != null)) {
      throw const FormatException('Invalid Pattern Sorting checkpoint.');
    }
  }

  /// Each puzzle allows the edit budget, a check and an advance.
  static int maxActions(PatternSortingTier tier) =>
      tier.rounds * (PatternSortingRun.editLimit + 2) - 1;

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

  factory PatternSortingSession.decode(Map<String, dynamic> row) {
    final id = row['id'];
    final seed = row['seed'];
    final tier = PatternSortingTier.values
        .where((tier) => tier.name == row['tier'])
        .firstOrNull;
    final actions = row['actions'];
    final time = row['activeMs'];
    final completion = row['completedMs'];
    if (row.length != _fields.length ||
        !_fields.every(row.containsKey) ||
        row['game'] != PatternSortingDeck.gameId ||
        row['generatorVersion'] != PatternSortingDeck.generatorVersion ||
        row['scoreVersion'] != PatternSortingRun.scoreVersion ||
        id is! String ||
        seed is! int ||
        tier == null ||
        actions is! String ||
        row['revision'] is! int ||
        row['revision'] != actions.length ||
        time is! int ||
        (completion != null && completion is! int)) {
      throw const FormatException('Unsupported Pattern Sorting checkpoint.');
    }
    return PatternSortingSession(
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
  final PatternSortingTier tier;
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
  PatternSortingRun replay() {
    final run = PatternSortingRun(PatternSortingDeck(seed: seed, tier: tier));
    for (var index = 0; index < actions.length; index++) {
      if (!run.apply(actions[index])) {
        throw const FormatException('Invalid Pattern Sorting action history.');
      }
    }
    return run;
  }

  PatternSortingSession advance(String action, int at, int measuredMs) {
    final run = replay();
    if (!run.apply(action)) throw const PatternSortingConflict();
    return PatternSortingSession(
      id: id,
      seed: seed,
      tier: tier,
      actions: actions + action,
      activeMs: _checkedTime(measuredMs),
      completedMs: run.complete ? at : null,
    );
  }

  PatternSortingSession withActiveTime(int measuredMs) => PatternSortingSession(
    id: id,
    seed: seed,
    tier: tier,
    actions: actions,
    activeMs: _checkedTime(measuredMs),
  );

  int _checkedTime(int measuredMs) {
    if (completedMs != null || measuredMs < activeMs) {
      throw const PatternSortingConflict();
    }
    return measuredMs;
  }

  @override
  bool isPrefixOf(PatternSortingSession other) =>
      id == other.id &&
      seed == other.seed &&
      tier == other.tier &&
      other.actions.startsWith(actions);

  @override
  Map<String, Object?> toRow() => {
    'game': PatternSortingDeck.gameId,
    'id': id,
    'seed': seed,
    'tier': tier.name,
    'actions': actions,
    'revision': revision,
    'generatorVersion': PatternSortingDeck.generatorVersion,
    'scoreVersion': PatternSortingRun.scoreVersion,
    'completedMs': completedMs,
    'activeMs': activeMs,
  };
}
