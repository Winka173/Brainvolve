import '../framework/choice_run.dart';
import '../framework/seeded_random.dart';

enum RouteOptimizerTier {
  starter(rounds: 4, nodes: 6, checkpoint: false),
  standard(rounds: 5, nodes: 8, checkpoint: false),
  advanced(rounds: 5, nodes: 9, checkpoint: true);

  const RouteOptimizerTier({
    required this.rounds,
    required this.nodes,
    required this.checkpoint,
  });

  final int rounds;
  final int nodes;

  /// Whether the route must pass through a marked checkpoint.
  final bool checkpoint;
}

/// A road between two places with a travel cost.
typedef Road = ({int a, int b, int cost});

final class RouteMap {
  RouteMap({
    required Iterable<(int, int)> places,
    required Iterable<Road> roads,
    required this.start,
    required this.goal,
    this.via,
  }) : places = List.unmodifiable(places),
       roads = List.unmodifiable(roads);

  /// Grid positions of the places, row and column on a 3 by 3 layout.
  final List<(int, int)> places;
  final List<Road> roads;
  final int start;
  final int goal;

  /// A place the route must visit, if any.
  final int? via;

  int? cost(int a, int b) {
    for (final r in roads) {
      if ((r.a == a && r.b == b) || (r.a == b && r.b == a)) return r.cost;
    }
    return null;
  }

  List<int> neighbours(int place) => [
    for (final r in roads)
      if (r.a == place) r.b else if (r.b == place) r.a,
  ];

  /// Cheapest cost between two places by Dijkstra's algorithm.
  int distance(int from, int to) {
    final best = List<int?>.filled(places.length, null);
    final done = <int>{};
    best[from] = 0;
    while (true) {
      int? here;
      for (var i = 0; i < places.length; i++) {
        if (best[i] != null &&
            !done.contains(i) &&
            (here == null || best[i]! < best[here]!)) {
          here = i;
        }
      }
      if (here == null) return 1 << 30;
      if (here == to) return best[here]!;
      done.add(here);
      for (final next in neighbours(here)) {
        final through = best[here]! + cost(here, next)!;
        if (best[next] == null || through < best[next]!) best[next] = through;
      }
    }
  }

  /// The best cost of a route that never repeats a place and passes the
  /// checkpoint when there is one, by exhaustive search over simple routes.
  late final int optimum = () {
    var best = 1 << 30;
    final seen = {start};
    void walk(int here, int spent) {
      if (spent >= best) return;
      if (here == goal) {
        if (via == null || seen.contains(via)) best = spent;
        return;
      }
      for (final next in neighbours(here)) {
        if (seen.add(next)) {
          walk(next, spent + cost(here, next)!);
          seen.remove(next);
        }
      }
    }

    walk(start, 0);
    return best;
  }();

  /// Cost of a route through adjacent places, or null when it is broken.
  int? routeCost(List<int> route) {
    var total = 0;
    for (var i = 1; i < route.length; i++) {
      final c = cost(route[i - 1], route[i]);
      if (c == null) return null;
      total += c;
    }
    return total;
  }

  /// Whether [route] runs from start to goal, visits the checkpoint, and
  /// costs no more than the optimum.
  bool best(List<int> route) =>
      route.length >= 2 &&
      route.first == start &&
      route.last == goal &&
      (via == null || route.contains(via)) &&
      routeCost(route) == optimum;

  /// The route a hasty traveller takes: always the cheapest road onward.
  int? get greedyCost {
    final route = [start];
    while (route.last != goal) {
      final options = [
        for (final n in neighbours(route.last))
          if (!route.contains(n)) n,
      ];
      if (options.isEmpty) return null;
      options.sort((x, y) => cost(route.last, x)! - cost(route.last, y)!);
      route.add(options.first);
    }
    return routeCost(route);
  }
}

final class RouteOptimizerDeck {
  RouteOptimizerDeck({required int seed, required this.tier})
    : maps = _generate(seed, tier);

  RouteOptimizerDeck.practice()
    : tier = RouteOptimizerTier.starter,
      maps = List.unmodifiable([
        RouteMap(
          places: const [(0, 0), (0, 2), (2, 0), (2, 2)],
          roads: const [
            (a: 0, b: 1, cost: 1),
            (a: 1, b: 3, cost: 9),
            (a: 0, b: 2, cost: 3),
            (a: 2, b: 3, cost: 2),
          ],
          start: 0,
          goal: 3,
        ),
      ]);

