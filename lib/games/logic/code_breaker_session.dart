import '../framework/active_training_clock.dart';
import '../framework/choice_run.dart';
import '../framework/reference_session.dart';
import 'code_breaker_rules.dart';

abstract interface class CodeBreakerStore {
  Future<CodeBreakerSession?> activeCodeBreaker();
  Future<CodeBreakerSession?> latestCodeBreaker();
  Future<CodeBreakerSession> startCodeBreaker({
    required int seed,
    required CodeBreakerTier tier,
  });
  Future<CodeBreakerSession> saveCodeBreaker(
    CodeBreakerSession previous,
    String action, {
    required int activeMs,
  });
  Future<CodeBreakerSession> saveCodeBreakerTime(
    CodeBreakerSession previous,
    int activeMs,
  );
  Future<void> discardCodeBreaker(CodeBreakerSession session);
}

final class CodeBreakerConflict implements Exception {
  const CodeBreakerConflict();
}

final class CodeBreakerSession
    implements
        OrderedReferenceSession<CodeBreakerSession>,
        RoundCheckpoint<CodeBreakerRun> {
  CodeBreakerSession({
    required this.id,
    required this.seed,
    required this.tier,
    required List<String> actions,
    required this.activeMs,
    this.completedMs,
  }) : actions = List.unmodifiable(actions) {
    final completion = completedMs;
    if (!_id.hasMatch(id) ||
        seed < 1 ||
        seed > CodeBreakerDeck.maxSeed ||
        actions.length > maxActions ||
        activeMs < 0 ||
        activeMs > ActiveTrainingClock.maxMilliseconds ||
        (completion != null &&
            (completion < 0 || completion > 253402300799999)) ||
        replay().complete != (completion != null)) {
      throw const FormatException('Invalid Code Breaker checkpoint.');
    }
  }

  static const maxActions = 1024;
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

  factory CodeBreakerSession.decode(Map<String, dynamic> row) {
    final id = row['id'];
    final seed = row['seed'];
    final tier = CodeBreakerTier.values
        .where((tier) => tier.name == row['tier'])
        .firstOrNull;
    final actions = row['actions'];
    final time = row['activeMs'];
    final completion = row['completedMs'];
    if (row.length != _fields.length ||
        !_fields.every(row.containsKey) ||
        row['game'] != CodeBreakerDeck.gameId ||
        row['generatorVersion'] != CodeBreakerDeck.generatorVersion ||
        row['scoreVersion'] != CodeBreakerRun.scoreVersion ||
        id is! String ||
        seed is! int ||
        tier == null ||
        actions is! List ||
        actions.length > maxActions ||
        actions.any((action) => action is! String || action.length != 1) ||
        row['revision'] is! int ||
        row['revision'] != actions.length ||
        time is! int ||
        (completion != null && completion is! int)) {
      throw const FormatException('Unsupported Code Breaker checkpoint.');
    }
    return CodeBreakerSession(
      id: id,
      seed: seed,
      tier: tier,
      actions: actions.cast<String>(),
      activeMs: time,
      completedMs: completion as int?,
    );
  }

  @override
  final String id;
  @override
  final int seed;
  final CodeBreakerTier tier;
  final List<String> actions;
  @override
  final int activeMs;
  @override
  final int? completedMs;
  @override
  int get tierIndex => tier.index;
  @override
  int get revision => actions.length;
  @override
  bool get canEdit => completedMs == null && revision < maxActions;

  @override
  CodeBreakerRun replay() {
    final run = CodeBreakerRun(CodeBreakerDeck(seed: seed, tier: tier));
    for (final action in actions) {
      if (!run.apply(action)) {
        throw const FormatException('Invalid Code Breaker action history.');
      }
    }
    return run;
  }

  CodeBreakerSession advance(String action, int at, int measuredMs) {
    final run = replay();
    if (!canEdit || !run.apply(action)) throw const CodeBreakerConflict();
    return CodeBreakerSession(
      id: id,
      seed: seed,
      tier: tier,
      actions: [...actions, action],
      activeMs: _checkedTime(measuredMs),
      completedMs: run.complete ? at : null,
    );
  }

  CodeBreakerSession withActiveTime(int measuredMs) => CodeBreakerSession(
    id: id,
    seed: seed,
    tier: tier,
    actions: actions,
    activeMs: _checkedTime(measuredMs),
  );

  int _checkedTime(int measuredMs) {
    if (completedMs != null || measuredMs < activeMs) {
      throw const CodeBreakerConflict();
    }
    return measuredMs;
  }

  @override
  bool isPrefixOf(CodeBreakerSession other) =>
      id == other.id &&
      seed == other.seed &&
      tier == other.tier &&
      revision <= other.revision &&
      actions.indexed.every((action) => other.actions[action.$1] == action.$2);

  @override
  Map<String, Object?> toRow() => {
    'game': CodeBreakerDeck.gameId,
    'id': id,
    'seed': seed,
    'tier': tier.name,
    'actions': actions,
    'revision': revision,
    'generatorVersion': CodeBreakerDeck.generatorVersion,
    'scoreVersion': CodeBreakerRun.scoreVersion,
    'activeMs': activeMs,
    'completedMs': completedMs,
  };
}
