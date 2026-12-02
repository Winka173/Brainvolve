import '../framework/active_training_clock.dart';
import '../framework/choice_run.dart';
import '../framework/reference_session.dart';
import 'set_theory_rules.dart';

abstract interface class SetTheoryStore {
  Future<SetTheorySession?> activeSetTheory();
  Future<SetTheorySession?> latestSetTheory();
  Future<SetTheorySession> startSetTheory({
    required int seed,
    required SetTheoryTier tier,
  });
  Future<SetTheorySession> saveSetTheory(
    SetTheorySession previous,
    String action, {
    required int activeMs,
  });
  Future<SetTheorySession> saveSetTheoryTime(
    SetTheorySession previous,
    int activeMs,
  );
  Future<void> discardSetTheory(SetTheorySession session);
}

final class SetTheoryConflict implements Exception {
  const SetTheoryConflict();
}

final class SetTheorySession
    implements
        OrderedReferenceSession<SetTheorySession>,
        RoundCheckpoint<SetTheoryRun> {
  SetTheorySession({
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
        seed > SetTheoryDeck.maxSeed ||
        actions.length > maxActions ||
        activeMs < 0 ||
        activeMs > ActiveTrainingClock.maxMilliseconds ||
        (completion != null &&
            (completion < 0 || completion > 253402300799999)) ||
        replay().complete != (completion != null)) {
      throw const FormatException('Invalid Set Theory checkpoint.');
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

  factory SetTheorySession.decode(Map<String, dynamic> row) {
    final id = row['id'];
    final seed = row['seed'];
    final tier = SetTheoryTier.values
        .where((tier) => tier.name == row['tier'])
        .firstOrNull;
    final actions = row['actions'];
    final time = row['activeMs'];
    final completion = row['completedMs'];
    if (row.length != _fields.length ||
        !_fields.every(row.containsKey) ||
        row['game'] != SetTheoryDeck.gameId ||
        row['generatorVersion'] != SetTheoryDeck.generatorVersion ||
        row['scoreVersion'] != SetTheoryRun.scoreVersion ||
        id is! String ||
        seed is! int ||
        tier == null ||
        actions is! String ||
        row['revision'] is! int ||
        row['revision'] != actions.length ||
        time is! int ||
        (completion != null && completion is! int)) {
      throw const FormatException('Unsupported Set Theory checkpoint.');
    }
    return SetTheorySession(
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
  final SetTheoryTier tier;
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
  bool get canEdit => completedMs == null && revision < maxActions;

  @override
  SetTheoryRun replay() {
    final run = SetTheoryRun(SetTheoryDeck(seed: seed, tier: tier));
    for (var index = 0; index < actions.length; index++) {
      if (!run.apply(actions[index])) {
        throw const FormatException('Invalid Set Theory action history.');
      }
    }
    return run;
  }

  SetTheorySession advance(String action, int at, int measuredMs) {
    final run = replay();
    if (!canEdit || !run.apply(action)) throw const SetTheoryConflict();
    return SetTheorySession(
      id: id,
      seed: seed,
      tier: tier,
      actions: actions + action,
      activeMs: _checkedTime(measuredMs),
      completedMs: run.complete ? at : null,
    );
  }

  SetTheorySession withActiveTime(int measuredMs) => SetTheorySession(
    id: id,
    seed: seed,
    tier: tier,
    actions: actions,
    activeMs: _checkedTime(measuredMs),
  );

  int _checkedTime(int measuredMs) {
    if (completedMs != null || measuredMs < activeMs) {
      throw const SetTheoryConflict();
    }
    return measuredMs;
  }

  @override
  bool isPrefixOf(SetTheorySession other) =>
      id == other.id &&
      seed == other.seed &&
      tier == other.tier &&
      other.actions.startsWith(actions);

  @override
  Map<String, Object?> toRow() => {
    'game': SetTheoryDeck.gameId,
    'id': id,
    'seed': seed,
    'tier': tier.name,
    'actions': actions,
    'revision': revision,
    'generatorVersion': SetTheoryDeck.generatorVersion,
    'scoreVersion': SetTheoryRun.scoreVersion,
    'completedMs': completedMs,
    'activeMs': activeMs,
  };
}
