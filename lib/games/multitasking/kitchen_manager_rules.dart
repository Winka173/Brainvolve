import '../framework/choice_run.dart';
import '../framework/seeded_random.dart';

enum KitchenManagerTier {
  starter(rounds: 4, orders: 4, stations: 2),
  standard(rounds: 4, orders: 6, stations: 2),
  advanced(rounds: 4, orders: 7, stations: 3);

  const KitchenManagerTier({
    required this.rounds,
    required this.orders,
    required this.stations,
  });

  final int rounds;
  final int orders;
  final int stations;
}

/// A fictional order: minutes of preparation and the minute it is due.
typedef Order = ({int prep, int due});

final class Kitchen {
  Kitchen(Iterable<Order> orders, this.stations)
    : orders = List.unmodifiable(orders);

  /// Orders in ticket order; each station cooks its orders in this order.
  final List<Order> orders;
  final int stations;

  /// The minute each order is ready under [plan] (a station per order).
  List<int> ready(List<int> plan) {
    final clock = List.filled(stations, 0);
    return [
      for (final (i, order) in orders.indexed) clock[plan[i]] += order.prep,
    ];
  }

  /// Whether every order is ready by the minute it is due.
  bool onTime(List<int> plan) {
    final times = ready(plan);
    return [
      for (final (i, order) in orders.indexed) times[i] <= order.due,
    ].every((ok) => ok);
  }

  int get planCount {
    var total = 1;
    for (var i = 0; i < orders.length; i++) {
      total *= stations;
    }
    return total;
  }

  /// Every plan, for exhaustive checks.
  Iterable<List<int>> get plans sync* {
    for (var code = 0; code < planCount; code++) {
      var rest = code;
      yield [
        for (var i = 0; i < orders.length; i++)
          () {
            final v = rest % stations;
            rest ~/= stations;
            return v;
          }(),
      ];
    }
  }
}

final class KitchenManagerDeck {
  KitchenManagerDeck({required int seed, required this.tier})
    : kitchens = _generate(seed, tier);

  KitchenManagerDeck.practice()
    : tier = KitchenManagerTier.starter,
      kitchens = List.unmodifiable([
        Kitchen(const [(prep: 3, due: 3), (prep: 2, due: 2)], 2),
      ]);

  static const gameId = 'MUL05';
  static const generatorVersion = 1;
  static const maxSeed = SeededRandom.maxSeed;

  final KitchenManagerTier tier;
  final List<Kitchen> kitchens;

  static List<Kitchen> _generate(int seed, KitchenManagerTier tier) {
    if (seed < 1 || seed > maxSeed) throw ArgumentError.value(seed, 'seed');
    final random = SeededRandom(seed);
    return List.unmodifiable([
      for (var round = 0; round < tier.rounds; round++) _build(random, tier),
    ]);
  }

  /// Plants a plan, sets each due time a little after its planted ready
  /// time, and keeps kitchens where few plans work and all on one station
  /// does not.
  static Kitchen _build(SeededRandom random, KitchenManagerTier tier) {
    while (true) {
      final planted = [
        for (var i = 0; i < tier.orders; i++) random.next(tier.stations),
      ];
      final preps = [for (var i = 0; i < tier.orders; i++) 1 + random.next(5)];
      final probe = Kitchen([
        for (final p in preps) (prep: p, due: 99),
      ], tier.stations);
      final times = probe.ready(planted);
      final kitchen = Kitchen([
        for (var i = 0; i < tier.orders; i++)
          (prep: preps[i], due: times[i] + random.next(2)),
      ], tier.stations);
      if (kitchen.onTime(List.filled(tier.orders, 0))) continue;
      var good = 0;
      for (final plan in kitchen.plans) {
        if (kitchen.onTime(plan) && ++good * 4 > kitchen.planCount) break;
      }
      if (good * 4 > kitchen.planCount) continue;
      return kitchen;
    }
  }
}

final class KitchenManagerRun implements RoundRun {
  KitchenManagerRun(this.deck) {
    _reset();
  }

  static const scoreVersion = 1;
  static const advanceAction = ChoiceRun.advanceAction;
  static const checkAction = '+';
  static const editLimit = 200;
  static const _orderBase = 0x0C00;
  static String orderAction(int order) =>
      String.fromCharCode(_orderBase + order);

  final KitchenManagerDeck deck;
  final _plan = <int>[];
  var _round = 0;
  var _edits = 0;
  var _totalCorrect = 0;
  var _reviewing = false;

  Kitchen get kitchen => deck.kitchens[round];
  List<int> get plan => List.unmodifiable(_plan);
  List<int> get ready => kitchen.ready(_plan);
  int get late => [
    for (final (i, t) in ready.indexed)
      if (t > kitchen.orders[i].due) i,
  ].length;
  int get edits => _edits;
  bool get exhausted => _edits >= editLimit;
  int get totalCorrect => _totalCorrect;

  @override
  int get round => _round;
  @override
  int get roundCount => deck.kitchens.length;
  @override
  bool get reviewing => _reviewing;
  @override
  bool get correct => reviewing && kitchen.onTime(_plan);
  @override
  bool get complete => reviewing && round + 1 == roundCount;
  @override
  int get points => (100 * totalCorrect / roundCount).round();

  @override
  bool canApply(String action) {
    if (reviewing) return action == advanceAction && !complete;
    if (action == checkAction) return true;
    if (exhausted || action.length != 1) return false;
    final order = action.codeUnitAt(0) - _orderBase;
    return order >= 0 && order < _plan.length;
  }

  @override
  bool apply(String action) {
    if (!canApply(action)) return false;
    switch (action) {
      case advanceAction:
        _round++;
        _reviewing = false;
        _reset();
      case checkAction:
        _reviewing = true;
        if (correct) _totalCorrect++;
      default:
        _edits++;
        final order = action.codeUnitAt(0) - _orderBase;
        _plan[order] = (_plan[order] + 1) % kitchen.stations;
    }
    return true;
  }

  void _reset() {
    _plan
      ..clear()
      ..addAll(List.filled(kitchen.orders.length, 0));
    _edits = 0;
  }
}
