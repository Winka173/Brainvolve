import '../framework/active_training_clock.dart';
import '../framework/choice_run.dart';
import '../framework/reference_session.dart';
import 'deduction_cards_rules.dart';

abstract interface class DeductionCardsStore {
  Future<DeductionCardsSession?> activeDeductionCards();
  Future<DeductionCardsSession?> latestDeductionCards();
  Future<DeductionCardsSession> startDeductionCards({
    required int seed,
    required DeductionCardsTier tier,
  });
  Future<DeductionCardsSession> saveDeductionCards(
    DeductionCardsSession previous,
    String action, {
    required int activeMs,
  });
  Future<DeductionCardsSession> saveDeductionCardsTime(
    DeductionCardsSession previous,
    int activeMs,
  );
  Future<void> discardDeductionCards(DeductionCardsSession session);
}

final class DeductionCardsConflict implements Exception {
  const DeductionCardsConflict();
}

final class DeductionCardsSession
    implements
        OrderedReferenceSession<DeductionCardsSession>,
        RoundCheckpoint<DeductionCardsRun> {
  DeductionCardsSession({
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
        seed > DeductionCardsDeck.maxSeed ||
        actions.length > maxActions ||
        activeMs < 0 ||
        activeMs > ActiveTrainingClock.maxMilliseconds ||
        (completion != null &&
            (completion < 0 || completion > 253402300799999)) ||
        replay().complete != (completion != null)) {
      throw const FormatException('Invalid Deduction Cards checkpoint.');
    }
  }

  static const maxActions = 1024;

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

  factory DeductionCardsSession.decode(Map<String, dynamic> row) {
    final id = row['id'];
    final seed = row['seed'];
    final tier = DeductionCardsTier.values
        .where((tier) => tier.name == row['tier'])
        .firstOrNull;
    final actions = row['actions'];
    final time = row['activeMs'];
    final completion = row['completedMs'];
    if (row.length != _fields.length ||
        !_fields.every(row.containsKey) ||
        row['game'] != DeductionCardsDeck.gameId ||
        row['generatorVersion'] != DeductionCardsDeck.generatorVersion ||
        row['scoreVersion'] != DeductionCardsRun.scoreVersion ||
        id is! String ||
        seed is! int ||
        tier == null ||
        actions is! String ||
        row['revision'] is! int ||
        row['revision'] != actions.length ||
        time is! int ||
        (completion != null && completion is! int)) {
      throw const FormatException('Unsupported Deduction Cards checkpoint.');
    }
    return DeductionCardsSession(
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
  final DeductionCardsTier tier;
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
  bool get canEdit => completedMs == null && revision < maxActions;

  @override
  DeductionCardsRun replay() {
    final run = DeductionCardsRun(DeductionCardsDeck(seed: seed, tier: tier));
    for (var index = 0; index < actions.length; index++) {
      if (!run.apply(actions[index])) {
        throw const FormatException('Invalid Deduction Cards action history.');
      }
    }
    return run;
  }

  DeductionCardsSession advance(String action, int at, int measuredMs) {
    final run = replay();
    if (!canEdit || !run.apply(action)) throw const DeductionCardsConflict();
    return DeductionCardsSession(
      id: id,
      seed: seed,
      tier: tier,
      actions: actions + action,
      activeMs: _checkedTime(measuredMs),
      completedMs: run.complete ? at : null,
    );
  }

  DeductionCardsSession withActiveTime(int measuredMs) => DeductionCardsSession(
    id: id,
    seed: seed,
    tier: tier,
    actions: actions,
    activeMs: _checkedTime(measuredMs),
  );

  int _checkedTime(int measuredMs) {
    if (completedMs != null || measuredMs < activeMs) {
      throw const DeductionCardsConflict();
    }
    return measuredMs;
  }

  @override
  bool isPrefixOf(DeductionCardsSession other) =>
      id == other.id &&
      seed == other.seed &&
      tier == other.tier &&
      other.actions.startsWith(actions);

  @override
  Map<String, Object?> toRow() => {
    'game': DeductionCardsDeck.gameId,
    'id': id,
    'seed': seed,
    'tier': tier.name,
    'actions': actions,
    'revision': revision,
    'generatorVersion': DeductionCardsDeck.generatorVersion,
    'scoreVersion': DeductionCardsRun.scoreVersion,
    'completedMs': completedMs,
    'activeMs': activeMs,
  };
}
