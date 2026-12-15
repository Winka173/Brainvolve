import '../framework/choice_run.dart';
import '../framework/seeded_random.dart';

/// Flight Path (turn by turn): every turn you may turn one plane left or
/// right, then all planes fly one cell forward. Land each plane on the
/// runway of its colour without leaving the map or colliding.
enum FlightPathTier {
  starter(6, 2, 2),
  standard(7, 2, 2),
  advanced(7, 3, 1);

  const FlightPathTier(this.size, this.planes, this.rounds);

  final int size;
  final int planes;
  final int rounds;
}

/// Headings: 0 up, 1 right, 2 down, 3 left.
const flightSteps = [(-1, 0), (0, 1), (1, 0), (0, -1)];

typedef Plane = ({int cell, int heading});

final class FlightMap {
  FlightMap._(this.size, List<Plane> planes, List<int> runways, this.turns)
    : planes = List.unmodifiable(planes),
      runways = List.unmodifiable(runways);

  final int size;
  final List<Plane> planes;

  /// The runway cell of each plane.
  final List<int> runways;

  /// Turns allowed.
  final int turns;
}

enum PlaneState { flying, landed, crashed }

/// One turn: optionally turn [plane] by [turn] (-1 left, 1 right), then
/// move every flying plane. Returns new planes and states.
(List<Plane>, List<PlaneState>) flightTurn(
  FlightMap map,
  List<Plane> planes,
  List<PlaneState> states, {
  int? plane,
  int turn = 0,
}) {
  final n = map.size;
  final next = [...planes];
  final now = [...states];
  if (plane != null && now[plane] == PlaneState.flying) {
    next[plane] = (
      cell: next[plane].cell,
      heading: (next[plane].heading + turn) % 4,
    );
  }
  final from = [for (final p in next) p.cell];
  for (var i = 0; i < next.length; i++) {
    if (now[i] != PlaneState.flying) continue;
    final (dr, dc) = flightSteps[next[i].heading];
    final r = next[i].cell ~/ n + dr, c = next[i].cell % n + dc;
    if (r < 0 || c < 0 || r >= n || c >= n) {
      now[i] = PlaneState.crashed;
      continue;
    }
    next[i] = (cell: r * n + c, heading: next[i].heading);
  }
  // Collisions: two flying planes on one cell, or swapping cells.
  for (var i = 0; i < next.length; i++) {
    for (var j = i + 1; j < next.length; j++) {
      if (now[i] != PlaneState.flying || now[j] != PlaneState.flying) continue;
      final same = next[i].cell == next[j].cell;
      final swap = next[i].cell == from[j] && next[j].cell == from[i];
      if (same || swap) now[i] = now[j] = PlaneState.crashed;
    }
  }
  for (var i = 0; i < next.length; i++) {
    if (now[i] == PlaneState.flying && next[i].cell == map.runways[i]) {
      now[i] = PlaneState.landed;
    }
  }
  return (next, now);
}

/// Whether every plane can land within the turn limit (search with a node
/// budget; null when the budget runs out).
bool? flightSolvable(FlightMap map, {int budget = 150000}) {
  var nodes = 0;
  final seen = <String>{};
  bool? go(List<Plane> planes, List<PlaneState> states, int left) {
    if (states.every((s) => s == PlaneState.landed)) return true;
    if (states.contains(PlaneState.crashed) || left == 0) return false;
    if (++nodes > budget) return null;
    final key =
        '$left|${[for (var i = 0; i < planes.length; i++) '${planes[i].cell},${planes[i].heading},${states[i].index}'].join(';')}';
    if (!seen.add(key)) return false;
    final moves = <(int?, int)>[
      (null, 0),
      for (var i = 0; i < planes.length; i++)
        if (states[i] == PlaneState.flying) ...[(i, -1), (i, 1)],
    ];
    var unknown = false;
    for (final (plane, turn) in moves) {
      final (np, ns) = flightTurn(
        map,
        planes,
        states,
        plane: plane,
        turn: turn,
      );
      final result = go(np, ns, left - 1);
      if (result == true) return true;
      if (result == null) unknown = true;
    }
    return unknown ? null : false;
  }

  return go(
    map.planes,
    List.filled(map.planes.length, PlaneState.flying),
    map.turns,
  );
}

final class FlightPathDeck {
  FlightPathDeck({required int seed, required this.tier})
    : maps = _cached(seed, tier);

  FlightPathDeck.practice()
    : tier = FlightPathTier.starter,
      maps = List.unmodifiable([
        FlightMap._(5, const [(cell: 10, heading: 1)], const [13], 6),
      ]);

  static const gameId = 'PRB17';
  static const generatorVersion = 1;
  static const maxSeed = SeededRandom.maxSeed;

