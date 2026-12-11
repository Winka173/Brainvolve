import '../framework/active_training_clock.dart';
import '../framework/choice_run.dart';
import '../framework/reference_session.dart';
import 'fractal_pattern_rules.dart';

abstract interface class FractalPatternStore {
  Future<FractalPatternSession?> activeFractalPattern();
  Future<FractalPatternSession?> latestFractalPattern();
  Future<FractalPatternSession> startFractalPattern({
    required int seed,
    required FractalPatternTier tier,
  });
  Future<FractalPatternSession> saveFractalPattern(
    FractalPatternSession previous,
    String action, {
    required int activeMs,
  });
  Future<FractalPatternSession> saveFractalPatternTime(
    FractalPatternSession previous,
    int activeMs,
  );
  Future<void> discardFractalPattern(FractalPatternSession session);
}

final class FractalPatternConflict implements Exception {
  const FractalPatternConflict();
}

final class FractalPatternSession
    implements
        OrderedReferenceSession<FractalPatternSession>,
        RoundCheckpoint<FractalPatternRun> {
  FractalPatternSession({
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
        seed > FractalPatternDeck.maxSeed ||
        actions.length > 2 * tier.rounds - 1 ||
        activeMs < 0 ||
        activeMs > ActiveTrainingClock.maxMilliseconds ||
        (completion != null &&
            (completion < 0 || completion > 253402300799999)) ||
        replay().complete != (completion != null)) {
      throw const FormatException('Invalid Fractal Pattern checkpoint.');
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

  factory FractalPatternSession.decode(Map<String, dynamic> row) {
    final id = row['id'];
    final seed = row['seed'];
    final tier = FractalPatternTier.values
        .where((tier) => tier.name == row['tier'])
        .firstOrNull;
    final actions = row['actions'];
    final time = row['activeMs'];
    final completion = row['completedMs'];
    if (row.length != _fields.length ||
        !_fields.every(row.containsKey) ||
        row['game'] != FractalPatternDeck.gameId ||
        row['generatorVersion'] != FractalPatternDeck.generatorVersion ||
        row['scoreVersion'] != FractalPatternRun.scoreVersion ||
        id is! String ||
        seed is! int ||
        tier == null ||
        actions is! String ||
        row['revision'] is! int ||
        row['revision'] != actions.length ||
        time is! int ||
        (completion != null && completion is! int)) {
      throw const FormatException('Unsupported Fractal Pattern checkpoint.');
    }
    return FractalPatternSession(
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
  final FractalPatternTier tier;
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
  FractalPatternRun replay() {
    final run = FractalPatternRun(FractalPatternDeck(seed: seed, tier: tier));
    for (var index = 0; index < actions.length; index++) {
      if (!run.apply(actions[index])) {
        throw const FormatException('Invalid Fractal Pattern action history.');
      }
    }
    return run;
  }

  FractalPatternSession advance(String action, int at, int measuredMs) {
    final run = replay();
    if (!run.apply(action)) throw const FractalPatternConflict();
    return FractalPatternSession(
      id: id,
      seed: seed,
      tier: tier,
      actions: actions + action,
      activeMs: _checkedTime(measuredMs),
      completedMs: run.complete ? at : null,
    );
  }

  FractalPatternSession withActiveTime(int measuredMs) => FractalPatternSession(
    id: id,
    seed: seed,
    tier: tier,
    actions: actions,
    activeMs: _checkedTime(measuredMs),
  );

  int _checkedTime(int measuredMs) {
    if (completedMs != null || measuredMs < activeMs) {
      throw const FractalPatternConflict();
    }
    return measuredMs;
  }

  @override
  bool isPrefixOf(FractalPatternSession other) =>
      id == other.id &&
      seed == other.seed &&
      tier == other.tier &&
      other.actions.startsWith(actions);

  @override
  Map<String, Object?> toRow() => {
    'game': FractalPatternDeck.gameId,
    'id': id,
    'seed': seed,
    'tier': tier.name,
    'actions': actions,
    'revision': revision,
    'generatorVersion': FractalPatternDeck.generatorVersion,
    'scoreVersion': FractalPatternRun.scoreVersion,
    'completedMs': completedMs,
    'activeMs': activeMs,
  };
}
