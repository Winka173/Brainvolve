import '../framework/active_training_clock.dart';
import '../framework/choice_run.dart';
import '../framework/reference_session.dart';
import 'context_clues_rules.dart';

abstract interface class ContextCluesStore {
  Future<ContextCluesSession?> activeContextClues();
  Future<ContextCluesSession?> latestContextClues();
  Future<ContextCluesSession> startContextClues({
    required int seed,
    required ContextCluesTier tier,
  });
  Future<ContextCluesSession> saveContextClues(
    ContextCluesSession previous,
    String action, {
    required int activeMs,
  });
  Future<ContextCluesSession> saveContextCluesTime(
    ContextCluesSession previous,
    int activeMs,
  );
  Future<void> discardContextClues(ContextCluesSession session);
}

final class ContextCluesConflict implements Exception {
  const ContextCluesConflict();
}

final class ContextCluesSession
    implements
        OrderedReferenceSession<ContextCluesSession>,
        RoundCheckpoint<ContextCluesRun> {
  ContextCluesSession({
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
        seed > ContextCluesDeck.maxSeed ||
        actions.length > 2 * tier.rounds ||
        activeMs < 0 ||
        activeMs > ActiveTrainingClock.maxMilliseconds ||
        (completion != null &&
            (completion < 0 || completion > 253402300799999)) ||
        replay().complete != (completion != null)) {
      throw const FormatException('Invalid Context Clues checkpoint.');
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

  factory ContextCluesSession.decode(Map<String, dynamic> row) {
    final id = row['id'];
    final seed = row['seed'];
    final tier = ContextCluesTier.values
        .where((tier) => tier.name == row['tier'])
        .firstOrNull;
    final actions = row['actions'];
    final time = row['activeMs'];
    final completion = row['completedMs'];
    if (row.length != _fields.length ||
        !_fields.every(row.containsKey) ||
        row['game'] != ContextCluesDeck.gameId ||
        row['generatorVersion'] != ContextCluesDeck.generatorVersion ||
        row['scoreVersion'] != ContextCluesRun.scoreVersion ||
        id is! String ||
        seed is! int ||
        tier == null ||
        actions is! String ||
        row['revision'] is! int ||
        row['revision'] != actions.length ||
        time is! int ||
        (completion != null && completion is! int)) {
      throw const FormatException('Unsupported Context Clues checkpoint.');
    }
    return ContextCluesSession(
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
  final ContextCluesTier tier;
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
  ContextCluesRun replay() {
    final run = ContextCluesRun(ContextCluesDeck(seed: seed, tier: tier));
    for (var index = 0; index < actions.length; index++) {
      if (!run.apply(actions[index])) {
        throw const FormatException('Invalid Context Clues action history.');
      }
    }
    return run;
  }

  ContextCluesSession advance(String action, int at, int measuredMs) {
    final run = replay();
    if (!run.apply(action)) throw const ContextCluesConflict();
    return ContextCluesSession(
      id: id,
      seed: seed,
      tier: tier,
      actions: actions + action,
      activeMs: _checkedTime(measuredMs),
      completedMs: run.complete ? at : null,
    );
  }

  ContextCluesSession withActiveTime(int measuredMs) => ContextCluesSession(
    id: id,
    seed: seed,
    tier: tier,
    actions: actions,
    activeMs: _checkedTime(measuredMs),
  );

  int _checkedTime(int measuredMs) {
    if (completedMs != null || measuredMs < activeMs) {
      throw const ContextCluesConflict();
    }
    return measuredMs;
  }

  @override
  bool isPrefixOf(ContextCluesSession other) =>
      id == other.id &&
      seed == other.seed &&
      tier == other.tier &&
      other.actions.startsWith(actions);

  @override
  Map<String, Object?> toRow() => {
    'game': ContextCluesDeck.gameId,
    'id': id,
    'seed': seed,
    'tier': tier.name,
    'actions': actions,
    'revision': revision,
    'generatorVersion': ContextCluesDeck.generatorVersion,
    'scoreVersion': ContextCluesRun.scoreVersion,
    'completedMs': completedMs,
    'activeMs': activeMs,
  };
}
