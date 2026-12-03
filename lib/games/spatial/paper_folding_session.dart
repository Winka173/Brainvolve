import '../framework/active_training_clock.dart';
import '../framework/choice_run.dart';
import '../framework/reference_session.dart';
import 'paper_folding_rules.dart';

abstract interface class PaperFoldingStore {
  Future<PaperFoldingSession?> activePaperFolding();
  Future<PaperFoldingSession?> latestPaperFolding();
  Future<PaperFoldingSession> startPaperFolding({
    required int seed,
    required PaperFoldingTier tier,
  });
  Future<PaperFoldingSession> savePaperFolding(
    PaperFoldingSession previous,
    String action, {
    required int activeMs,
  });
  Future<PaperFoldingSession> savePaperFoldingTime(
    PaperFoldingSession previous,
    int activeMs,
  );
  Future<void> discardPaperFolding(PaperFoldingSession session);
}

final class PaperFoldingConflict implements Exception {
  const PaperFoldingConflict();
}

final class PaperFoldingSession
    implements
        OrderedReferenceSession<PaperFoldingSession>,
        RoundCheckpoint<PaperFoldingRun> {
  PaperFoldingSession({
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
        seed > PaperFoldingDeck.maxSeed ||
        actions.length > 1024 ||
        activeMs < 0 ||
        activeMs > ActiveTrainingClock.maxMilliseconds ||
        (completion != null &&
            (completion < 0 || completion > 253402300799999)) ||
        replay().complete != (completion != null)) {
      throw const FormatException('Invalid Paper Folding checkpoint.');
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

  factory PaperFoldingSession.decode(Map<String, dynamic> row) {
    final id = row['id'];
    final seed = row['seed'];
    final tier = PaperFoldingTier.values
        .where((tier) => tier.name == row['tier'])
        .firstOrNull;
    final actions = row['actions'];
    final time = row['activeMs'];
    final completion = row['completedMs'];
    if (row.length != _fields.length ||
        !_fields.every(row.containsKey) ||
        row['game'] != PaperFoldingDeck.gameId ||
        row['generatorVersion'] != PaperFoldingDeck.generatorVersion ||
        row['scoreVersion'] != PaperFoldingRun.scoreVersion ||
        id is! String ||
        seed is! int ||
        tier == null ||
        actions is! String ||
        row['revision'] is! int ||
        row['revision'] != actions.length ||
        time is! int ||
        (completion != null && completion is! int)) {
      throw const FormatException('Unsupported Paper Folding checkpoint.');
    }
    return PaperFoldingSession(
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
  final PaperFoldingTier tier;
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
  PaperFoldingRun replay() {
    final run = PaperFoldingRun(PaperFoldingDeck(seed: seed, tier: tier));
    for (var index = 0; index < actions.length; index++) {
      if (!run.apply(actions[index])) {
        throw const FormatException('Invalid Paper Folding action history.');
      }
    }
    return run;
  }

  PaperFoldingSession advance(String action, int at, int measuredMs) {
    final run = replay();
    if (!run.apply(action)) throw const PaperFoldingConflict();
    return PaperFoldingSession(
      id: id,
      seed: seed,
      tier: tier,
      actions: actions + action,
      activeMs: _checkedTime(measuredMs),
      completedMs: run.complete ? at : null,
    );
  }

  PaperFoldingSession withActiveTime(int measuredMs) => PaperFoldingSession(
    id: id,
    seed: seed,
    tier: tier,
    actions: actions,
    activeMs: _checkedTime(measuredMs),
  );

  int _checkedTime(int measuredMs) {
    if (completedMs != null || measuredMs < activeMs) {
      throw const PaperFoldingConflict();
    }
    return measuredMs;
  }

  @override
  bool isPrefixOf(PaperFoldingSession other) =>
      id == other.id &&
      seed == other.seed &&
      tier == other.tier &&
      other.actions.startsWith(actions);

  @override
  Map<String, Object?> toRow() => {
    'game': PaperFoldingDeck.gameId,
    'id': id,
    'seed': seed,
    'tier': tier.name,
    'actions': actions,
    'revision': revision,
    'generatorVersion': PaperFoldingDeck.generatorVersion,
    'scoreVersion': PaperFoldingRun.scoreVersion,
    'completedMs': completedMs,
    'activeMs': activeMs,
  };
}
