import '../framework/active_training_clock.dart';
import '../framework/choice_run.dart';
import '../framework/reference_session.dart';
import 'reading_comprehension_rules.dart';

abstract interface class ReadingComprehensionStore {
  Future<ReadingComprehensionSession?> activeReadingComprehension();
  Future<ReadingComprehensionSession?> latestReadingComprehension();
  Future<ReadingComprehensionSession> startReadingComprehension({
    required int seed,
    required ReadingComprehensionTier tier,
  });
  Future<ReadingComprehensionSession> saveReadingComprehension(
    ReadingComprehensionSession previous,
    String action, {
    required int activeMs,
  });
  Future<ReadingComprehensionSession> saveReadingComprehensionTime(
    ReadingComprehensionSession previous,
    int activeMs,
  );
  Future<void> discardReadingComprehension(ReadingComprehensionSession session);
}

final class ReadingComprehensionConflict implements Exception {
  const ReadingComprehensionConflict();
}

final class ReadingComprehensionSession
    implements
        OrderedReferenceSession<ReadingComprehensionSession>,
        RoundCheckpoint<ReadingComprehensionRun> {
  ReadingComprehensionSession({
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
        seed > ReadingComprehensionDeck.maxSeed ||
        actions.length > 2 * tier.rounds ||
        activeMs < 0 ||
        activeMs > ActiveTrainingClock.maxMilliseconds ||
        (completion != null &&
            (completion < 0 || completion > 253402300799999)) ||
        replay().complete != (completion != null)) {
      throw const FormatException('Invalid Reading Comprehension checkpoint.');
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

  factory ReadingComprehensionSession.decode(Map<String, dynamic> row) {
    final id = row['id'];
    final seed = row['seed'];
    final tier = ReadingComprehensionTier.values
        .where((tier) => tier.name == row['tier'])
        .firstOrNull;
    final actions = row['actions'];
    final time = row['activeMs'];
    final completion = row['completedMs'];
    if (row.length != _fields.length ||
        !_fields.every(row.containsKey) ||
        row['game'] != ReadingComprehensionDeck.gameId ||
        row['generatorVersion'] != ReadingComprehensionDeck.generatorVersion ||
        row['scoreVersion'] != ReadingComprehensionRun.scoreVersion ||
        id is! String ||
        seed is! int ||
        tier == null ||
        actions is! String ||
        row['revision'] is! int ||
        row['revision'] != actions.length ||
        time is! int ||
        (completion != null && completion is! int)) {
      throw const FormatException(
        'Unsupported Reading Comprehension checkpoint.',
      );
    }
    return ReadingComprehensionSession(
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
  final ReadingComprehensionTier tier;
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
  ReadingComprehensionRun replay() {
    final run = ReadingComprehensionRun(
      ReadingComprehensionDeck(seed: seed, tier: tier),
    );
    for (var index = 0; index < actions.length; index++) {
      if (!run.apply(actions[index])) {
        throw const FormatException(
          'Invalid Reading Comprehension action history.',
        );
      }
    }
    return run;
  }

  ReadingComprehensionSession advance(String action, int at, int measuredMs) {
    final run = replay();
    if (!run.apply(action)) throw const ReadingComprehensionConflict();
    return ReadingComprehensionSession(
      id: id,
      seed: seed,
      tier: tier,
      actions: actions + action,
      activeMs: _checkedTime(measuredMs),
      completedMs: run.complete ? at : null,
    );
  }

  ReadingComprehensionSession withActiveTime(int measuredMs) =>
      ReadingComprehensionSession(
        id: id,
        seed: seed,
        tier: tier,
        actions: actions,
        activeMs: _checkedTime(measuredMs),
      );

  int _checkedTime(int measuredMs) {
    if (completedMs != null || measuredMs < activeMs) {
      throw const ReadingComprehensionConflict();
    }
    return measuredMs;
  }

  @override
  bool isPrefixOf(ReadingComprehensionSession other) =>
      id == other.id &&
      seed == other.seed &&
      tier == other.tier &&
      other.actions.startsWith(actions);

  @override
  Map<String, Object?> toRow() => {
    'game': ReadingComprehensionDeck.gameId,
    'id': id,
    'seed': seed,
    'tier': tier.name,
    'actions': actions,
    'revision': revision,
    'generatorVersion': ReadingComprehensionDeck.generatorVersion,
    'scoreVersion': ReadingComprehensionRun.scoreVersion,
    'completedMs': completedMs,
    'activeMs': activeMs,
  };
}
