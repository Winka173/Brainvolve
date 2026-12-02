import '../framework/active_training_clock.dart';
import '../framework/choice_run.dart';
import '../framework/reference_session.dart';
import 'quick_subtraction_rules.dart';

abstract interface class SubtractionStore {
  Future<SubtractionSession?> activeSubtraction();
  Future<SubtractionSession?> latestSubtraction();
  Future<SubtractionSession> startSubtraction({
    required int seed,
    required SubtractionTier tier,
  });
  Future<SubtractionSession> saveSubtraction(
    SubtractionSession previous,
    String action, {
    required int activeMs,
  });
  Future<SubtractionSession> saveSubtractionTime(
    SubtractionSession previous,
    int activeMs,
  );
  Future<void> discardSubtraction(SubtractionSession session);
}

final class SubtractionConflict implements Exception {
  const SubtractionConflict();
}

final class SubtractionSession
    implements
        OrderedReferenceSession<SubtractionSession>,
        RoundCheckpoint<SubtractionRun> {
  SubtractionSession({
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
        seed > SubtractionDeck.maxSeed ||
        actions.length > 2 * tier.rounds - 1 ||
        activeMs < 0 ||
        activeMs > ActiveTrainingClock.maxMilliseconds ||
        (completion != null &&
            (completion < 0 || completion > 253402300799999)) ||
        replay().complete != (completion != null)) {
      throw const FormatException('Invalid Quick Subtraction checkpoint.');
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

  factory SubtractionSession.decode(Map<String, dynamic> row) {
    final id = row['id'];
    final seed = row['seed'];
    final tier = SubtractionTier.values
        .where((tier) => tier.name == row['tier'])
        .firstOrNull;
    final actions = row['actions'];
    final time = row['activeMs'];
    final completion = row['completedMs'];
    if (row.length != _fields.length ||
        !_fields.every(row.containsKey) ||
        row['game'] != SubtractionDeck.gameId ||
        row['generatorVersion'] != SubtractionDeck.generatorVersion ||
        row['scoreVersion'] != SubtractionRun.scoreVersion ||
        id is! String ||
        seed is! int ||
        tier == null ||
        actions is! String ||
        row['revision'] is! int ||
        row['revision'] != actions.length ||
        time is! int ||
        (completion != null && completion is! int)) {
      throw const FormatException('Unsupported Quick Subtraction checkpoint.');
    }
    return SubtractionSession(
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
  final SubtractionTier tier;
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
  SubtractionRun replay() {
    final run = SubtractionRun(SubtractionDeck(seed: seed, tier: tier));
    for (var index = 0; index < actions.length; index++) {
      if (!run.apply(actions[index])) {
        throw const FormatException(
          'Invalid Quick Subtraction action history.',
        );
      }
    }
    return run;
  }

  SubtractionSession advance(String action, int at, int measuredMs) {
    final run = replay();
    if (!run.apply(action)) throw const SubtractionConflict();
    return SubtractionSession(
      id: id,
      seed: seed,
      tier: tier,
      actions: actions + action,
      activeMs: _checkedTime(measuredMs),
      completedMs: run.complete ? at : null,
    );
  }

  SubtractionSession withActiveTime(int measuredMs) => SubtractionSession(
    id: id,
    seed: seed,
    tier: tier,
    actions: actions,
    activeMs: _checkedTime(measuredMs),
  );

  int _checkedTime(int measuredMs) {
    if (completedMs != null || measuredMs < activeMs) {
      throw const SubtractionConflict();
    }
    return measuredMs;
  }

  @override
  bool isPrefixOf(SubtractionSession other) =>
      id == other.id &&
      seed == other.seed &&
      tier == other.tier &&
      other.actions.startsWith(actions);

  @override
  Map<String, Object?> toRow() => {
    'game': SubtractionDeck.gameId,
    'id': id,
    'seed': seed,
    'tier': tier.name,
    'actions': actions,
    'revision': revision,
    'generatorVersion': SubtractionDeck.generatorVersion,
    'scoreVersion': SubtractionRun.scoreVersion,
    'completedMs': completedMs,
    'activeMs': activeMs,
  };
}
