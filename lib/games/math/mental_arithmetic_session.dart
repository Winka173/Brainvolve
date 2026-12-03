import '../framework/active_training_clock.dart';
import '../framework/choice_run.dart';
import '../framework/reference_session.dart';
import 'mental_arithmetic_rules.dart';

abstract interface class MentalArithmeticStore {
  Future<MentalArithmeticSession?> activeMentalArithmetic();
  Future<MentalArithmeticSession?> latestMentalArithmetic();
  Future<MentalArithmeticSession> startMentalArithmetic({
    required int seed,
    required MentalArithmeticTier tier,
  });
  Future<MentalArithmeticSession> saveMentalArithmetic(
    MentalArithmeticSession previous,
    String action, {
    required int activeMs,
  });
  Future<MentalArithmeticSession> saveMentalArithmeticTime(
    MentalArithmeticSession previous,
    int activeMs,
  );
  Future<void> discardMentalArithmetic(MentalArithmeticSession session);
}

final class MentalArithmeticConflict implements Exception {
  const MentalArithmeticConflict();
}

final class MentalArithmeticSession
    implements
        OrderedReferenceSession<MentalArithmeticSession>,
        RoundCheckpoint<MentalArithmeticRun> {
  MentalArithmeticSession({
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
        seed > MentalArithmeticDeck.maxSeed ||
        actions.length > 1024 ||
        activeMs < 0 ||
        activeMs > ActiveTrainingClock.maxMilliseconds ||
        (completion != null &&
            (completion < 0 || completion > 253402300799999)) ||
        replay().complete != (completion != null)) {
      throw const FormatException('Invalid Mental Arithmetic checkpoint.');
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

  factory MentalArithmeticSession.decode(Map<String, dynamic> row) {
    final id = row['id'];
    final seed = row['seed'];
    final tier = MentalArithmeticTier.values
        .where((tier) => tier.name == row['tier'])
        .firstOrNull;
    final actions = row['actions'];
    final time = row['activeMs'];
    final completion = row['completedMs'];
    if (row.length != _fields.length ||
        !_fields.every(row.containsKey) ||
        row['game'] != MentalArithmeticDeck.gameId ||
        row['generatorVersion'] != MentalArithmeticDeck.generatorVersion ||
        row['scoreVersion'] != MentalArithmeticRun.scoreVersion ||
        id is! String ||
        seed is! int ||
        tier == null ||
        actions is! String ||
        row['revision'] is! int ||
        row['revision'] != actions.length ||
        time is! int ||
        (completion != null && completion is! int)) {
      throw const FormatException('Unsupported Mental Arithmetic checkpoint.');
    }
    return MentalArithmeticSession(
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
  final MentalArithmeticTier tier;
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
  MentalArithmeticRun replay() {
    final run = MentalArithmeticRun(
      MentalArithmeticDeck(seed: seed, tier: tier),
    );
    for (var index = 0; index < actions.length; index++) {
      if (!run.apply(actions[index])) {
        throw const FormatException(
          'Invalid Mental Arithmetic action history.',
        );
      }
    }
    return run;
  }

  MentalArithmeticSession advance(String action, int at, int measuredMs) {
    final run = replay();
    if (!run.apply(action)) throw const MentalArithmeticConflict();
    return MentalArithmeticSession(
      id: id,
      seed: seed,
      tier: tier,
      actions: actions + action,
      activeMs: _checkedTime(measuredMs),
      completedMs: run.complete ? at : null,
    );
  }

  MentalArithmeticSession withActiveTime(int measuredMs) =>
      MentalArithmeticSession(
        id: id,
        seed: seed,
        tier: tier,
        actions: actions,
        activeMs: _checkedTime(measuredMs),
      );

  int _checkedTime(int measuredMs) {
    if (completedMs != null || measuredMs < activeMs) {
      throw const MentalArithmeticConflict();
    }
    return measuredMs;
  }

  @override
  bool isPrefixOf(MentalArithmeticSession other) =>
      id == other.id &&
      seed == other.seed &&
      tier == other.tier &&
      other.actions.startsWith(actions);

  @override
  Map<String, Object?> toRow() => {
    'game': MentalArithmeticDeck.gameId,
    'id': id,
    'seed': seed,
    'tier': tier.name,
    'actions': actions,
    'revision': revision,
    'generatorVersion': MentalArithmeticDeck.generatorVersion,
    'scoreVersion': MentalArithmeticRun.scoreVersion,
    'completedMs': completedMs,
    'activeMs': activeMs,
  };
}
