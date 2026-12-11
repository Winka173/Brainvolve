import '../framework/active_training_clock.dart';
import '../framework/choice_run.dart';
import '../framework/reference_session.dart';
import 'shadow_match_rules.dart';

abstract interface class ShadowMatchStore {
  Future<ShadowMatchSession?> activeShadowMatch();
  Future<ShadowMatchSession?> latestShadowMatch();
  Future<ShadowMatchSession> startShadowMatch({
    required int seed,
    required ShadowMatchTier tier,
  });
  Future<ShadowMatchSession> saveShadowMatch(
    ShadowMatchSession previous,
    String action, {
    required int activeMs,
  });
  Future<ShadowMatchSession> saveShadowMatchTime(
    ShadowMatchSession previous,
    int activeMs,
  );
  Future<void> discardShadowMatch(ShadowMatchSession session);
}

final class ShadowMatchConflict implements Exception {
  const ShadowMatchConflict();
}

final class ShadowMatchSession
    implements
        OrderedReferenceSession<ShadowMatchSession>,
        RoundCheckpoint<ShadowMatchRun> {
  ShadowMatchSession({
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
        seed > ShadowMatchDeck.maxSeed ||
        actions.length > 1024 ||
        activeMs < 0 ||
        activeMs > ActiveTrainingClock.maxMilliseconds ||
        (completion != null &&
            (completion < 0 || completion > 253402300799999)) ||
        replay().complete != (completion != null)) {
      throw const FormatException('Invalid Shadow Match checkpoint.');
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

  factory ShadowMatchSession.decode(Map<String, dynamic> row) {
    final id = row['id'];
    final seed = row['seed'];
    final tier = ShadowMatchTier.values
        .where((tier) => tier.name == row['tier'])
        .firstOrNull;
    final actions = row['actions'];
    final time = row['activeMs'];
    final completion = row['completedMs'];
    if (row.length != _fields.length ||
        !_fields.every(row.containsKey) ||
        row['game'] != ShadowMatchDeck.gameId ||
        row['generatorVersion'] != ShadowMatchDeck.generatorVersion ||
        row['scoreVersion'] != ShadowMatchRun.scoreVersion ||
        id is! String ||
        seed is! int ||
        tier == null ||
        actions is! String ||
        row['revision'] is! int ||
        row['revision'] != actions.length ||
        time is! int ||
        (completion != null && completion is! int)) {
      throw const FormatException('Unsupported Shadow Match checkpoint.');
    }
    return ShadowMatchSession(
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
  final ShadowMatchTier tier;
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
  ShadowMatchRun replay() {
    final run = ShadowMatchRun(ShadowMatchDeck(seed: seed, tier: tier));
    for (var index = 0; index < actions.length; index++) {
      if (!run.apply(actions[index])) {
        throw const FormatException('Invalid Shadow Match action history.');
      }
    }
    return run;
  }

  ShadowMatchSession advance(String action, int at, int measuredMs) {
    final run = replay();
    if (!run.apply(action)) throw const ShadowMatchConflict();
    return ShadowMatchSession(
      id: id,
      seed: seed,
      tier: tier,
      actions: actions + action,
      activeMs: _checkedTime(measuredMs),
      completedMs: run.complete ? at : null,
    );
  }

  ShadowMatchSession withActiveTime(int measuredMs) => ShadowMatchSession(
    id: id,
    seed: seed,
    tier: tier,
    actions: actions,
    activeMs: _checkedTime(measuredMs),
  );

  int _checkedTime(int measuredMs) {
    if (completedMs != null || measuredMs < activeMs) {
      throw const ShadowMatchConflict();
    }
    return measuredMs;
  }

  @override
  bool isPrefixOf(ShadowMatchSession other) =>
      id == other.id &&
      seed == other.seed &&
      tier == other.tier &&
      other.actions.startsWith(actions);

  @override
  Map<String, Object?> toRow() => {
    'game': ShadowMatchDeck.gameId,
    'id': id,
    'seed': seed,
    'tier': tier.name,
    'actions': actions,
    'revision': revision,
    'generatorVersion': ShadowMatchDeck.generatorVersion,
    'scoreVersion': ShadowMatchRun.scoreVersion,
    'completedMs': completedMs,
    'activeMs': activeMs,
  };
}
