import '../framework/active_training_clock.dart';
import '../framework/choice_run.dart';
import '../framework/reference_session.dart';
import 'no_repeat_rules.dart';

abstract interface class NoRepeatStore {
  Future<NoRepeatSession?> activeNoRepeat();
  Future<NoRepeatSession?> latestNoRepeat();
  Future<NoRepeatSession> startNoRepeat({
    required int seed,
    required NoRepeatTier tier,
  });
  Future<NoRepeatSession> saveNoRepeat(
    NoRepeatSession previous,
    String action, {
    required int activeMs,
  });
  Future<NoRepeatSession> saveNoRepeatTime(
    NoRepeatSession previous,
    int activeMs,
  );
  Future<void> discardNoRepeat(NoRepeatSession session);
}

final class NoRepeatConflict implements Exception {
  const NoRepeatConflict();
}

final class NoRepeatSession
    implements
        OrderedReferenceSession<NoRepeatSession>,
        RoundCheckpoint<NoRepeatRun> {
  NoRepeatSession({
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
        seed > NoRepeatDeck.maxSeed ||
        actions.length > maxActions(tier) ||
        activeMs < 0 ||
        activeMs > ActiveTrainingClock.maxMilliseconds ||
        (completion != null &&
            (completion < 0 || completion > 253402300799999)) ||
        replay().complete != (completion != null)) {
      throw const FormatException('Invalid No Repeat checkpoint.');
    }
  }

  /// Each puzzle allows the edit budget, a check and an advance.
  static int maxActions(NoRepeatTier tier) => tier.items * 2;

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

  factory NoRepeatSession.decode(Map<String, dynamic> row) {
    final id = row['id'];
    final seed = row['seed'];
    final tier = NoRepeatTier.values
        .where((tier) => tier.name == row['tier'])
        .firstOrNull;
    final actions = row['actions'];
    final time = row['activeMs'];
    final completion = row['completedMs'];
    if (row.length != _fields.length ||
        !_fields.every(row.containsKey) ||
        row['game'] != NoRepeatDeck.gameId ||
        row['generatorVersion'] != NoRepeatDeck.generatorVersion ||
        row['scoreVersion'] != noRepeatScoreVersion ||
        id is! String ||
        seed is! int ||
        tier == null ||
        actions is! String ||
        row['revision'] is! int ||
        row['revision'] != actions.length ||
        time is! int ||
        (completion != null && completion is! int)) {
      throw const FormatException('Unsupported No Repeat checkpoint.');
    }
    return NoRepeatSession(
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
  final NoRepeatTier tier;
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
  NoRepeatRun replay() {
    final run = NoRepeatRun(NoRepeatDeck(seed: seed, tier: tier));
    for (var index = 0; index < actions.length; index++) {
      if (!run.apply(actions[index])) {
        throw const FormatException('Invalid No Repeat action history.');
      }
    }
    return run;
  }

  NoRepeatSession advance(String action, int at, int measuredMs) {
    final run = replay();
    if (!run.apply(action)) throw const NoRepeatConflict();
    return NoRepeatSession(
      id: id,
      seed: seed,
      tier: tier,
      actions: actions + action,
      activeMs: _checkedTime(measuredMs),
      completedMs: run.complete ? at : null,
    );
  }

  NoRepeatSession withActiveTime(int measuredMs) => NoRepeatSession(
    id: id,
    seed: seed,
    tier: tier,
    actions: actions,
    activeMs: _checkedTime(measuredMs),
  );

  int _checkedTime(int measuredMs) {
    if (completedMs != null || measuredMs < activeMs) {
      throw const NoRepeatConflict();
    }
    return measuredMs;
  }

  @override
  bool isPrefixOf(NoRepeatSession other) =>
      id == other.id &&
      seed == other.seed &&
      tier == other.tier &&
      other.actions.startsWith(actions);

  @override
  Map<String, Object?> toRow() => {
    'game': NoRepeatDeck.gameId,
    'id': id,
    'seed': seed,
    'tier': tier.name,
    'actions': actions,
    'revision': revision,
    'generatorVersion': NoRepeatDeck.generatorVersion,
    'scoreVersion': noRepeatScoreVersion,
    'completedMs': completedMs,
    'activeMs': activeMs,
  };
}
