import '../framework/active_training_clock.dart';
import '../framework/choice_run.dart';
import '../framework/reference_session.dart';
import 'reading_sprint_rules.dart';

abstract interface class ReadingSprintStore {
  Future<ReadingSprintSession?> activeReadingSprint();
  Future<ReadingSprintSession?> latestReadingSprint();
  Future<ReadingSprintSession> startReadingSprint({
    required int seed,
    required ReadingSprintTier tier,
  });
  Future<ReadingSprintSession> saveReadingSprint(
    ReadingSprintSession previous,
    String action, {
    required int activeMs,
  });
  Future<ReadingSprintSession> saveReadingSprintTime(
    ReadingSprintSession previous,
    int activeMs,
  );
  Future<void> discardReadingSprint(ReadingSprintSession session);
}

final class ReadingSprintConflict implements Exception {
  const ReadingSprintConflict();
}

final class ReadingSprintSession
    implements
        OrderedReferenceSession<ReadingSprintSession>,
        RoundCheckpoint<ReadingSprintRun> {
  ReadingSprintSession({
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
        seed > ReadingSprintDeck.maxSeed ||
        actions.length > 2 * tier.rounds ||
        activeMs < 0 ||
        activeMs > ActiveTrainingClock.maxMilliseconds ||
        (completion != null &&
            (completion < 0 || completion > 253402300799999)) ||
        replay().complete != (completion != null)) {
      throw const FormatException('Invalid Reading Sprint checkpoint.');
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

  factory ReadingSprintSession.decode(Map<String, dynamic> row) {
    final id = row['id'];
    final seed = row['seed'];
    final tier = ReadingSprintTier.values
        .where((tier) => tier.name == row['tier'])
        .firstOrNull;
    final actions = row['actions'];
    final time = row['activeMs'];
    final completion = row['completedMs'];
    if (row.length != _fields.length ||
        !_fields.every(row.containsKey) ||
        row['game'] != ReadingSprintDeck.gameId ||
        row['generatorVersion'] != ReadingSprintDeck.generatorVersion ||
        row['scoreVersion'] != ReadingSprintRun.scoreVersion ||
        id is! String ||
        seed is! int ||
        tier == null ||
        actions is! String ||
        row['revision'] is! int ||
        row['revision'] != actions.length ||
        time is! int ||
        (completion != null && completion is! int)) {
      throw const FormatException('Unsupported Reading Sprint checkpoint.');
    }
    return ReadingSprintSession(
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
  final ReadingSprintTier tier;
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
  ReadingSprintRun replay() {
    final run = ReadingSprintRun(ReadingSprintDeck(seed: seed, tier: tier));
    for (var index = 0; index < actions.length; index++) {
      if (!run.apply(actions[index])) {
        throw const FormatException('Invalid Reading Sprint action history.');
      }
    }
    return run;
  }

  ReadingSprintSession advance(String action, int at, int measuredMs) {
    final run = replay();
    if (!run.apply(action)) throw const ReadingSprintConflict();
    return ReadingSprintSession(
      id: id,
      seed: seed,
      tier: tier,
      actions: actions + action,
      activeMs: _checkedTime(measuredMs),
      completedMs: run.complete ? at : null,
    );
  }

  ReadingSprintSession withActiveTime(int measuredMs) => ReadingSprintSession(
    id: id,
    seed: seed,
    tier: tier,
    actions: actions,
    activeMs: _checkedTime(measuredMs),
  );

  int _checkedTime(int measuredMs) {
    if (completedMs != null || measuredMs < activeMs) {
      throw const ReadingSprintConflict();
    }
    return measuredMs;
  }

  @override
  bool isPrefixOf(ReadingSprintSession other) =>
      id == other.id &&
      seed == other.seed &&
      tier == other.tier &&
      other.actions.startsWith(actions);

  @override
  Map<String, Object?> toRow() => {
    'game': ReadingSprintDeck.gameId,
    'id': id,
    'seed': seed,
    'tier': tier.name,
    'actions': actions,
    'revision': revision,
    'generatorVersion': ReadingSprintDeck.generatorVersion,
    'scoreVersion': ReadingSprintRun.scoreVersion,
    'completedMs': completedMs,
    'activeMs': activeMs,
  };
}
