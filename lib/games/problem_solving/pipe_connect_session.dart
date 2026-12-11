import '../framework/active_training_clock.dart';
import '../framework/choice_run.dart';
import '../framework/reference_session.dart';
import 'pipe_connect_rules.dart';

abstract interface class PipeConnectStore {
  Future<PipeConnectSession?> activePipeConnect();
  Future<PipeConnectSession?> latestPipeConnect();
  Future<PipeConnectSession> startPipeConnect({
    required int seed,
    required PipeConnectTier tier,
  });
  Future<PipeConnectSession> savePipeConnect(
    PipeConnectSession previous,
    String action, {
    required int activeMs,
  });
  Future<PipeConnectSession> savePipeConnectTime(
    PipeConnectSession previous,
    int activeMs,
  );
  Future<void> discardPipeConnect(PipeConnectSession session);
}

final class PipeConnectConflict implements Exception {
  const PipeConnectConflict();
}

final class PipeConnectSession
    implements
        OrderedReferenceSession<PipeConnectSession>,
        RoundCheckpoint<PipeConnectRun> {
  PipeConnectSession({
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
        seed > PipeConnectDeck.maxSeed ||
        actions.length > maxActions(tier) ||
        activeMs < 0 ||
        activeMs > ActiveTrainingClock.maxMilliseconds ||
        (completion != null &&
            (completion < 0 || completion > 253402300799999)) ||
        replay().complete != (completion != null)) {
      throw const FormatException('Invalid Pipe Connect checkpoint.');
    }
  }

  /// Each puzzle allows the edit budget, a check and an advance.
  static int maxActions(PipeConnectTier tier) =>
      tier.rounds * (PipeConnectRun.editLimit + 2) - 1;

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

  factory PipeConnectSession.decode(Map<String, dynamic> row) {
    final id = row['id'];
    final seed = row['seed'];
    final tier = PipeConnectTier.values
        .where((tier) => tier.name == row['tier'])
        .firstOrNull;
    final actions = row['actions'];
    final time = row['activeMs'];
    final completion = row['completedMs'];
    if (row.length != _fields.length ||
        !_fields.every(row.containsKey) ||
        row['game'] != PipeConnectDeck.gameId ||
        row['generatorVersion'] != PipeConnectDeck.generatorVersion ||
        row['scoreVersion'] != PipeConnectRun.scoreVersion ||
        id is! String ||
        seed is! int ||
        tier == null ||
        actions is! String ||
        row['revision'] is! int ||
        row['revision'] != actions.length ||
        time is! int ||
        (completion != null && completion is! int)) {
      throw const FormatException('Unsupported Pipe Connect checkpoint.');
    }
    return PipeConnectSession(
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
  final PipeConnectTier tier;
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
  PipeConnectRun replay() {
    final run = PipeConnectRun(PipeConnectDeck(seed: seed, tier: tier));
    for (var index = 0; index < actions.length; index++) {
      if (!run.apply(actions[index])) {
        throw const FormatException('Invalid Pipe Connect action history.');
      }
    }
    return run;
  }

  PipeConnectSession advance(String action, int at, int measuredMs) {
    final run = replay();
    if (!run.apply(action)) throw const PipeConnectConflict();
    return PipeConnectSession(
      id: id,
      seed: seed,
      tier: tier,
      actions: actions + action,
      activeMs: _checkedTime(measuredMs),
      completedMs: run.complete ? at : null,
    );
  }

  PipeConnectSession withActiveTime(int measuredMs) => PipeConnectSession(
    id: id,
    seed: seed,
    tier: tier,
    actions: actions,
    activeMs: _checkedTime(measuredMs),
  );

  int _checkedTime(int measuredMs) {
    if (completedMs != null || measuredMs < activeMs) {
      throw const PipeConnectConflict();
    }
    return measuredMs;
  }

  @override
  bool isPrefixOf(PipeConnectSession other) =>
      id == other.id &&
      seed == other.seed &&
      tier == other.tier &&
      other.actions.startsWith(actions);

  @override
  Map<String, Object?> toRow() => {
    'game': PipeConnectDeck.gameId,
    'id': id,
    'seed': seed,
    'tier': tier.name,
    'actions': actions,
    'revision': revision,
    'generatorVersion': PipeConnectDeck.generatorVersion,
    'scoreVersion': PipeConnectRun.scoreVersion,
    'completedMs': completedMs,
    'activeMs': activeMs,
  };
}
