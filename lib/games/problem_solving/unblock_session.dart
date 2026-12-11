import '../framework/active_training_clock.dart';
import '../framework/choice_run.dart';
import '../framework/reference_session.dart';
import 'unblock_rules.dart';

abstract interface class UnblockStore {
  Future<UnblockSession?> activeUnblock();
  Future<UnblockSession?> latestUnblock();
  Future<UnblockSession> startUnblock({
    required int seed,
    required UnblockTier tier,
  });
  Future<UnblockSession> saveUnblock(
    UnblockSession previous,
    String action, {
    required int activeMs,
  });
  Future<UnblockSession> saveUnblockTime(UnblockSession previous, int activeMs);
  Future<void> discardUnblock(UnblockSession session);
}

final class UnblockConflict implements Exception {
  const UnblockConflict();
}

final class UnblockSession
    implements
        OrderedReferenceSession<UnblockSession>,
        RoundCheckpoint<UnblockRun> {
  UnblockSession({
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
        seed > UnblockDeck.maxSeed ||
        actions.length > maxActions(tier) ||
        activeMs < 0 ||
        activeMs > ActiveTrainingClock.maxMilliseconds ||
        (completion != null &&
            (completion < 0 || completion > 253402300799999)) ||
        replay().complete != (completion != null)) {
      throw const FormatException('Invalid Unblock checkpoint.');
    }
  }

  /// Each puzzle allows the edit budget, a check and an advance.
  static int maxActions(UnblockTier tier) =>
      tier.rounds * (UnblockRun.editLimit + 2) - 1;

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

  factory UnblockSession.decode(Map<String, dynamic> row) {
    final id = row['id'];
    final seed = row['seed'];
    final tier = UnblockTier.values
        .where((tier) => tier.name == row['tier'])
        .firstOrNull;
    final actions = row['actions'];
    final time = row['activeMs'];
    final completion = row['completedMs'];
    if (row.length != _fields.length ||
        !_fields.every(row.containsKey) ||
        row['game'] != UnblockDeck.gameId ||
        row['generatorVersion'] != UnblockDeck.generatorVersion ||
        row['scoreVersion'] != UnblockRun.scoreVersion ||
        id is! String ||
        seed is! int ||
        tier == null ||
        actions is! String ||
        row['revision'] is! int ||
        row['revision'] != actions.length ||
        time is! int ||
        (completion != null && completion is! int)) {
      throw const FormatException('Unsupported Unblock checkpoint.');
    }
    return UnblockSession(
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
  final UnblockTier tier;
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
  UnblockRun replay() {
    final run = UnblockRun(UnblockDeck(seed: seed, tier: tier));
    for (var index = 0; index < actions.length; index++) {
      if (!run.apply(actions[index])) {
        throw const FormatException('Invalid Unblock action history.');
      }
    }
    return run;
  }

  UnblockSession advance(String action, int at, int measuredMs) {
    final run = replay();
    if (!run.apply(action)) throw const UnblockConflict();
    return UnblockSession(
      id: id,
      seed: seed,
      tier: tier,
      actions: actions + action,
      activeMs: _checkedTime(measuredMs),
      completedMs: run.complete ? at : null,
    );
  }

  UnblockSession withActiveTime(int measuredMs) => UnblockSession(
    id: id,
    seed: seed,
    tier: tier,
    actions: actions,
    activeMs: _checkedTime(measuredMs),
  );

  int _checkedTime(int measuredMs) {
    if (completedMs != null || measuredMs < activeMs) {
      throw const UnblockConflict();
    }
    return measuredMs;
  }

  @override
  bool isPrefixOf(UnblockSession other) =>
      id == other.id &&
      seed == other.seed &&
      tier == other.tier &&
      other.actions.startsWith(actions);

  @override
  Map<String, Object?> toRow() => {
    'game': UnblockDeck.gameId,
    'id': id,
    'seed': seed,
    'tier': tier.name,
    'actions': actions,
    'revision': revision,
    'generatorVersion': UnblockDeck.generatorVersion,
    'scoreVersion': UnblockRun.scoreVersion,
    'completedMs': completedMs,
    'activeMs': activeMs,
  };
}
