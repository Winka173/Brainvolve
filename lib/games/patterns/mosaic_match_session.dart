import '../framework/active_training_clock.dart';
import '../framework/choice_run.dart';
import '../framework/reference_session.dart';
import 'mosaic_match_rules.dart';

abstract interface class MosaicMatchStore {
  Future<MosaicMatchSession?> activeMosaicMatch();
  Future<MosaicMatchSession?> latestMosaicMatch();
  Future<MosaicMatchSession> startMosaicMatch({
    required int seed,
    required MosaicMatchTier tier,
  });
  Future<MosaicMatchSession> saveMosaicMatch(
    MosaicMatchSession previous,
    String action, {
    required int activeMs,
  });
  Future<MosaicMatchSession> saveMosaicMatchTime(
    MosaicMatchSession previous,
    int activeMs,
  );
  Future<void> discardMosaicMatch(MosaicMatchSession session);
}

final class MosaicMatchConflict implements Exception {
  const MosaicMatchConflict();
}

final class MosaicMatchSession
    implements
        OrderedReferenceSession<MosaicMatchSession>,
        RoundCheckpoint<MosaicMatchRun> {
  MosaicMatchSession({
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
        seed > MosaicMatchDeck.maxSeed ||
        actions.length > maxActions(tier) ||
        activeMs < 0 ||
        activeMs > ActiveTrainingClock.maxMilliseconds ||
        (completion != null &&
            (completion < 0 || completion > 253402300799999)) ||
        replay().complete != (completion != null)) {
      throw const FormatException('Invalid Mosaic Match checkpoint.');
    }
  }

  /// Each puzzle allows the edit budget, a check and an advance.
  static int maxActions(MosaicMatchTier tier) =>
      tier.rounds * (MosaicMatchRun.editLimit + 2) - 1;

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

  factory MosaicMatchSession.decode(Map<String, dynamic> row) {
    final id = row['id'];
    final seed = row['seed'];
    final tier = MosaicMatchTier.values
        .where((tier) => tier.name == row['tier'])
        .firstOrNull;
    final actions = row['actions'];
    final time = row['activeMs'];
    final completion = row['completedMs'];
    if (row.length != _fields.length ||
        !_fields.every(row.containsKey) ||
        row['game'] != MosaicMatchDeck.gameId ||
        row['generatorVersion'] != MosaicMatchDeck.generatorVersion ||
        row['scoreVersion'] != MosaicMatchRun.scoreVersion ||
        id is! String ||
        seed is! int ||
        tier == null ||
        actions is! String ||
        row['revision'] is! int ||
        row['revision'] != actions.length ||
        time is! int ||
        (completion != null && completion is! int)) {
      throw const FormatException('Unsupported Mosaic Match checkpoint.');
    }
    return MosaicMatchSession(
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
  final MosaicMatchTier tier;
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
  MosaicMatchRun replay() {
    final run = MosaicMatchRun(MosaicMatchDeck(seed: seed, tier: tier));
    for (var index = 0; index < actions.length; index++) {
      if (!run.apply(actions[index])) {
        throw const FormatException('Invalid Mosaic Match action history.');
      }
    }
    return run;
  }

  MosaicMatchSession advance(String action, int at, int measuredMs) {
    final run = replay();
    if (!run.apply(action)) throw const MosaicMatchConflict();
    return MosaicMatchSession(
      id: id,
      seed: seed,
      tier: tier,
      actions: actions + action,
      activeMs: _checkedTime(measuredMs),
      completedMs: run.complete ? at : null,
    );
  }

  MosaicMatchSession withActiveTime(int measuredMs) => MosaicMatchSession(
    id: id,
    seed: seed,
    tier: tier,
    actions: actions,
    activeMs: _checkedTime(measuredMs),
  );

  int _checkedTime(int measuredMs) {
    if (completedMs != null || measuredMs < activeMs) {
      throw const MosaicMatchConflict();
    }
    return measuredMs;
  }

  @override
  bool isPrefixOf(MosaicMatchSession other) =>
      id == other.id &&
      seed == other.seed &&
      tier == other.tier &&
      other.actions.startsWith(actions);

  @override
  Map<String, Object?> toRow() => {
    'game': MosaicMatchDeck.gameId,
    'id': id,
    'seed': seed,
    'tier': tier.name,
    'actions': actions,
    'revision': revision,
    'generatorVersion': MosaicMatchDeck.generatorVersion,
    'scoreVersion': MosaicMatchRun.scoreVersion,
    'completedMs': completedMs,
    'activeMs': activeMs,
  };
}
