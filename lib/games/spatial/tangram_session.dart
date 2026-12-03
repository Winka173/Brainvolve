import '../framework/active_training_clock.dart';
import '../framework/choice_run.dart';
import '../framework/reference_session.dart';
import 'tangram_rules.dart';

abstract interface class TangramStore {
  Future<TangramSession?> activeTangram();
  Future<TangramSession?> latestTangram();
  Future<TangramSession> startTangram({
    required int seed,
    required TangramTier tier,
  });
  Future<TangramSession> saveTangram(
    TangramSession previous,
    String action, {
    required int activeMs,
  });
  Future<TangramSession> saveTangramTime(TangramSession previous, int activeMs);
  Future<void> discardTangram(TangramSession session);
}

final class TangramConflict implements Exception {
  const TangramConflict();
}

final class TangramSession
    implements
        OrderedReferenceSession<TangramSession>,
        RoundCheckpoint<TangramRun> {
  TangramSession({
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
        seed > TangramDeck.maxSeed ||
        actions.length > 1024 ||
        activeMs < 0 ||
        activeMs > ActiveTrainingClock.maxMilliseconds ||
        (completion != null &&
            (completion < 0 || completion > 253402300799999)) ||
        replay().complete != (completion != null)) {
      throw const FormatException('Invalid Tangram checkpoint.');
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

  factory TangramSession.decode(Map<String, dynamic> row) {
    final id = row['id'];
    final seed = row['seed'];
    final tier = TangramTier.values
        .where((tier) => tier.name == row['tier'])
        .firstOrNull;
    final actions = row['actions'];
    final time = row['activeMs'];
    final completion = row['completedMs'];
    if (row.length != _fields.length ||
        !_fields.every(row.containsKey) ||
        row['game'] != TangramDeck.gameId ||
        row['generatorVersion'] != TangramDeck.generatorVersion ||
        row['scoreVersion'] != TangramRun.scoreVersion ||
        id is! String ||
        seed is! int ||
        tier == null ||
        actions is! String ||
        row['revision'] is! int ||
        row['revision'] != actions.length ||
        time is! int ||
        (completion != null && completion is! int)) {
      throw const FormatException('Unsupported Tangram checkpoint.');
    }
    return TangramSession(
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
  final TangramTier tier;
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
  TangramRun replay() {
    final run = TangramRun(TangramDeck(seed: seed, tier: tier));
    for (var index = 0; index < actions.length; index++) {
      if (!run.apply(actions[index])) {
        throw const FormatException('Invalid Tangram action history.');
      }
    }
    return run;
  }

  TangramSession advance(String action, int at, int measuredMs) {
    final run = replay();
    if (!run.apply(action)) throw const TangramConflict();
    return TangramSession(
      id: id,
      seed: seed,
      tier: tier,
      actions: actions + action,
      activeMs: _checkedTime(measuredMs),
      completedMs: run.complete ? at : null,
    );
  }

  TangramSession withActiveTime(int measuredMs) => TangramSession(
    id: id,
    seed: seed,
    tier: tier,
    actions: actions,
    activeMs: _checkedTime(measuredMs),
  );

  int _checkedTime(int measuredMs) {
    if (completedMs != null || measuredMs < activeMs) {
      throw const TangramConflict();
    }
    return measuredMs;
  }

  @override
  bool isPrefixOf(TangramSession other) =>
      id == other.id &&
      seed == other.seed &&
      tier == other.tier &&
      other.actions.startsWith(actions);

  @override
  Map<String, Object?> toRow() => {
    'game': TangramDeck.gameId,
    'id': id,
    'seed': seed,
    'tier': tier.name,
    'actions': actions,
    'revision': revision,
    'generatorVersion': TangramDeck.generatorVersion,
    'scoreVersion': TangramRun.scoreVersion,
    'completedMs': completedMs,
    'activeMs': activeMs,
  };
}
