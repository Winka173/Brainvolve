import '../framework/active_training_clock.dart';
import '../framework/choice_run.dart';
import '../framework/reference_session.dart';
import 'fraction_match_rules.dart';

abstract interface class FractionMatchStore {
  Future<FractionMatchSession?> activeFractionMatch();
  Future<FractionMatchSession?> latestFractionMatch();
  Future<FractionMatchSession> startFractionMatch({
    required int seed,
    required FractionMatchTier tier,
  });
  Future<FractionMatchSession> saveFractionMatch(
    FractionMatchSession previous,
    String action, {
    required int activeMs,
  });
  Future<FractionMatchSession> saveFractionMatchTime(
    FractionMatchSession previous,
    int activeMs,
  );
  Future<void> discardFractionMatch(FractionMatchSession session);
}

final class FractionMatchConflict implements Exception {
  const FractionMatchConflict();
}

final class FractionMatchSession
    implements
        OrderedReferenceSession<FractionMatchSession>,
        RoundCheckpoint<FractionMatchRun> {
  FractionMatchSession({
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
        seed > FractionMatchDeck.maxSeed ||
        actions.length > 1024 ||
        activeMs < 0 ||
        activeMs > ActiveTrainingClock.maxMilliseconds ||
        (completion != null &&
            (completion < 0 || completion > 253402300799999)) ||
        replay().complete != (completion != null)) {
      throw const FormatException('Invalid Fraction Match checkpoint.');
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

  factory FractionMatchSession.decode(Map<String, dynamic> row) {
    final id = row['id'];
    final seed = row['seed'];
    final tier = FractionMatchTier.values
        .where((tier) => tier.name == row['tier'])
        .firstOrNull;
    final actions = row['actions'];
    final time = row['activeMs'];
    final completion = row['completedMs'];
    if (row.length != _fields.length ||
        !_fields.every(row.containsKey) ||
        row['game'] != FractionMatchDeck.gameId ||
        row['generatorVersion'] != FractionMatchDeck.generatorVersion ||
        row['scoreVersion'] != FractionMatchRun.scoreVersion ||
        id is! String ||
        seed is! int ||
        tier == null ||
        actions is! String ||
        row['revision'] is! int ||
        row['revision'] != actions.length ||
        time is! int ||
        (completion != null && completion is! int)) {
      throw const FormatException('Unsupported Fraction Match checkpoint.');
    }
    return FractionMatchSession(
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
  final FractionMatchTier tier;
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
  FractionMatchRun replay() {
    final run = FractionMatchRun(FractionMatchDeck(seed: seed, tier: tier));
    for (var index = 0; index < actions.length; index++) {
      if (!run.apply(actions[index])) {
        throw const FormatException('Invalid Fraction Match action history.');
      }
    }
    return run;
  }

  FractionMatchSession advance(String action, int at, int measuredMs) {
    final run = replay();
    if (!run.apply(action)) throw const FractionMatchConflict();
    return FractionMatchSession(
      id: id,
      seed: seed,
      tier: tier,
      actions: actions + action,
      activeMs: _checkedTime(measuredMs),
      completedMs: run.complete ? at : null,
    );
  }

  FractionMatchSession withActiveTime(int measuredMs) => FractionMatchSession(
    id: id,
    seed: seed,
    tier: tier,
    actions: actions,
    activeMs: _checkedTime(measuredMs),
  );

  int _checkedTime(int measuredMs) {
    if (completedMs != null || measuredMs < activeMs) {
      throw const FractionMatchConflict();
    }
    return measuredMs;
  }

  @override
  bool isPrefixOf(FractionMatchSession other) =>
      id == other.id &&
      seed == other.seed &&
      tier == other.tier &&
      other.actions.startsWith(actions);

  @override
  Map<String, Object?> toRow() => {
    'game': FractionMatchDeck.gameId,
    'id': id,
    'seed': seed,
    'tier': tier.name,
    'actions': actions,
    'revision': revision,
    'generatorVersion': FractionMatchDeck.generatorVersion,
    'scoreVersion': FractionMatchRun.scoreVersion,
    'completedMs': completedMs,
    'activeMs': activeMs,
  };
}
