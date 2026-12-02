import '../framework/active_training_clock.dart';
import '../framework/reference_session.dart';
import 'card_match_rules.dart';

abstract interface class CardMatchStore {
  Future<CardMatchSession?> activeCardMatch();
  Future<CardMatchSession?> latestCardMatch();
  Future<CardMatchSession> startCardMatch({
    required int seed,
    required CardMatchTier tier,
  });
  Future<CardMatchSession> saveCardMatch(
    CardMatchSession previous,
    String action, {
    required int activeMs,
  });
  Future<CardMatchSession> saveCardMatchTime(
    CardMatchSession previous,
    int activeMs,
  );
  Future<void> discardCardMatch(CardMatchSession session);
}

final class CardMatchConflict implements Exception {
  const CardMatchConflict();
}

final class CardMatchSession
    implements
        OrderedReferenceSession<CardMatchSession>,
        MeasuredReferenceSession {
  CardMatchSession({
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
        seed > CardMatchDeck.maxSeed ||
        actions.length > CardMatchRun.maxAttempts * 3 ||
        activeMs < 0 ||
        activeMs > ActiveTrainingClock.maxMilliseconds ||
        (completion != null &&
            (completion < 0 || completion > 253402300799999)) ||
        replay().complete != (completion != null)) {
      throw const FormatException('Invalid Card Match checkpoint.');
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

  factory CardMatchSession.decode(Map<String, dynamic> row) {
    final id = row['id'];
    final seed = row['seed'];
    final tier = CardMatchTier.values
        .where((tier) => tier.name == row['tier'])
        .firstOrNull;
    final actions = row['actions'];
    final time = row['activeMs'];
    final completion = row['completedMs'];
    if (row.length != _fields.length ||
        !_fields.every(row.containsKey) ||
        row['game'] != CardMatchDeck.gameId ||
        row['generatorVersion'] != CardMatchDeck.generatorVersion ||
        row['scoreVersion'] != CardMatchRun.scoreVersion ||
        id is! String ||
        seed is! int ||
        tier == null ||
        actions is! String ||
        row['revision'] is! int ||
        row['revision'] != actions.length ||
        time is! int ||
        (completion != null && completion is! int)) {
      throw const FormatException('Unsupported Card Match checkpoint.');
    }
    return CardMatchSession(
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
  final int seed;
  final CardMatchTier tier;
  final String actions;
  @override
  final int activeMs;
  @override
  final int? completedMs;
  @override
  int get revision => actions.length;

  CardMatchRun replay() {
    final run = CardMatchRun(CardMatchDeck(seed: seed, tier: tier));
    for (var index = 0; index < actions.length; index++) {
      if (!run.apply(actions[index])) {
        throw const FormatException('Invalid Card Match action history.');
      }
    }
    return run;
  }

  CardMatchSession advance(String action, int at, int measuredMs) {
    final run = replay();
    if (!run.apply(action)) throw const CardMatchConflict();
    return CardMatchSession(
      id: id,
      seed: seed,
      tier: tier,
      actions: actions + action,
      activeMs: _checkedTime(measuredMs),
      completedMs: run.complete ? at : null,
    );
  }

  CardMatchSession withActiveTime(int measuredMs) => CardMatchSession(
    id: id,
    seed: seed,
    tier: tier,
    actions: actions,
    activeMs: _checkedTime(measuredMs),
  );

  int _checkedTime(int measuredMs) {
    if (completedMs != null || measuredMs < activeMs) {
      throw const CardMatchConflict();
    }
    return measuredMs;
  }

  @override
  bool isPrefixOf(CardMatchSession other) =>
      id == other.id &&
      seed == other.seed &&
      tier == other.tier &&
      other.actions.startsWith(actions);

  @override
  Map<String, Object?> toRow() => {
    'game': CardMatchDeck.gameId,
    'id': id,
    'seed': seed,
    'tier': tier.name,
    'actions': actions,
    'revision': revision,
    'generatorVersion': CardMatchDeck.generatorVersion,
    'scoreVersion': CardMatchRun.scoreVersion,
    'completedMs': completedMs,
    'activeMs': activeMs,
  };
}
