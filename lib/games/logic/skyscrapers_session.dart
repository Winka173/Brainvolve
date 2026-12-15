import '../framework/active_training_clock.dart';
import '../framework/choice_run.dart';
import '../framework/reference_session.dart';
import 'grid_puzzle.dart';
import 'skyscrapers_rules.dart';

abstract interface class SkyscrapersStore {
  Future<SkyscrapersSession?> activeSkyscrapers();
  Future<SkyscrapersSession?> latestSkyscrapers();
  Future<SkyscrapersSession> startSkyscrapers({
    required int seed,
    required SkyscrapersTier tier,
  });
  Future<SkyscrapersSession> saveSkyscrapers(
    SkyscrapersSession previous,
    String action, {
    required int activeMs,
  });
  Future<SkyscrapersSession> saveSkyscrapersTime(
    SkyscrapersSession previous,
    int activeMs,
  );
  Future<void> discardSkyscrapers(SkyscrapersSession session);
}

final class SkyscrapersConflict implements Exception {
  const SkyscrapersConflict();
}

final class SkyscrapersSession
    implements
        OrderedReferenceSession<SkyscrapersSession>,
        RoundCheckpoint<SkyscrapersRun> {
  SkyscrapersSession({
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
        seed > SkyscrapersDeck.maxSeed ||
        actions.length > maxActions(tier) ||
        activeMs < 0 ||
        activeMs > ActiveTrainingClock.maxMilliseconds ||
        (completion != null &&
            (completion < 0 || completion > 253402300799999)) ||
        replay().complete != (completion != null)) {
      throw const FormatException('Invalid Skyscrapers checkpoint.');
    }
  }

  /// Each puzzle allows the edit budget, a check and an advance.
  static int maxActions(SkyscrapersTier tier) =>
      tier.rounds * (GridPuzzleRun.maxEditsPerPuzzle + 2) - 1;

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

  factory SkyscrapersSession.decode(Map<String, dynamic> row) {
    final id = row['id'];
    final seed = row['seed'];
    final tier = SkyscrapersTier.values
        .where((tier) => tier.name == row['tier'])
        .firstOrNull;
    final actions = row['actions'];
    final time = row['activeMs'];
    final completion = row['completedMs'];
    if (row.length != _fields.length ||
        !_fields.every(row.containsKey) ||
        row['game'] != SkyscrapersDeck.gameId ||
        row['generatorVersion'] != SkyscrapersDeck.generatorVersion ||
        row['scoreVersion'] != skyscrapersScoreVersion ||
        id is! String ||
        seed is! int ||
        tier == null ||
        actions is! String ||
        row['revision'] is! int ||
        row['revision'] != actions.length ||
        time is! int ||
        (completion != null && completion is! int)) {
      throw const FormatException('Unsupported Skyscrapers checkpoint.');
    }
    return SkyscrapersSession(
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
  final SkyscrapersTier tier;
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
  SkyscrapersRun replay() {
    final run = SkyscrapersRun(
      SkyscrapersDeck(seed: seed, tier: tier).puzzles,
      input: GridInput.pad,
    );
    for (var index = 0; index < actions.length; index++) {
      if (!run.apply(actions[index])) {
        throw const FormatException('Invalid Skyscrapers action history.');
      }
    }
    return run;
  }

  SkyscrapersSession advance(String action, int at, int measuredMs) {
    final run = replay();
    if (!run.apply(action)) throw const SkyscrapersConflict();
    return SkyscrapersSession(
      id: id,
      seed: seed,
      tier: tier,
      actions: actions + action,
      activeMs: _checkedTime(measuredMs),
      completedMs: run.complete ? at : null,
    );
  }

  SkyscrapersSession withActiveTime(int measuredMs) => SkyscrapersSession(
    id: id,
    seed: seed,
    tier: tier,
    actions: actions,
    activeMs: _checkedTime(measuredMs),
  );

  int _checkedTime(int measuredMs) {
    if (completedMs != null || measuredMs < activeMs) {
      throw const SkyscrapersConflict();
    }
    return measuredMs;
  }

  @override
  bool isPrefixOf(SkyscrapersSession other) =>
      id == other.id &&
      seed == other.seed &&
      tier == other.tier &&
      other.actions.startsWith(actions);

  @override
  Map<String, Object?> toRow() => {
    'game': SkyscrapersDeck.gameId,
    'id': id,
    'seed': seed,
    'tier': tier.name,
    'actions': actions,
    'revision': revision,
    'generatorVersion': SkyscrapersDeck.generatorVersion,
    'scoreVersion': skyscrapersScoreVersion,
    'completedMs': completedMs,
    'activeMs': activeMs,
  };
}
