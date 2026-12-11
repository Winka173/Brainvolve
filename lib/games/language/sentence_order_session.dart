import '../framework/active_training_clock.dart';
import '../framework/choice_run.dart';
import '../framework/reference_session.dart';
import 'sentence_order_rules.dart';

abstract interface class SentenceOrderStore {
  Future<SentenceOrderSession?> activeSentenceOrder();
  Future<SentenceOrderSession?> latestSentenceOrder();
  Future<SentenceOrderSession> startSentenceOrder({
    required int seed,
    required SentenceOrderTier tier,
  });
  Future<SentenceOrderSession> saveSentenceOrder(
    SentenceOrderSession previous,
    String action, {
    required int activeMs,
  });
  Future<SentenceOrderSession> saveSentenceOrderTime(
    SentenceOrderSession previous,
    int activeMs,
  );
  Future<void> discardSentenceOrder(SentenceOrderSession session);
}

final class SentenceOrderConflict implements Exception {
  const SentenceOrderConflict();
}

final class SentenceOrderSession
    implements
        OrderedReferenceSession<SentenceOrderSession>,
        RoundCheckpoint<SentenceOrderRun> {
  SentenceOrderSession({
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
        seed > SentenceOrderDeck.maxSeed ||
        actions.length > (SentenceOrderRun.editLimit + 2) * tier.rounds + 1 ||
        activeMs < 0 ||
        activeMs > ActiveTrainingClock.maxMilliseconds ||
        (completion != null &&
            (completion < 0 || completion > 253402300799999)) ||
        replay().complete != (completion != null)) {
      throw const FormatException('Invalid Sentence Order checkpoint.');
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

  factory SentenceOrderSession.decode(Map<String, dynamic> row) {
    final id = row['id'];
    final seed = row['seed'];
    final tier = SentenceOrderTier.values
        .where((tier) => tier.name == row['tier'])
        .firstOrNull;
    final actions = row['actions'];
    final time = row['activeMs'];
    final completion = row['completedMs'];
    if (row.length != _fields.length ||
        !_fields.every(row.containsKey) ||
        row['game'] != SentenceOrderDeck.gameId ||
        row['generatorVersion'] != SentenceOrderDeck.generatorVersion ||
        row['scoreVersion'] != SentenceOrderRun.scoreVersion ||
        id is! String ||
        seed is! int ||
        tier == null ||
        actions is! String ||
        row['revision'] is! int ||
        row['revision'] != actions.length ||
        time is! int ||
        (completion != null && completion is! int)) {
      throw const FormatException('Unsupported Sentence Order checkpoint.');
    }
    return SentenceOrderSession(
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
  final SentenceOrderTier tier;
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
  SentenceOrderRun replay() {
    final run = SentenceOrderRun(SentenceOrderDeck(seed: seed, tier: tier));
    for (var index = 0; index < actions.length; index++) {
      if (!run.apply(actions[index])) {
        throw const FormatException('Invalid Sentence Order action history.');
      }
    }
    return run;
  }

  SentenceOrderSession advance(String action, int at, int measuredMs) {
    final run = replay();
    if (!run.apply(action)) throw const SentenceOrderConflict();
    return SentenceOrderSession(
      id: id,
      seed: seed,
      tier: tier,
      actions: actions + action,
      activeMs: _checkedTime(measuredMs),
      completedMs: run.complete ? at : null,
    );
  }

  SentenceOrderSession withActiveTime(int measuredMs) => SentenceOrderSession(
    id: id,
    seed: seed,
    tier: tier,
    actions: actions,
    activeMs: _checkedTime(measuredMs),
  );

  int _checkedTime(int measuredMs) {
    if (completedMs != null || measuredMs < activeMs) {
      throw const SentenceOrderConflict();
    }
    return measuredMs;
  }

  @override
  bool isPrefixOf(SentenceOrderSession other) =>
      id == other.id &&
      seed == other.seed &&
      tier == other.tier &&
      other.actions.startsWith(actions);

  @override
  Map<String, Object?> toRow() => {
    'game': SentenceOrderDeck.gameId,
    'id': id,
    'seed': seed,
    'tier': tier.name,
    'actions': actions,
    'revision': revision,
    'generatorVersion': SentenceOrderDeck.generatorVersion,
    'scoreVersion': SentenceOrderRun.scoreVersion,
    'completedMs': completedMs,
    'activeMs': activeMs,
  };
}
