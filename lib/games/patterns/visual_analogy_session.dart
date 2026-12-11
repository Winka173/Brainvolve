import '../framework/active_training_clock.dart';
import '../framework/choice_run.dart';
import '../framework/reference_session.dart';
import 'visual_analogy_rules.dart';

abstract interface class VisualAnalogyStore {
  Future<VisualAnalogySession?> activeVisualAnalogy();
  Future<VisualAnalogySession?> latestVisualAnalogy();
  Future<VisualAnalogySession> startVisualAnalogy({
    required int seed,
    required VisualAnalogyTier tier,
  });
  Future<VisualAnalogySession> saveVisualAnalogy(
    VisualAnalogySession previous,
    String action, {
    required int activeMs,
  });
  Future<VisualAnalogySession> saveVisualAnalogyTime(
    VisualAnalogySession previous,
    int activeMs,
  );
  Future<void> discardVisualAnalogy(VisualAnalogySession session);
}

final class VisualAnalogyConflict implements Exception {
  const VisualAnalogyConflict();
}

final class VisualAnalogySession
    implements
        OrderedReferenceSession<VisualAnalogySession>,
        RoundCheckpoint<VisualAnalogyRun> {
  VisualAnalogySession({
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
        seed > VisualAnalogyDeck.maxSeed ||
        actions.length > 2 * tier.rounds - 1 ||
        activeMs < 0 ||
        activeMs > ActiveTrainingClock.maxMilliseconds ||
        (completion != null &&
            (completion < 0 || completion > 253402300799999)) ||
        replay().complete != (completion != null)) {
      throw const FormatException('Invalid Visual Analogy checkpoint.');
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

  factory VisualAnalogySession.decode(Map<String, dynamic> row) {
    final id = row['id'];
    final seed = row['seed'];
    final tier = VisualAnalogyTier.values
        .where((tier) => tier.name == row['tier'])
        .firstOrNull;
    final actions = row['actions'];
    final time = row['activeMs'];
    final completion = row['completedMs'];
    if (row.length != _fields.length ||
        !_fields.every(row.containsKey) ||
        row['game'] != VisualAnalogyDeck.gameId ||
        row['generatorVersion'] != VisualAnalogyDeck.generatorVersion ||
        row['scoreVersion'] != VisualAnalogyRun.scoreVersion ||
        id is! String ||
        seed is! int ||
        tier == null ||
        actions is! String ||
        row['revision'] is! int ||
        row['revision'] != actions.length ||
        time is! int ||
        (completion != null && completion is! int)) {
      throw const FormatException('Unsupported Visual Analogy checkpoint.');
    }
    return VisualAnalogySession(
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
  final VisualAnalogyTier tier;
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
  VisualAnalogyRun replay() {
    final run = VisualAnalogyRun(VisualAnalogyDeck(seed: seed, tier: tier));
    for (var index = 0; index < actions.length; index++) {
      if (!run.apply(actions[index])) {
        throw const FormatException('Invalid Visual Analogy action history.');
      }
    }
    return run;
  }

  VisualAnalogySession advance(String action, int at, int measuredMs) {
    final run = replay();
    if (!run.apply(action)) throw const VisualAnalogyConflict();
    return VisualAnalogySession(
      id: id,
      seed: seed,
      tier: tier,
      actions: actions + action,
      activeMs: _checkedTime(measuredMs),
      completedMs: run.complete ? at : null,
    );
  }

  VisualAnalogySession withActiveTime(int measuredMs) => VisualAnalogySession(
    id: id,
    seed: seed,
    tier: tier,
    actions: actions,
    activeMs: _checkedTime(measuredMs),
  );

  int _checkedTime(int measuredMs) {
    if (completedMs != null || measuredMs < activeMs) {
      throw const VisualAnalogyConflict();
    }
    return measuredMs;
  }

  @override
  bool isPrefixOf(VisualAnalogySession other) =>
      id == other.id &&
      seed == other.seed &&
      tier == other.tier &&
      other.actions.startsWith(actions);

  @override
  Map<String, Object?> toRow() => {
    'game': VisualAnalogyDeck.gameId,
    'id': id,
    'seed': seed,
    'tier': tier.name,
    'actions': actions,
    'revision': revision,
    'generatorVersion': VisualAnalogyDeck.generatorVersion,
    'scoreVersion': VisualAnalogyRun.scoreVersion,
    'completedMs': completedMs,
    'activeMs': activeMs,
  };
}
