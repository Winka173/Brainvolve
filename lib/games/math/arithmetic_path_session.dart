import '../framework/active_training_clock.dart';
import '../framework/choice_run.dart';
import '../framework/reference_session.dart';
import 'arithmetic_path_rules.dart';

abstract interface class ArithmeticPathStore {
  Future<ArithmeticPathSession?> activeArithmeticPath();
  Future<ArithmeticPathSession?> latestArithmeticPath();
  Future<ArithmeticPathSession> startArithmeticPath({
    required int seed,
    required ArithmeticPathTier tier,
  });
  Future<ArithmeticPathSession> saveArithmeticPath(
    ArithmeticPathSession previous,
    String action, {
    required int activeMs,
  });
  Future<ArithmeticPathSession> saveArithmeticPathTime(
    ArithmeticPathSession previous,
    int activeMs,
  );
  Future<void> discardArithmeticPath(ArithmeticPathSession session);
}

final class ArithmeticPathConflict implements Exception {
  const ArithmeticPathConflict();
}

final class ArithmeticPathSession
    implements
        OrderedReferenceSession<ArithmeticPathSession>,
        RoundCheckpoint<ArithmeticPathRun> {
  ArithmeticPathSession({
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
        seed > ArithmeticPathDeck.maxSeed ||
        actions.length > 1024 ||
        activeMs < 0 ||
        activeMs > ActiveTrainingClock.maxMilliseconds ||
        (completion != null &&
            (completion < 0 || completion > 253402300799999)) ||
        replay().complete != (completion != null)) {
      throw const FormatException('Invalid Arithmetic Path checkpoint.');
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

  factory ArithmeticPathSession.decode(Map<String, dynamic> row) {
    final id = row['id'];
    final seed = row['seed'];
    final tier = ArithmeticPathTier.values
        .where((tier) => tier.name == row['tier'])
        .firstOrNull;
    final actions = row['actions'];
    final time = row['activeMs'];
    final completion = row['completedMs'];
    if (row.length != _fields.length ||
        !_fields.every(row.containsKey) ||
        row['game'] != ArithmeticPathDeck.gameId ||
        row['generatorVersion'] != ArithmeticPathDeck.generatorVersion ||
        row['scoreVersion'] != ArithmeticPathRun.scoreVersion ||
        id is! String ||
        seed is! int ||
        tier == null ||
        actions is! String ||
        row['revision'] is! int ||
        row['revision'] != actions.length ||
        time is! int ||
        (completion != null && completion is! int)) {
      throw const FormatException('Unsupported Arithmetic Path checkpoint.');
    }
    return ArithmeticPathSession(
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
  final ArithmeticPathTier tier;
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
  ArithmeticPathRun replay() {
    final run = ArithmeticPathRun(ArithmeticPathDeck(seed: seed, tier: tier));
    for (var index = 0; index < actions.length; index++) {
      if (!run.apply(actions[index])) {
        throw const FormatException('Invalid Arithmetic Path action history.');
      }
    }
    return run;
  }

  ArithmeticPathSession advance(String action, int at, int measuredMs) {
    final run = replay();
    if (!run.apply(action)) throw const ArithmeticPathConflict();
    return ArithmeticPathSession(
      id: id,
      seed: seed,
      tier: tier,
      actions: actions + action,
      activeMs: _checkedTime(measuredMs),
      completedMs: run.complete ? at : null,
    );
  }

  ArithmeticPathSession withActiveTime(int measuredMs) => ArithmeticPathSession(
    id: id,
    seed: seed,
    tier: tier,
    actions: actions,
    activeMs: _checkedTime(measuredMs),
  );

  int _checkedTime(int measuredMs) {
    if (completedMs != null || measuredMs < activeMs) {
      throw const ArithmeticPathConflict();
    }
    return measuredMs;
  }

  @override
  bool isPrefixOf(ArithmeticPathSession other) =>
      id == other.id &&
      seed == other.seed &&
      tier == other.tier &&
      other.actions.startsWith(actions);

  @override
  Map<String, Object?> toRow() => {
    'game': ArithmeticPathDeck.gameId,
    'id': id,
    'seed': seed,
    'tier': tier.name,
    'actions': actions,
    'revision': revision,
    'generatorVersion': ArithmeticPathDeck.generatorVersion,
    'scoreVersion': ArithmeticPathRun.scoreVersion,
    'completedMs': completedMs,
    'activeMs': activeMs,
  };
}
