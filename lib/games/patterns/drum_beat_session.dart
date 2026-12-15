import '../framework/active_training_clock.dart';
import '../framework/choice_run.dart';
import '../framework/reference_session.dart';
import 'drum_beat_rules.dart';

abstract interface class DrumBeatStore {
  Future<DrumBeatSession?> activeDrumBeat();
  Future<DrumBeatSession?> latestDrumBeat();
  Future<DrumBeatSession> startDrumBeat({
    required int seed,
    required DrumBeatTier tier,
  });
  Future<DrumBeatSession> saveDrumBeat(
    DrumBeatSession previous,
    String action, {
    required int activeMs,
  });
  Future<DrumBeatSession> saveDrumBeatTime(
    DrumBeatSession previous,
    int activeMs,
  );
  Future<void> discardDrumBeat(DrumBeatSession session);
}

final class DrumBeatConflict implements Exception {
  const DrumBeatConflict();
}

final class DrumBeatSession
    implements
        OrderedReferenceSession<DrumBeatSession>,
        RoundCheckpoint<DrumBeatRun> {
  DrumBeatSession({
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
        seed > DrumBeatDeck.maxSeed ||
        actions.length > maxActions(tier) ||
        activeMs < 0 ||
        activeMs > ActiveTrainingClock.maxMilliseconds ||
        (completion != null &&
            (completion < 0 || completion > 253402300799999)) ||
        replay().complete != (completion != null)) {
      throw const FormatException('Invalid Drum Beat checkpoint.');
    }
  }

  /// Each puzzle allows the edit budget, a check and an advance.
  static int maxActions(DrumBeatTier tier) => tier.rounds * (tier.notes + 1);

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

  factory DrumBeatSession.decode(Map<String, dynamic> row) {
    final id = row['id'];
    final seed = row['seed'];
    final tier = DrumBeatTier.values
        .where((tier) => tier.name == row['tier'])
        .firstOrNull;
    final actions = row['actions'];
    final time = row['activeMs'];
    final completion = row['completedMs'];
    if (row.length != _fields.length ||
        !_fields.every(row.containsKey) ||
        row['game'] != DrumBeatDeck.gameId ||
        row['generatorVersion'] != DrumBeatDeck.generatorVersion ||
        row['scoreVersion'] != drumBeatScoreVersion ||
        id is! String ||
        seed is! int ||
        tier == null ||
        actions is! String ||
        row['revision'] is! int ||
        row['revision'] != actions.length ||
        time is! int ||
        (completion != null && completion is! int)) {
      throw const FormatException('Unsupported Drum Beat checkpoint.');
    }
    return DrumBeatSession(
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
  final DrumBeatTier tier;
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
  DrumBeatRun replay() {
    final run = DrumBeatRun(DrumBeatDeck(seed: seed, tier: tier));
    for (var index = 0; index < actions.length; index++) {
      if (!run.apply(actions[index])) {
        throw const FormatException('Invalid Drum Beat action history.');
      }
    }
    return run;
  }

  DrumBeatSession advance(String action, int at, int measuredMs) {
    final run = replay();
    if (!run.apply(action)) throw const DrumBeatConflict();
    return DrumBeatSession(
      id: id,
      seed: seed,
      tier: tier,
      actions: actions + action,
      activeMs: _checkedTime(measuredMs),
      completedMs: run.complete ? at : null,
    );
  }

  DrumBeatSession withActiveTime(int measuredMs) => DrumBeatSession(
    id: id,
    seed: seed,
    tier: tier,
    actions: actions,
    activeMs: _checkedTime(measuredMs),
  );

  int _checkedTime(int measuredMs) {
    if (completedMs != null || measuredMs < activeMs) {
      throw const DrumBeatConflict();
    }
    return measuredMs;
  }

  @override
  bool isPrefixOf(DrumBeatSession other) =>
      id == other.id &&
      seed == other.seed &&
      tier == other.tier &&
      other.actions.startsWith(actions);

  @override
  Map<String, Object?> toRow() => {
    'game': DrumBeatDeck.gameId,
    'id': id,
    'seed': seed,
    'tier': tier.name,
    'actions': actions,
    'revision': revision,
    'generatorVersion': DrumBeatDeck.generatorVersion,
    'scoreVersion': drumBeatScoreVersion,
    'completedMs': completedMs,
    'activeMs': activeMs,
  };
}