  static const gameId = 'PRB08';
  static const generatorVersion = 1;
  static const maxSeed = SeededRandom.maxSeed;

  final RouteOptimizerTier tier;
  final List<RouteMap> maps;

  static List<RouteMap> _generate(int seed, RouteOptimizerTier tier) {
    if (seed < 1 || seed > maxSeed) throw ArgumentError.value(seed, 'seed');
    final random = SeededRandom(seed);
    return List.unmodifiable([
      for (var round = 0; round < tier.rounds; round++) _build(random, tier),
    ]);
  }

  static RouteMap _build(SeededRandom random, RouteOptimizerTier tier) {
    final grid = [
      for (var r = 0; r < 3; r++)
        for (var c = 0; c < 3; c++) (r, c),
    ];
    while (true) {
      random.shuffle(grid);
      final places = grid.take(tier.nodes).toList()
        ..sort((x, y) => x.$1 != y.$1 ? x.$1 - y.$1 : x.$2 - y.$2);
      final roads = <Road>[];
      for (var i = 0; i < places.length; i++) {
        for (var j = i + 1; j < places.length; j++) {
          final dr = (places[i].$1 - places[j].$1).abs();
          final dc = (places[i].$2 - places[j].$2).abs();
          // Neighbours on the layout, plus some diagonals.
          final near =
              dr + dc == 1 || (dr == 1 && dc == 1 && random.next(3) == 0);
          if (near) roads.add((a: i, b: j, cost: 1 + random.next(9)));
        }
      }
      final start = 0;
      final goal = places.length - 1;
      final via = tier.checkpoint ? 1 + random.next(places.length - 2) : null;
      final map = RouteMap(
        places: places,
        roads: roads,
        start: start,
        goal: goal,
        via: via,
      );
      if (map.optimum >= 1 << 29) continue;
      if (map.neighbours(start).length < 2) continue;
      // Above Starter, always taking the cheapest road must not be best.
      if (tier != RouteOptimizerTier.starter &&
          tier.checkpoint == false &&
          map.greedyCost == map.optimum) {
        continue;
      }
      return map;
    }
  }
}

final class RouteOptimizerRun implements RoundRun {
  RouteOptimizerRun(this.deck) {
    _reset();
  }

  static const scoreVersion = 1;
  static const advanceAction = ChoiceRun.advanceAction;
  static const checkAction = '+';
  static const clearAction = 'c';
  static const editLimit = 200;
  static const _placeBase = 0x0C00;
  static String placeAction(int place) =>
      String.fromCharCode(_placeBase + place);

  final RouteOptimizerDeck deck;
  final _route = <int>[];
  var _round = 0;
  var _edits = 0;
  var _totalCorrect = 0;
  var _reviewing = false;

  RouteMap get map => deck.maps[round];
  List<int> get route => List.unmodifiable(_route);
  int get edits => _edits;
  bool get exhausted => _edits >= editLimit;
  int get totalCorrect => _totalCorrect;
  int get spent => map.routeCost(_route) ?? 0;

  @override
  int get round => _round;
  @override
  int get roundCount => deck.maps.length;
  @override
  bool get reviewing => _reviewing;
  @override
  bool get correct => reviewing && map.best(_route);
  @override
  bool get complete => reviewing && round + 1 == roundCount;
  @override
  int get points => (100 * totalCorrect / roundCount).round();

  @override
  bool canApply(String action) {
    if (reviewing) return action == advanceAction && !complete;
    if (action == checkAction) {
      return (_route.isNotEmpty && _route.last == map.goal) || exhausted;
    }
    if (exhausted || action.length != 1) return false;
    if (action == clearAction) return _route.length > 1;
    final place = action.codeUnitAt(0) - _placeBase;
    if (place < 0 || place >= map.places.length) return false;
    // Cut back to a place already on the route, or step to a neighbour.
    if (_route.contains(place)) return place != _route.last;
    return map.cost(_route.last, place) != null && _route.last != map.goal;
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
      case clearAction:
        _edits++;
        _route
          ..clear()
          ..add(map.start);
      default:
        _edits++;
        final place = action.codeUnitAt(0) - _placeBase;
        final at = _route.indexOf(place);
        if (at >= 0) {
          _route.removeRange(at + 1, _route.length);
        } else {
          _route.add(place);
        }
    }
    return true;
  }

  void _reset() {
    _route
      ..clear()
      ..add(map.start);
    _edits = 0;
  }
}
