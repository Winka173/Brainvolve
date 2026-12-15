import '../framework/active_training_clock.dart';
import '../framework/choice_run.dart';
import '../framework/reference_session.dart';
import 'grid_puzzle.dart';
import 'mate_in_one_rules.dart';

abstract interface class MateInOneStore {
  Future<MateInOneSession?> activeMateInOne();
  Future<MateInOneSession?> latestMateInOne();
  Future<MateInOneSession> startMateInOne({
    required int seed,
    required MateInOneTier tier,
  });
  Future<MateInOneSession> saveMateInOne(
    MateInOneSession previous,
    String action, {
    required int activeMs,
  });
  Future<MateInOneSession> saveMateInOneTime(
    MateInOneSession previous,
    int activeMs,
  );
  Future<void> discardMateInOne(MateInOneSession session);
}

final class MateInOneConflict implements Exception {
  const MateInOneConflict();
}

final class MateInOneSession
    implements
        OrderedReferenceSession<MateInOneSession>,
        RoundCheckpoint<MateInOneRun> {
  MateInOneSession({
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
        seed > MateInOneDeck.maxSeed ||
        actions.length > maxActions(tier) ||
        activeMs < 0 ||
        activeMs > ActiveTrainingClock.maxMilliseconds ||
        (completion != null &&
            (completion < 0 || completion > 253402300799999)) ||
        replay().complete != (completion != null)) {
      throw const FormatException('Invalid Mate in One checkpoint.');
    }
  }

  /// Each puzzle allows the edit budget, a check and an advance.
  static int maxActions(MateInOneTier tier) =>
      tier.rounds * (GridPuzzleRun.maxEditsPerPuzzle + 2) - 1;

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

  factory MateInOneSession.decode(Map<String, dynamic> row) {
    final id = row['id'];
    final seed = row['seed'];
    final tier = MateInOneTier.values
        .where((tier) => tier.name == row['tier'])
        .firstOrNull;
    final actions = row['actions'];
    final time = row['activeMs'];
    final completion = row['completedMs'];
    if (row.length != _fields.length ||
        !_fields.every(row.containsKey) ||
        row['game'] != MateInOneDeck.gameId ||
        row['generatorVersion'] != MateInOneDeck.generatorVersion ||
        row['scoreVersion'] != mateInOneScoreVersion ||
        id is! String ||
        seed is! int ||
        tier == null ||
        actions is! String ||
        row['revision'] is! int ||
        row['revision'] != actions.length ||
        time is! int ||
        (completion != null && completion is! int)) {
      throw const FormatException('Unsupported Mate in One checkpoint.');
    }
    return MateInOneSession(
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
  final MateInOneTier tier;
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
  MateInOneRun replay() {
    final run = MateInOneRun(MateInOneDeck(seed: seed, tier: tier));
    for (var index = 0; index < actions.length; index++) {
      if (!run.apply(actions[index])) {
        throw const FormatException('Invalid Mate in One action history.');
      }
    }
    return run;
  }

  MateInOneSession advance(String action, int at, int measuredMs) {
    final run = replay();
    if (!run.apply(action)) throw const MateInOneConflict();
    return MateInOneSession(
      id: id,
      seed: seed,
      tier: tier,
      actions: actions + action,
      activeMs: _checkedTime(measuredMs),
      completedMs: run.complete ? at : null,
    );
  }

  MateInOneSession withActiveTime(int measuredMs) => MateInOneSession(
    id: id,
    seed: seed,
    tier: tier,
    actions: actions,
    activeMs: _checkedTime(measuredMs),
  );

  int _checkedTime(int measuredMs) {
    if (completedMs != null || measuredMs < activeMs) {
      throw const MateInOneConflict();
    }
    return measuredMs;
  }

  @override
  bool isPrefixOf(MateInOneSession other) =>
      id == other.id &&
      seed == other.seed &&
      tier == other.tier &&
      other.actions.startsWith(actions);

  @override
  Map<String, Object?> toRow() => {
    'game': MateInOneDeck.gameId,
    'id': id,
    'seed': seed,
    'tier': tier.name,
    'actions': actions,
    'revision': revision,
    'generatorVersion': MateInOneDeck.generatorVersion,
    'scoreVersion': mateInOneScoreVersion,
    'completedMs': completedMs,
    'activeMs': activeMs,
  };
}
