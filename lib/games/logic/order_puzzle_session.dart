import '../framework/active_training_clock.dart';
import '../framework/choice_run.dart';
import '../framework/reference_session.dart';
import 'order_puzzle_rules.dart';

abstract interface class OrderPuzzleStore {
  Future<OrderPuzzleSession?> activeOrderPuzzle();
  Future<OrderPuzzleSession?> latestOrderPuzzle();
  Future<OrderPuzzleSession> startOrderPuzzle({
    required int seed,
    required OrderPuzzleTier tier,
  });
  Future<OrderPuzzleSession> saveOrderPuzzle(
    OrderPuzzleSession previous,
    String action, {
    required int activeMs,
  });
  Future<OrderPuzzleSession> saveOrderPuzzleTime(
    OrderPuzzleSession previous,
    int activeMs,
  );
  Future<void> discardOrderPuzzle(OrderPuzzleSession session);
}

final class OrderPuzzleConflict implements Exception {
  const OrderPuzzleConflict();
}

final class OrderPuzzleSession
    implements
        OrderedReferenceSession<OrderPuzzleSession>,
        RoundCheckpoint<OrderPuzzleRun> {
  OrderPuzzleSession({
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
        seed > OrderPuzzleDeck.maxSeed ||
        actions.length > maxActions ||
        activeMs < 0 ||
        activeMs > ActiveTrainingClock.maxMilliseconds ||
        (completion != null &&
            (completion < 0 || completion > 253402300799999)) ||
        replay().complete != (completion != null)) {
      throw const FormatException('Invalid Order Puzzle checkpoint.');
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

  factory OrderPuzzleSession.decode(Map<String, dynamic> row) {
    final id = row['id'];
    final seed = row['seed'];
    final tier = OrderPuzzleTier.values
        .where((tier) => tier.name == row['tier'])
        .firstOrNull;
    final actions = row['actions'];
    final time = row['activeMs'];
    final completion = row['completedMs'];
    if (row.length != _fields.length ||
        !_fields.every(row.containsKey) ||
        row['game'] != OrderPuzzleDeck.gameId ||
        row['generatorVersion'] != OrderPuzzleDeck.generatorVersion ||
        row['scoreVersion'] != OrderPuzzleRun.scoreVersion ||
        id is! String ||
        seed is! int ||
        tier == null ||
        actions is! String ||
        row['revision'] is! int ||
        row['revision'] != actions.length ||
        time is! int ||
        (completion != null && completion is! int)) {
      throw const FormatException('Unsupported Order Puzzle checkpoint.');
    }
    return OrderPuzzleSession(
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
  final OrderPuzzleTier tier;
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
  OrderPuzzleRun replay() {
    final run = OrderPuzzleRun(OrderPuzzleDeck(seed: seed, tier: tier));
    for (var index = 0; index < actions.length; index++) {
      if (!run.apply(actions[index])) {
        throw const FormatException('Invalid Order Puzzle action history.');
      }
    }
    return run;
  }

  OrderPuzzleSession advance(String action, int at, int measuredMs) {
    final run = replay();
    if (!canEdit || !run.apply(action)) throw const OrderPuzzleConflict();
    return OrderPuzzleSession(
      id: id,
      seed: seed,
      tier: tier,
      actions: actions + action,
      activeMs: _checkedTime(measuredMs),
      completedMs: run.complete ? at : null,
    );
  }

  OrderPuzzleSession withActiveTime(int measuredMs) => OrderPuzzleSession(
    id: id,
    seed: seed,
    tier: tier,
    actions: actions,
    activeMs: _checkedTime(measuredMs),
  );

  int _checkedTime(int measuredMs) {
    if (completedMs != null || measuredMs < activeMs) {
      throw const OrderPuzzleConflict();
    }
    return measuredMs;
  }

  @override
  bool isPrefixOf(OrderPuzzleSession other) =>
      id == other.id &&
      seed == other.seed &&
      tier == other.tier &&
      other.actions.startsWith(actions);

  @override
  Map<String, Object?> toRow() => {
    'game': OrderPuzzleDeck.gameId,
    'id': id,
    'seed': seed,
    'tier': tier.name,
    'actions': actions,
    'revision': revision,
    'generatorVersion': OrderPuzzleDeck.generatorVersion,
    'scoreVersion': OrderPuzzleRun.scoreVersion,
    'completedMs': completedMs,
    'activeMs': activeMs,
  };
}
