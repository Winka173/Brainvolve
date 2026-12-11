import '../framework/active_training_clock.dart';
import '../framework/choice_run.dart';
import '../framework/reference_session.dart';
import 'grammar_fix_rules.dart';

abstract interface class GrammarFixStore {
  Future<GrammarFixSession?> activeGrammarFix();
  Future<GrammarFixSession?> latestGrammarFix();
  Future<GrammarFixSession> startGrammarFix({
    required int seed,
    required GrammarFixTier tier,
  });
  Future<GrammarFixSession> saveGrammarFix(
    GrammarFixSession previous,
    String action, {
    required int activeMs,
  });
  Future<GrammarFixSession> saveGrammarFixTime(
    GrammarFixSession previous,
    int activeMs,
  );
  Future<void> discardGrammarFix(GrammarFixSession session);
}

final class GrammarFixConflict implements Exception {
  const GrammarFixConflict();
}

final class GrammarFixSession
    implements
        OrderedReferenceSession<GrammarFixSession>,
        RoundCheckpoint<GrammarFixRun> {
  GrammarFixSession({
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
        seed > GrammarFixDeck.maxSeed ||
        actions.length > 2 * tier.rounds ||
        activeMs < 0 ||
        activeMs > ActiveTrainingClock.maxMilliseconds ||
        (completion != null &&
            (completion < 0 || completion > 253402300799999)) ||
        replay().complete != (completion != null)) {
      throw const FormatException('Invalid Grammar Fix checkpoint.');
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

  factory GrammarFixSession.decode(Map<String, dynamic> row) {
    final id = row['id'];
    final seed = row['seed'];
    final tier = GrammarFixTier.values
        .where((tier) => tier.name == row['tier'])
        .firstOrNull;
    final actions = row['actions'];
    final time = row['activeMs'];
    final completion = row['completedMs'];
    if (row.length != _fields.length ||
        !_fields.every(row.containsKey) ||
        row['game'] != GrammarFixDeck.gameId ||
        row['generatorVersion'] != GrammarFixDeck.generatorVersion ||
        row['scoreVersion'] != GrammarFixRun.scoreVersion ||
        id is! String ||
        seed is! int ||
        tier == null ||
        actions is! String ||
        row['revision'] is! int ||
        row['revision'] != actions.length ||
        time is! int ||
        (completion != null && completion is! int)) {
      throw const FormatException('Unsupported Grammar Fix checkpoint.');
    }
    return GrammarFixSession(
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
  final GrammarFixTier tier;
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
  GrammarFixRun replay() {
    final run = GrammarFixRun(GrammarFixDeck(seed: seed, tier: tier));
    for (var index = 0; index < actions.length; index++) {
      if (!run.apply(actions[index])) {
        throw const FormatException('Invalid Grammar Fix action history.');
      }
    }
    return run;
  }

  GrammarFixSession advance(String action, int at, int measuredMs) {
    final run = replay();
    if (!run.apply(action)) throw const GrammarFixConflict();
    return GrammarFixSession(
      id: id,
      seed: seed,
      tier: tier,
      actions: actions + action,
      activeMs: _checkedTime(measuredMs),
      completedMs: run.complete ? at : null,
    );
  }

  GrammarFixSession withActiveTime(int measuredMs) => GrammarFixSession(
    id: id,
    seed: seed,
    tier: tier,
    actions: actions,
    activeMs: _checkedTime(measuredMs),
  );

  int _checkedTime(int measuredMs) {
    if (completedMs != null || measuredMs < activeMs) {
      throw const GrammarFixConflict();
    }
    return measuredMs;
  }

  @override
  bool isPrefixOf(GrammarFixSession other) =>
      id == other.id &&
      seed == other.seed &&
      tier == other.tier &&
      other.actions.startsWith(actions);

  @override
  Map<String, Object?> toRow() => {
    'game': GrammarFixDeck.gameId,
    'id': id,
    'seed': seed,
    'tier': tier.name,
    'actions': actions,
    'revision': revision,
    'generatorVersion': GrammarFixDeck.generatorVersion,
    'scoreVersion': GrammarFixRun.scoreVersion,
    'completedMs': completedMs,
    'activeMs': activeMs,
  };
}
