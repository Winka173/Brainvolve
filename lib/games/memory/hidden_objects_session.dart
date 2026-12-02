import '../framework/active_training_clock.dart';
import '../framework/choice_run.dart';
import '../framework/reference_session.dart';
import 'hidden_objects_rules.dart';

abstract interface class HiddenObjectsStore {
  Future<HiddenObjectsSession?> activeHiddenObjects();
  Future<HiddenObjectsSession?> latestHiddenObjects();
  Future<HiddenObjectsSession> startHiddenObjects({
    required int seed,
    required HiddenObjectsTier tier,
  });
  Future<HiddenObjectsSession> saveHiddenObjects(
    HiddenObjectsSession previous,
    String action, {
    required int activeMs,
  });
  Future<HiddenObjectsSession> saveHiddenObjectsTime(
    HiddenObjectsSession previous,
    int activeMs,
  );
  Future<void> discardHiddenObjects(HiddenObjectsSession session);
}

final class HiddenObjectsConflict implements Exception {
  const HiddenObjectsConflict();
}

final class HiddenObjectsSession
    implements
        OrderedReferenceSession<HiddenObjectsSession>,
        RoundCheckpoint<HiddenObjectsRun> {
  HiddenObjectsSession({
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
        seed > HiddenObjectsDeck.maxSeed ||
        actions.length > maxActions ||
        activeMs < 0 ||
        activeMs > ActiveTrainingClock.maxMilliseconds ||
        (completion != null &&
            (completion < 0 || completion > 253402300799999)) ||
        replay().complete != (completion != null)) {
      throw const FormatException('Invalid Hidden Objects checkpoint.');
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

  factory HiddenObjectsSession.decode(Map<String, dynamic> row) {
    final id = row['id'];
    final seed = row['seed'];
    final tier = HiddenObjectsTier.values
        .where((tier) => tier.name == row['tier'])
        .firstOrNull;
    final actions = row['actions'];
    final time = row['activeMs'];
    final completion = row['completedMs'];
    if (row.length != _fields.length ||
        !_fields.every(row.containsKey) ||
        row['game'] != HiddenObjectsDeck.gameId ||
        row['generatorVersion'] != HiddenObjectsDeck.generatorVersion ||
        row['scoreVersion'] != HiddenObjectsRun.scoreVersion ||
        id is! String ||
        seed is! int ||
        tier == null ||
        actions is! String ||
        row['revision'] is! int ||
        row['revision'] != actions.length ||
        time is! int ||
        (completion != null && completion is! int)) {
      throw const FormatException('Unsupported Hidden Objects checkpoint.');
    }
    return HiddenObjectsSession(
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
  final HiddenObjectsTier tier;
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
  HiddenObjectsRun replay() {
    final run = HiddenObjectsRun(HiddenObjectsDeck(seed: seed, tier: tier));
    for (var index = 0; index < actions.length; index++) {
      if (!run.apply(actions[index])) {
        throw const FormatException('Invalid Hidden Objects action history.');
      }
    }
    return run;
  }

  HiddenObjectsSession advance(String action, int at, int measuredMs) {
    final run = replay();
    if (!canEdit || !run.apply(action)) throw const HiddenObjectsConflict();
    return HiddenObjectsSession(
      id: id,
      seed: seed,
      tier: tier,
      actions: actions + action,
      activeMs: _checkedTime(measuredMs),
      completedMs: run.complete ? at : null,
    );
  }

  HiddenObjectsSession withActiveTime(int measuredMs) => HiddenObjectsSession(
    id: id,
    seed: seed,
    tier: tier,
    actions: actions,
    activeMs: _checkedTime(measuredMs),
  );

  int _checkedTime(int measuredMs) {
    if (completedMs != null || measuredMs < activeMs) {
      throw const HiddenObjectsConflict();
    }
    return measuredMs;
  }

  @override
  bool isPrefixOf(HiddenObjectsSession other) =>
      id == other.id &&
      seed == other.seed &&
      tier == other.tier &&
      other.actions.startsWith(actions);

  @override
  Map<String, Object?> toRow() => {
    'game': HiddenObjectsDeck.gameId,
    'id': id,
    'seed': seed,
    'tier': tier.name,
    'actions': actions,
    'revision': revision,
    'generatorVersion': HiddenObjectsDeck.generatorVersion,
    'scoreVersion': HiddenObjectsRun.scoreVersion,
    'completedMs': completedMs,
    'activeMs': activeMs,
  };
}
