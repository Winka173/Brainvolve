import '../framework/active_training_clock.dart';
import '../framework/choice_run.dart';
import '../framework/reference_session.dart';
import 'kitchen_manager_rules.dart';

abstract interface class KitchenManagerStore {
  Future<KitchenManagerSession?> activeKitchenManager();
  Future<KitchenManagerSession?> latestKitchenManager();
  Future<KitchenManagerSession> startKitchenManager({
    required int seed,
    required KitchenManagerTier tier,
  });
  Future<KitchenManagerSession> saveKitchenManager(
    KitchenManagerSession previous,
    String action, {
    required int activeMs,
  });
  Future<KitchenManagerSession> saveKitchenManagerTime(
    KitchenManagerSession previous,
    int activeMs,
  );
  Future<void> discardKitchenManager(KitchenManagerSession session);
}

final class KitchenManagerConflict implements Exception {
  const KitchenManagerConflict();
}

final class KitchenManagerSession
    implements
        OrderedReferenceSession<KitchenManagerSession>,
        RoundCheckpoint<KitchenManagerRun> {
  KitchenManagerSession({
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
        seed > KitchenManagerDeck.maxSeed ||
        actions.length > maxActions(tier) ||
        activeMs < 0 ||
        activeMs > ActiveTrainingClock.maxMilliseconds ||
        (completion != null &&
            (completion < 0 || completion > 253402300799999)) ||
        replay().complete != (completion != null)) {
      throw const FormatException('Invalid Kitchen Manager checkpoint.');
    }
  }

  /// Each puzzle allows the edit budget, a check and an advance.
  static int maxActions(KitchenManagerTier tier) =>
      tier.rounds * (KitchenManagerRun.editLimit + 2) - 1;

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

  factory KitchenManagerSession.decode(Map<String, dynamic> row) {
    final id = row['id'];
    final seed = row['seed'];
    final tier = KitchenManagerTier.values
        .where((tier) => tier.name == row['tier'])
        .firstOrNull;
    final actions = row['actions'];
    final time = row['activeMs'];
    final completion = row['completedMs'];
    if (row.length != _fields.length ||
        !_fields.every(row.containsKey) ||
        row['game'] != KitchenManagerDeck.gameId ||
        row['generatorVersion'] != KitchenManagerDeck.generatorVersion ||
        row['scoreVersion'] != KitchenManagerRun.scoreVersion ||
        id is! String ||
        seed is! int ||
        tier == null ||
        actions is! String ||
        row['revision'] is! int ||
        row['revision'] != actions.length ||
        time is! int ||
        (completion != null && completion is! int)) {
      throw const FormatException('Unsupported Kitchen Manager checkpoint.');
    }
    return KitchenManagerSession(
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
  final KitchenManagerTier tier;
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
  KitchenManagerRun replay() {
    final run = KitchenManagerRun(KitchenManagerDeck(seed: seed, tier: tier));
    for (var index = 0; index < actions.length; index++) {
      if (!run.apply(actions[index])) {
        throw const FormatException('Invalid Kitchen Manager action history.');
      }
    }
    return run;
  }

  KitchenManagerSession advance(String action, int at, int measuredMs) {
    final run = replay();
    if (!run.apply(action)) throw const KitchenManagerConflict();
    return KitchenManagerSession(
      id: id,
      seed: seed,
      tier: tier,
      actions: actions + action,
      activeMs: _checkedTime(measuredMs),
      completedMs: run.complete ? at : null,
    );
  }

  KitchenManagerSession withActiveTime(int measuredMs) => KitchenManagerSession(
    id: id,
    seed: seed,
    tier: tier,
    actions: actions,
    activeMs: _checkedTime(measuredMs),
  );

  int _checkedTime(int measuredMs) {
    if (completedMs != null || measuredMs < activeMs) {
      throw const KitchenManagerConflict();
    }
    return measuredMs;
  }

  @override
  bool isPrefixOf(KitchenManagerSession other) =>
      id == other.id &&
      seed == other.seed &&
      tier == other.tier &&
      other.actions.startsWith(actions);

  @override
  Map<String, Object?> toRow() => {
    'game': KitchenManagerDeck.gameId,
    'id': id,
    'seed': seed,
    'tier': tier.name,
    'actions': actions,
    'revision': revision,
    'generatorVersion': KitchenManagerDeck.generatorVersion,
    'scoreVersion': KitchenManagerRun.scoreVersion,
    'completedMs': completedMs,
    'activeMs': activeMs,
  };
}