  final FlightPathTier tier;
  final List<FlightMap> maps;

  static final _cache = <(int, FlightPathTier), List<FlightMap>>{};

  static List<FlightMap> _cached(int seed, FlightPathTier tier) {
    RangeError.checkValueInInterval(seed, 1, maxSeed, 'seed');
    final key = (seed, tier);
    final hit = _cache.remove(key) ?? _generate(seed, tier);
    _cache[key] = hit;
    if (_cache.length > 6) _cache.remove(_cache.keys.first);
    return hit;
  }

  static List<FlightMap> _generate(int seed, FlightPathTier tier) {
    final random = SeededRandom(seed);
    final n = tier.size;
    final maps = <FlightMap>[];
    while (maps.length < tier.rounds) {
      final planes = <Plane>[];
      final used = <int>{};
      while (planes.length < tier.planes) {
        // Start on an edge, heading into the map.
        final edge = random.next(4);
        final i = 1 + random.next(n - 2);
        final (cell, heading) = switch (edge) {
          0 => (i, 2),
          1 => (i * n + n - 1, 3),
          2 => ((n - 1) * n + i, 0),
          _ => (i * n, 1),
        };
        if (used.add(cell)) planes.add((cell: cell, heading: heading));
      }
      final runways = <int>[];
      while (runways.length < tier.planes) {
        final r = 1 + random.next(n - 2), c = 1 + random.next(n - 2);
        final cell = r * n + c;
        if (!used.contains(cell) && !runways.contains(cell)) runways.add(cell);
      }
      var far = 0;
      for (var k = 0; k < planes.length; k++) {
        final a = planes[k].cell, b = runways[k];
        final d = (a ~/ n - b ~/ n).abs() + (a % n - b % n).abs();
        if (d > far) far = d;
      }
      final map = FlightMap._(n, planes, runways, far + 3);
      if (far >= 3 && flightSolvable(map) == true) maps.add(map);
    }
    return List.unmodifiable(maps);
  }
}

/// Single-character actions: 'w' flies on, 'a' + 2 * plane turns that
/// plane left and 'b' + 2 * plane turns it right (then all planes fly).
/// [advanceAction] moves to the next map.
final class FlightPathRun implements RoundRun {
  FlightPathRun(this.deck) {
    _reset();
  }

  static const scoreVersion = 1;
  static const advanceAction = ChoiceRun.advanceAction;
  static const waitAction = 'w';
  static String turnAction(int plane, {required bool right}) =>
      String.fromCharCode(97 + plane * 2 + (right ? 1 : 0));

  final FlightPathDeck deck;
  final _landedPerMap = <int>[];
  var _round = 0;
  var _turn = 0;
  late List<Plane> _planes;
  late List<PlaneState> _states;

  void _reset() {
    _planes = [...map.planes];
    _states = List.filled(map.planes.length, PlaneState.flying);
    _turn = 0;
  }

  FlightMap get map => deck.maps[_round];
  List<Plane> get planes => List.unmodifiable(_planes);
  List<PlaneState> get states => List.unmodifiable(_states);
  int get turnsLeft => map.turns - _turn;
  int get landedTotal => _landedPerMap.fold(0, (a, b) => a + b);
  int get planeTotal => deck.maps.fold(0, (n, m) => n + m.planes.length);

  @override
  int get round => _round;
  @override
  int get roundCount => deck.maps.length;
  @override
  bool get reviewing => !_states.contains(PlaneState.flying) || turnsLeft == 0;
  @override
  bool get correct => reviewing && _states.every((s) => s == PlaneState.landed);
  @override
  bool get complete => reviewing && round + 1 == roundCount;
  @override
  int get points => (100 * landedTotal / planeTotal).round();

  @override
  bool canApply(String action) {
    if (action.length != 1) return false;
    if (action == advanceAction) return reviewing && !complete;
    if (reviewing) return false;
    if (action == waitAction) return true;
    final k = action.codeUnitAt(0) - 97;
    return k >= 0 &&
        k < 2 * _planes.length &&
        _states[k ~/ 2] == PlaneState.flying;
  }

  @override
  bool apply(String action) {
    if (!canApply(action)) return false;
    if (action == advanceAction) {
      _round++;
      _reset();
      return true;
    }
    final k = action == waitAction ? null : action.codeUnitAt(0) - 97;
    final (planes, states) = flightTurn(
      map,
      _planes,
      _states,
      plane: k == null ? null : k ~/ 2,
      turn: k == null ? 0 : (k.isOdd ? 1 : -1),
    );
    _planes = planes;
    _states = states;
    _turn++;
    if (reviewing) {
      _landedPerMap.add(_states.where((s) => s == PlaneState.landed).length);
    }
    return true;
  }
}

const flightPathScoreVersion = FlightPathRun.scoreVersion;
