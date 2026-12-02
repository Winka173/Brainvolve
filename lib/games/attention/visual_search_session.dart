import '../framework/active_training_clock.dart';
import '../framework/choice_run.dart';
import '../framework/reference_session.dart';
import 'visual_search_rules.dart';

abstract interface class VisualSearchStore {
  Future<VisualSearchSession?> activeVisualSearch();
  Future<VisualSearchSession?> latestVisualSearch();
  Future<VisualSearchSession> startVisualSearch({
    required int seed,
    required VisualSearchTier tier,
  });
  Future<VisualSearchSession> saveVisualSearch(
    VisualSearchSession previous,
    String action, {
    required int activeMs,
  });
  Future<VisualSearchSession> saveVisualSearchTime(
    VisualSearchSession previous,
    int activeMs,
  );
  Future<void> discardVisualSearch(VisualSearchSession session);
}

final class VisualSearchConflict implements Exception {
  const VisualSearchConflict();
}

final class VisualSearchSession
    implements
        OrderedReferenceSession<VisualSearchSession>,
        RoundCheckpoint<VisualSearchRun> {
  VisualSearchSession({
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
        seed > VisualSearchDeck.maxSeed ||
        actions.length > 2 * tier.rounds - 1 ||
        activeMs < 0 ||
        activeMs > ActiveTrainingClock.maxMilliseconds ||
        (completion != null &&
            (completion < 0 || completion > 253402300799999)) ||
        replay().complete != (completion != null)) {
      throw const FormatException('Invalid Visual Search checkpoint.');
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

  factory VisualSearchSession.decode(Map<String, dynamic> row) {
    final id = row['id'];
    final seed = row['seed'];
    final tier = VisualSearchTier.values
        .where((tier) => tier.name == row['tier'])
        .firstOrNull;
    final actions = row['actions'];
    final time = row['activeMs'];
    final completion = row['completedMs'];
    if (row.length != _fields.length ||
        !_fields.every(row.containsKey) ||
        row['game'] != VisualSearchDeck.gameId ||
        row['generatorVersion'] != VisualSearchDeck.generatorVersion ||
        row['scoreVersion'] != VisualSearchRun.scoreVersion ||
        id is! String ||
        seed is! int ||
        tier == null ||
        actions is! String ||
        row['revision'] is! int ||
        row['revision'] != actions.length ||
        time is! int ||
        (completion != null && completion is! int)) {
      throw const FormatException('Unsupported Visual Search checkpoint.');
    }
    return VisualSearchSession(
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
  final VisualSearchTier tier;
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
  VisualSearchRun replay() {
    final run = VisualSearchRun(VisualSearchDeck(seed: seed, tier: tier));
    for (var index = 0; index < actions.length; index++) {
      if (!run.apply(actions[index])) {
        throw const FormatException('Invalid Visual Search action history.');
      }
    }
    return run;
  }

  VisualSearchSession advance(String action, int at, int measuredMs) {
    final run = replay();
    if (!run.apply(action)) throw const VisualSearchConflict();
    return VisualSearchSession(
      id: id,
      seed: seed,
      tier: tier,
      actions: actions + action,
      activeMs: _checkedTime(measuredMs),
      completedMs: run.complete ? at : null,
    );
  }

  VisualSearchSession withActiveTime(int measuredMs) => VisualSearchSession(
    id: id,
    seed: seed,
    tier: tier,
    actions: actions,
    activeMs: _checkedTime(measuredMs),
  );

  int _checkedTime(int measuredMs) {
    if (completedMs != null || measuredMs < activeMs) {
      throw const VisualSearchConflict();
    }
    return measuredMs;
  }

  @override
  bool isPrefixOf(VisualSearchSession other) =>
      id == other.id &&
      seed == other.seed &&
      tier == other.tier &&
      other.actions.startsWith(actions);

  @override
  Map<String, Object?> toRow() => {
    'game': VisualSearchDeck.gameId,
    'id': id,
    'seed': seed,
    'tier': tier.name,
    'actions': actions,
    'revision': revision,
    'generatorVersion': VisualSearchDeck.generatorVersion,
    'scoreVersion': VisualSearchRun.scoreVersion,
    'completedMs': completedMs,
    'activeMs': activeMs,
  };
}
