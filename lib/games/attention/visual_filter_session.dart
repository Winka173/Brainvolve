import '../framework/active_training_clock.dart';
import '../framework/choice_run.dart';
import '../framework/reference_session.dart';
import 'visual_filter_rules.dart';

abstract interface class VisualFilterStore {
  Future<VisualFilterSession?> activeVisualFilter();
  Future<VisualFilterSession?> latestVisualFilter();
  Future<VisualFilterSession> startVisualFilter({
    required int seed,
    required VisualFilterTier tier,
  });
  Future<VisualFilterSession> saveVisualFilter(
    VisualFilterSession previous,
    String action, {
    required int activeMs,
  });
  Future<VisualFilterSession> saveVisualFilterTime(
    VisualFilterSession previous,
    int activeMs,
  );
  Future<void> discardVisualFilter(VisualFilterSession session);
}

final class VisualFilterConflict implements Exception {
  const VisualFilterConflict();
}

final class VisualFilterSession
    implements
        OrderedReferenceSession<VisualFilterSession>,
        RoundCheckpoint<VisualFilterRun> {
  VisualFilterSession({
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
        seed > VisualFilterDeck.maxSeed ||
        actions.length > 1024 ||
        activeMs < 0 ||
        activeMs > ActiveTrainingClock.maxMilliseconds ||
        (completion != null &&
            (completion < 0 || completion > 253402300799999)) ||
        replay().complete != (completion != null)) {
      throw const FormatException('Invalid Visual Filter checkpoint.');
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

  factory VisualFilterSession.decode(Map<String, dynamic> row) {
    final id = row['id'];
    final seed = row['seed'];
    final tier = VisualFilterTier.values
        .where((tier) => tier.name == row['tier'])
        .firstOrNull;
    final actions = row['actions'];
    final time = row['activeMs'];
    final completion = row['completedMs'];
    if (row.length != _fields.length ||
        !_fields.every(row.containsKey) ||
        row['game'] != VisualFilterDeck.gameId ||
        row['generatorVersion'] != VisualFilterDeck.generatorVersion ||
        row['scoreVersion'] != VisualFilterRun.scoreVersion ||
        id is! String ||
        seed is! int ||
        tier == null ||
        actions is! String ||
        row['revision'] is! int ||
        row['revision'] != actions.length ||
        time is! int ||
        (completion != null && completion is! int)) {
      throw const FormatException('Unsupported Visual Filter checkpoint.');
    }
    return VisualFilterSession(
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
  final VisualFilterTier tier;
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
  VisualFilterRun replay() {
    final run = VisualFilterRun(VisualFilterDeck(seed: seed, tier: tier));
    for (var index = 0; index < actions.length; index++) {
      if (!run.apply(actions[index])) {
        throw const FormatException('Invalid Visual Filter action history.');
      }
    }
    return run;
  }

  VisualFilterSession advance(String action, int at, int measuredMs) {
    final run = replay();
    if (!run.apply(action)) throw const VisualFilterConflict();
    return VisualFilterSession(
      id: id,
      seed: seed,
      tier: tier,
      actions: actions + action,
      activeMs: _checkedTime(measuredMs),
      completedMs: run.complete ? at : null,
    );
  }

  VisualFilterSession withActiveTime(int measuredMs) => VisualFilterSession(
    id: id,
    seed: seed,
    tier: tier,
    actions: actions,
    activeMs: _checkedTime(measuredMs),
  );

  int _checkedTime(int measuredMs) {
    if (completedMs != null || measuredMs < activeMs) {
      throw const VisualFilterConflict();
    }
    return measuredMs;
  }

  @override
  bool isPrefixOf(VisualFilterSession other) =>
      id == other.id &&
      seed == other.seed &&
      tier == other.tier &&
      other.actions.startsWith(actions);

  @override
  Map<String, Object?> toRow() => {
    'game': VisualFilterDeck.gameId,
    'id': id,
    'seed': seed,
    'tier': tier.name,
    'actions': actions,
    'revision': revision,
    'generatorVersion': VisualFilterDeck.generatorVersion,
    'scoreVersion': VisualFilterRun.scoreVersion,
    'completedMs': completedMs,
    'activeMs': activeMs,
  };
}
