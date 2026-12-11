import '../framework/active_training_clock.dart';
import '../framework/choice_run.dart';
import '../framework/reference_session.dart';
import 'verbal_analogy_rules.dart';

abstract interface class VerbalAnalogyStore {
  Future<VerbalAnalogySession?> activeVerbalAnalogy();
  Future<VerbalAnalogySession?> latestVerbalAnalogy();
  Future<VerbalAnalogySession> startVerbalAnalogy({
    required int seed,
    required VerbalAnalogyTier tier,
  });
  Future<VerbalAnalogySession> saveVerbalAnalogy(
    VerbalAnalogySession previous,
    String action, {
    required int activeMs,
  });
  Future<VerbalAnalogySession> saveVerbalAnalogyTime(
    VerbalAnalogySession previous,
    int activeMs,
  );
  Future<void> discardVerbalAnalogy(VerbalAnalogySession session);
}

final class VerbalAnalogyConflict implements Exception {
  const VerbalAnalogyConflict();
}

final class VerbalAnalogySession
    implements
        OrderedReferenceSession<VerbalAnalogySession>,
        RoundCheckpoint<VerbalAnalogyRun> {
  VerbalAnalogySession({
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
        seed > VerbalAnalogyDeck.maxSeed ||
        actions.length > 2 * tier.rounds ||
        activeMs < 0 ||
        activeMs > ActiveTrainingClock.maxMilliseconds ||
        (completion != null &&
            (completion < 0 || completion > 253402300799999)) ||
        replay().complete != (completion != null)) {
      throw const FormatException('Invalid Verbal Analogy checkpoint.');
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

  factory VerbalAnalogySession.decode(Map<String, dynamic> row) {
    final id = row['id'];
    final seed = row['seed'];
    final tier = VerbalAnalogyTier.values
        .where((tier) => tier.name == row['tier'])
        .firstOrNull;
    final actions = row['actions'];
    final time = row['activeMs'];
    final completion = row['completedMs'];
    if (row.length != _fields.length ||
        !_fields.every(row.containsKey) ||
        row['game'] != VerbalAnalogyDeck.gameId ||
        row['generatorVersion'] != VerbalAnalogyDeck.generatorVersion ||
        row['scoreVersion'] != VerbalAnalogyRun.scoreVersion ||
        id is! String ||
        seed is! int ||
        tier == null ||
        actions is! String ||
        row['revision'] is! int ||
        row['revision'] != actions.length ||
        time is! int ||
        (completion != null && completion is! int)) {
      throw const FormatException('Unsupported Verbal Analogy checkpoint.');
    }
    return VerbalAnalogySession(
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
  final VerbalAnalogyTier tier;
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
  VerbalAnalogyRun replay() {
    final run = VerbalAnalogyRun(VerbalAnalogyDeck(seed: seed, tier: tier));
    for (var index = 0; index < actions.length; index++) {
      if (!run.apply(actions[index])) {
        throw const FormatException('Invalid Verbal Analogy action history.');
      }
    }
    return run;
  }

  VerbalAnalogySession advance(String action, int at, int measuredMs) {
    final run = replay();
    if (!run.apply(action)) throw const VerbalAnalogyConflict();
    return VerbalAnalogySession(
      id: id,
      seed: seed,
      tier: tier,
      actions: actions + action,
      activeMs: _checkedTime(measuredMs),
      completedMs: run.complete ? at : null,
    );
  }

  VerbalAnalogySession withActiveTime(int measuredMs) => VerbalAnalogySession(
    id: id,
    seed: seed,
    tier: tier,
    actions: actions,
    activeMs: _checkedTime(measuredMs),
  );

  int _checkedTime(int measuredMs) {
    if (completedMs != null || measuredMs < activeMs) {
      throw const VerbalAnalogyConflict();
    }
    return measuredMs;
  }

  @override
  bool isPrefixOf(VerbalAnalogySession other) =>
      id == other.id &&
      seed == other.seed &&
      tier == other.tier &&
      other.actions.startsWith(actions);

  @override
  Map<String, Object?> toRow() => {
    'game': VerbalAnalogyDeck.gameId,
    'id': id,
    'seed': seed,
    'tier': tier.name,
    'actions': actions,
    'revision': revision,
    'generatorVersion': VerbalAnalogyDeck.generatorVersion,
    'scoreVersion': VerbalAnalogyRun.scoreVersion,
    'completedMs': completedMs,
    'activeMs': activeMs,
  };
}
