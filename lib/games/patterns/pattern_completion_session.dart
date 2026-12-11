import '../framework/active_training_clock.dart';
import '../framework/choice_run.dart';
import '../framework/reference_session.dart';
import 'pattern_completion_rules.dart';

abstract interface class PatternCompletionStore {
  Future<PatternCompletionSession?> activePatternCompletion();
  Future<PatternCompletionSession?> latestPatternCompletion();
  Future<PatternCompletionSession> startPatternCompletion({
    required int seed,
    required PatternCompletionTier tier,
  });
  Future<PatternCompletionSession> savePatternCompletion(
    PatternCompletionSession previous,
    String action, {
    required int activeMs,
  });
  Future<PatternCompletionSession> savePatternCompletionTime(
    PatternCompletionSession previous,
    int activeMs,
  );
  Future<void> discardPatternCompletion(PatternCompletionSession session);
}

final class PatternCompletionConflict implements Exception {
  const PatternCompletionConflict();
}

final class PatternCompletionSession
    implements
        OrderedReferenceSession<PatternCompletionSession>,
        RoundCheckpoint<PatternCompletionRun> {
  PatternCompletionSession({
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
        seed > PatternCompletionDeck.maxSeed ||
        actions.length > 2 * tier.rounds - 1 ||
        activeMs < 0 ||
        activeMs > ActiveTrainingClock.maxMilliseconds ||
        (completion != null &&
            (completion < 0 || completion > 253402300799999)) ||
        replay().complete != (completion != null)) {
      throw const FormatException('Invalid Pattern Completion checkpoint.');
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

  factory PatternCompletionSession.decode(Map<String, dynamic> row) {
    final id = row['id'];
    final seed = row['seed'];
    final tier = PatternCompletionTier.values
        .where((tier) => tier.name == row['tier'])
        .firstOrNull;
    final actions = row['actions'];
    final time = row['activeMs'];
    final completion = row['completedMs'];
    if (row.length != _fields.length ||
        !_fields.every(row.containsKey) ||
        row['game'] != PatternCompletionDeck.gameId ||
        row['generatorVersion'] != PatternCompletionDeck.generatorVersion ||
        row['scoreVersion'] != PatternCompletionRun.scoreVersion ||
        id is! String ||
        seed is! int ||
        tier == null ||
        actions is! String ||
        row['revision'] is! int ||
        row['revision'] != actions.length ||
        time is! int ||
        (completion != null && completion is! int)) {
      throw const FormatException('Unsupported Pattern Completion checkpoint.');
    }
    return PatternCompletionSession(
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
  final PatternCompletionTier tier;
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
  PatternCompletionRun replay() {
    final run = PatternCompletionRun(
      PatternCompletionDeck(seed: seed, tier: tier),
    );
    for (var index = 0; index < actions.length; index++) {
      if (!run.apply(actions[index])) {
        throw const FormatException(
          'Invalid Pattern Completion action history.',
        );
      }
    }
    return run;
  }

  PatternCompletionSession advance(String action, int at, int measuredMs) {
    final run = replay();
    if (!run.apply(action)) throw const PatternCompletionConflict();
    return PatternCompletionSession(
      id: id,
      seed: seed,
      tier: tier,
      actions: actions + action,
      activeMs: _checkedTime(measuredMs),
      completedMs: run.complete ? at : null,
    );
  }

  PatternCompletionSession withActiveTime(int measuredMs) =>
      PatternCompletionSession(
        id: id,
        seed: seed,
        tier: tier,
        actions: actions,
        activeMs: _checkedTime(measuredMs),
      );

  int _checkedTime(int measuredMs) {
    if (completedMs != null || measuredMs < activeMs) {
      throw const PatternCompletionConflict();
    }
    return measuredMs;
  }

  @override
  bool isPrefixOf(PatternCompletionSession other) =>
      id == other.id &&
      seed == other.seed &&
      tier == other.tier &&
      other.actions.startsWith(actions);

  @override
  Map<String, Object?> toRow() => {
    'game': PatternCompletionDeck.gameId,
    'id': id,
    'seed': seed,
    'tier': tier.name,
    'actions': actions,
    'revision': revision,
    'generatorVersion': PatternCompletionDeck.generatorVersion,
    'scoreVersion': PatternCompletionRun.scoreVersion,
    'completedMs': completedMs,
    'activeMs': activeMs,
  };
}
