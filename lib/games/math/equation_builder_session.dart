import '../framework/active_training_clock.dart';
import '../framework/choice_run.dart';
import '../framework/reference_session.dart';
import 'equation_builder_rules.dart';

abstract interface class EquationBuilderStore {
  Future<EquationBuilderSession?> activeEquationBuilder();
  Future<EquationBuilderSession?> latestEquationBuilder();
  Future<EquationBuilderSession> startEquationBuilder({
    required int seed,
    required EquationBuilderTier tier,
  });
  Future<EquationBuilderSession> saveEquationBuilder(
    EquationBuilderSession previous,
    String action, {
    required int activeMs,
  });
  Future<EquationBuilderSession> saveEquationBuilderTime(
    EquationBuilderSession previous,
    int activeMs,
  );
  Future<void> discardEquationBuilder(EquationBuilderSession session);
}

final class EquationBuilderConflict implements Exception {
  const EquationBuilderConflict();
}

final class EquationBuilderSession
    implements
        OrderedReferenceSession<EquationBuilderSession>,
        RoundCheckpoint<EquationBuilderRun> {
  EquationBuilderSession({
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
        seed > EquationBuilderDeck.maxSeed ||
        actions.length > 1024 ||
        activeMs < 0 ||
        activeMs > ActiveTrainingClock.maxMilliseconds ||
        (completion != null &&
            (completion < 0 || completion > 253402300799999)) ||
        replay().complete != (completion != null)) {
      throw const FormatException('Invalid Equation Builder checkpoint.');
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

  factory EquationBuilderSession.decode(Map<String, dynamic> row) {
    final id = row['id'];
    final seed = row['seed'];
    final tier = EquationBuilderTier.values
        .where((tier) => tier.name == row['tier'])
        .firstOrNull;
    final actions = row['actions'];
    final time = row['activeMs'];
    final completion = row['completedMs'];
    if (row.length != _fields.length ||
        !_fields.every(row.containsKey) ||
        row['game'] != EquationBuilderDeck.gameId ||
        row['generatorVersion'] != EquationBuilderDeck.generatorVersion ||
        row['scoreVersion'] != EquationBuilderRun.scoreVersion ||
        id is! String ||
        seed is! int ||
        tier == null ||
        actions is! String ||
        row['revision'] is! int ||
        row['revision'] != actions.length ||
        time is! int ||
        (completion != null && completion is! int)) {
      throw const FormatException('Unsupported Equation Builder checkpoint.');
    }
    return EquationBuilderSession(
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
  final EquationBuilderTier tier;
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
  EquationBuilderRun replay() {
    final run = EquationBuilderRun(EquationBuilderDeck(seed: seed, tier: tier));
    for (var index = 0; index < actions.length; index++) {
      if (!run.apply(actions[index])) {
        throw const FormatException('Invalid Equation Builder action history.');
      }
    }
    return run;
  }

  EquationBuilderSession advance(String action, int at, int measuredMs) {
    final run = replay();
    if (!run.apply(action)) throw const EquationBuilderConflict();
    return EquationBuilderSession(
      id: id,
      seed: seed,
      tier: tier,
      actions: actions + action,
      activeMs: _checkedTime(measuredMs),
      completedMs: run.complete ? at : null,
    );
  }

  EquationBuilderSession withActiveTime(int measuredMs) =>
      EquationBuilderSession(
        id: id,
        seed: seed,
        tier: tier,
        actions: actions,
        activeMs: _checkedTime(measuredMs),
      );

  int _checkedTime(int measuredMs) {
    if (completedMs != null || measuredMs < activeMs) {
      throw const EquationBuilderConflict();
    }
    return measuredMs;
  }

  @override
  bool isPrefixOf(EquationBuilderSession other) =>
      id == other.id &&
      seed == other.seed &&
      tier == other.tier &&
      other.actions.startsWith(actions);

  @override
  Map<String, Object?> toRow() => {
    'game': EquationBuilderDeck.gameId,
    'id': id,
    'seed': seed,
    'tier': tier.name,
    'actions': actions,
    'revision': revision,
    'generatorVersion': EquationBuilderDeck.generatorVersion,
    'scoreVersion': EquationBuilderRun.scoreVersion,
    'completedMs': completedMs,
    'activeMs': activeMs,
  };
}
