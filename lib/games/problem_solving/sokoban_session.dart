import '../framework/active_training_clock.dart';
import '../framework/choice_run.dart';
import '../framework/reference_session.dart';
import 'sokoban_rules.dart';

abstract interface class SokobanStore {
  Future<SokobanSession?> activeSokoban();
  Future<SokobanSession?> latestSokoban();
  Future<SokobanSession> startSokoban({
    required int seed,
    required SokobanTier tier,
  });
  Future<SokobanSession> saveSokoban(
    SokobanSession previous,
    String action, {
    required int activeMs,
  });
  Future<SokobanSession> saveSokobanTime(SokobanSession previous, int activeMs);
  Future<void> discardSokoban(SokobanSession session);
}

final class SokobanConflict implements Exception {
  const SokobanConflict();
}

final class SokobanSession
    implements
        OrderedReferenceSession<SokobanSession>,
        RoundCheckpoint<SokobanRun> {
  SokobanSession({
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
        seed > SokobanDeck.maxSeed ||
        actions.length > maxActions(tier) ||
        activeMs < 0 ||
        activeMs > ActiveTrainingClock.maxMilliseconds ||
        (completion != null &&
            (completion < 0 || completion > 253402300799999)) ||
        replay().complete != (completion != null)) {
      throw const FormatException('Invalid Sokoban checkpoint.');
    }
  }

  /// Each puzzle allows the edit budget, a check and an advance.
  static int maxActions(SokobanTier tier) =>
      tier.rounds * (SokobanRun.editLimit + 2) - 1;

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

  factory SokobanSession.decode(Map<String, dynamic> row) {
    final id = row['id'];
    final seed = row['seed'];
    final tier = SokobanTier.values
        .where((tier) => tier.name == row['tier'])
        .firstOrNull;
    final actions = row['actions'];
    final time = row['activeMs'];
    final completion = row['completedMs'];
    if (row.length != _fields.length ||
        !_fields.every(row.containsKey) ||
        row['game'] != SokobanDeck.gameId ||
        row['generatorVersion'] != SokobanDeck.generatorVersion ||
        row['scoreVersion'] != SokobanRun.scoreVersion ||
        id is! String ||
        seed is! int ||
        tier == null ||
        actions is! String ||
        row['revision'] is! int ||
        row['revision'] != actions.length ||
        time is! int ||
        (completion != null && completion is! int)) {
      throw const FormatException('Unsupported Sokoban checkpoint.');
    }
    return SokobanSession(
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
  final SokobanTier tier;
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

  static (int, SokobanDeck)? _deck;

  @override
  SokobanRun replay() {
    // Building the levels is a search; every step replays the same ones.
    var last = _deck;
    if (last == null || last.$1 != seed || last.$2.tier != tier) {
      last = _deck = (seed, SokobanDeck(seed: seed, tier: tier));
    }
    final run = SokobanRun(last.$2);
    for (var index = 0; index < actions.length; index++) {
      if (!run.apply(actions[index])) {
        throw const FormatException('Invalid Sokoban action history.');
      }
    }
    return run;
  }

  SokobanSession advance(String action, int at, int measuredMs) {
    final run = replay();
    if (!run.apply(action)) throw const SokobanConflict();
    return SokobanSession(
      id: id,
      seed: seed,
      tier: tier,
      actions: actions + action,
      activeMs: _checkedTime(measuredMs),
      completedMs: run.complete ? at : null,
    );
  }

  SokobanSession withActiveTime(int measuredMs) => SokobanSession(
    id: id,
    seed: seed,
    tier: tier,
    actions: actions,
    activeMs: _checkedTime(measuredMs),
  );

  int _checkedTime(int measuredMs) {
    if (completedMs != null || measuredMs < activeMs) {
      throw const SokobanConflict();
    }
    return measuredMs;
  }

  @override
  bool isPrefixOf(SokobanSession other) =>
      id == other.id &&
      seed == other.seed &&
      tier == other.tier &&
      other.actions.startsWith(actions);

  @override
  Map<String, Object?> toRow() => {
    'game': SokobanDeck.gameId,
    'id': id,
    'seed': seed,
    'tier': tier.name,
    'actions': actions,
    'revision': revision,
    'generatorVersion': SokobanDeck.generatorVersion,
    'scoreVersion': SokobanRun.scoreVersion,
    'completedMs': completedMs,
    'activeMs': activeMs,
  };
}
