import '../framework/active_training_clock.dart';
import '../framework/choice_run.dart';
import '../framework/reference_session.dart';
import 'missing_number_rules.dart';

abstract interface class MissingNumberStore {
  Future<MissingNumberSession?> activeMissingNumber();
  Future<MissingNumberSession?> latestMissingNumber();
  Future<MissingNumberSession> startMissingNumber({
    required int seed,
    required MissingNumberTier tier,
  });
  Future<MissingNumberSession> saveMissingNumber(
    MissingNumberSession previous,
    String action, {
    required int activeMs,
  });
  Future<MissingNumberSession> saveMissingNumberTime(
    MissingNumberSession previous,
    int activeMs,
  );
  Future<void> discardMissingNumber(MissingNumberSession session);
}

final class MissingNumberConflict implements Exception {
  const MissingNumberConflict();
}

final class MissingNumberSession
    implements
        OrderedReferenceSession<MissingNumberSession>,
        RoundCheckpoint<MissingNumberRun> {
  MissingNumberSession({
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
        seed > MissingNumberDeck.maxSeed ||
        actions.length > 2048 ||
        activeMs < 0 ||
        activeMs > ActiveTrainingClock.maxMilliseconds ||
        (completion != null &&
            (completion < 0 || completion > 253402300799999)) ||
        replay().complete != (completion != null)) {
      throw const FormatException('Invalid Missing Number checkpoint.');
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

  factory MissingNumberSession.decode(Map<String, dynamic> row) {
    final id = row['id'];
    final seed = row['seed'];
    final tier = MissingNumberTier.values
        .where((tier) => tier.name == row['tier'])
        .firstOrNull;
    final actions = row['actions'];
    final time = row['activeMs'];
    final completion = row['completedMs'];
    if (row.length != _fields.length ||
        !_fields.every(row.containsKey) ||
        row['game'] != MissingNumberDeck.gameId ||
        row['generatorVersion'] != MissingNumberDeck.generatorVersion ||
        row['scoreVersion'] != MissingNumberRun.scoreVersion ||
        id is! String ||
        seed is! int ||
        tier == null ||
        actions is! String ||
        row['revision'] is! int ||
        row['revision'] != actions.length ||
        time is! int ||
        (completion != null && completion is! int)) {
      throw const FormatException('Unsupported Missing Number checkpoint.');
    }
    return MissingNumberSession(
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
  final MissingNumberTier tier;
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
  MissingNumberRun replay() {
    final run = MissingNumberRun(MissingNumberDeck(seed: seed, tier: tier));
    for (var index = 0; index < actions.length; index++) {
      if (!run.apply(actions[index])) {
        throw const FormatException('Invalid Missing Number action history.');
      }
    }
    return run;
  }

  MissingNumberSession advance(String action, int at, int measuredMs) {
    final run = replay();
    if (!run.apply(action)) throw const MissingNumberConflict();
    return MissingNumberSession(
      id: id,
      seed: seed,
      tier: tier,
      actions: actions + action,
      activeMs: _checkedTime(measuredMs),
      completedMs: run.complete ? at : null,
    );
  }

  MissingNumberSession withActiveTime(int measuredMs) => MissingNumberSession(
    id: id,
    seed: seed,
    tier: tier,
    actions: actions,
    activeMs: _checkedTime(measuredMs),
  );

  int _checkedTime(int measuredMs) {
    if (completedMs != null || measuredMs < activeMs) {
      throw const MissingNumberConflict();
    }
    return measuredMs;
  }

  @override
  bool isPrefixOf(MissingNumberSession other) =>
      id == other.id &&
      seed == other.seed &&
      tier == other.tier &&
      other.actions.startsWith(actions);

  @override
  Map<String, Object?> toRow() => {
    'game': MissingNumberDeck.gameId,
    'id': id,
    'seed': seed,
    'tier': tier.name,
    'actions': actions,
    'revision': revision,
    'generatorVersion': MissingNumberDeck.generatorVersion,
    'scoreVersion': MissingNumberRun.scoreVersion,
    'completedMs': completedMs,
    'activeMs': activeMs,
  };
}
