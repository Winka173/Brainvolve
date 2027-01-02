import '../framework/choice_run.dart';
import '../framework/deck_cache.dart';
import '../framework/seeded_random.dart';

enum AirTrafficTier {
  starter(rounds: 4, size: 6, planes: 3, maxHold: 2),
  standard(rounds: 4, size: 7, planes: 4, maxHold: 2),
  advanced(rounds: 4, size: 7, planes: 5, maxHold: 3);

  const AirTrafficTier({
    required this.rounds,
    required this.size,
    required this.planes,
    required this.maxHold,
  });

  final int rounds;
  final int size;
  final int planes;

  /// Longest hold, in ticks, a plane can be given before it sets off.
  final int maxHold;
}

/// Directions: up, right, down, left.
const headings = [(-1, 0), (0, 1), (1, 0), (0, -1)];

/// A plane enters at [start] and flies straight on [heading] off the grid.
final class Plane {
  const Plane(this.start, this.heading);

  final (int, int) start;
  final int heading;

  /// Squares visited in order, from entry to the last square on the grid.
  List<(int, int)> path(int size) {
    final (dr, dc) = headings[heading];
    final out = <(int, int)>[];
    var (r, c) = start;
    while (r >= 0 && c >= 0 && r < size && c < size) {
      out.add((r, c));
      r += dr;
      c += dc;
    }
    return out;
  }
}

/// The first conflict: two planes in one square at one tick, or two planes
/// swapping squares between ticks.
typedef Conflict = ({int a, int b, int tick, (int, int) cell});

final class Airspace {
  Airspace(this.size, Iterable<Plane> planes, this.maxHold)
    : planes = List.unmodifiable(planes);

  final int size;
  final List<Plane> planes;
  final int maxHold;

  late final List<List<(int, int)>> _paths = [
    for (final plane in planes) plane.path(size),
  ];

  /// How many hold plans exist.
  int get planCount {
    var total = 1;
    for (var i = 0; i < planes.length; i++) {
      total *= maxHold + 1;
    }
    return total;
  }

  /// Where each plane is at [tick] given [holds], or null before entry and
  /// after it leaves. A held plane appears only once its hold ends.
  (int, int)? at(int plane, int tick, List<int> holds) {
    final path = _paths[plane];
    final step = tick - holds[plane];
    return step >= 0 && step < path.length ? path[step] : null;
  }

  /// The earliest conflict under [holds], simulated tick by tick.
  Conflict? conflict(List<int> holds) {
    final end = maxHold + size + 1;
    for (var t = 0; t <= end; t++) {
      for (var a = 0; a < planes.length; a++) {
        for (var b = a + 1; b < planes.length; b++) {
          final pa = at(a, t, holds), pb = at(b, t, holds);
          if (pa != null && pa == pb) return (a: a, b: b, tick: t, cell: pa);
          if (t > 0 &&
              pa != null &&
              pb != null &&
              pa == at(b, t - 1, holds) &&
              pb == at(a, t - 1, holds)) {
            return (a: a, b: b, tick: t, cell: pa);
          }
        }
      }
    }
    return null;
  }

  bool safe(List<int> holds) =>
      holds.every((h) => h >= 0 && h <= maxHold) && conflict(holds) == null;

  /// Every hold plan, for exhaustive checks.
  Iterable<List<int>> get plans sync* {
    final base = maxHold + 1;
    var total = 1;
    for (var i = 0; i < planes.length; i++) {
      total *= base;
    }
    for (var code = 0; code < total; code++) {
      var rest = code;
      yield [
        for (var i = 0; i < planes.length; i++)
          () {
            final v = rest % base;
            rest ~/= base;
            return v;
          }(),
      ];
    }
  }
}

final class AirTrafficDeck {
  AirTrafficDeck({required int seed, required this.tier})
    : spaces = _cache.get((seed, tier), () => _generate(seed, tier));

  static final _cache = DeckCache<(int, AirTrafficTier), List<Airspace>>();

  AirTrafficDeck.practice()
    : tier = AirTrafficTier.starter,
      spaces = List.unmodifiable([
        Airspace(3, const [Plane((1, 0), 1), Plane((0, 1), 2)], 1),
      ]);

  static const gameId = 'MUL03';
  static const generatorVersion = 1;
  static const maxSeed = SeededRandom.maxSeed;

  final AirTrafficTier tier;
  final List<Airspace> spaces;

  static List<Airspace> _generate(int seed, AirTrafficTier tier) {
    if (seed < 1 || seed > maxSeed) throw ArgumentError.value(seed, 'seed');
    final random = SeededRandom(seed);
    return List.unmodifiable([
      for (var round = 0; round < tier.rounds; round++) _build(random, tier),
    ]);
  }

  /// Planes enter on random edges heading across; the no-hold plan must
  /// conflict, some plan must be safe, and at most half the plans may be.
  static Airspace _build(SeededRandom random, AirTrafficTier tier) {
    final n = tier.size;
    while (true) {
      final planes = <Plane>[];
      final used = <(int, int)>{};
      while (planes.length < tier.planes) {
        final heading = random.next(4);
        final lane = 1 + random.next(n - 2);
        final start = switch (heading) {
          0 => (n - 1, lane),
          1 => (lane, 0),
          2 => (0, lane),
          _ => (lane, n - 1),
        };
        if (used.add(start)) planes.add(Plane(start, heading));
      }
      final space = Airspace(n, planes, tier.maxHold);
      if (space.safe(List.filled(tier.planes, 0))) continue;
      final all = space.planCount;
      var good = 0;
      for (final plan in space.plans) {
        if (space.safe(plan) && ++good * 2 > all) break;
      }
      if (good == 0 || good * 2 > all) continue;
      return space;
    }
  }
}

final class AirTrafficRun implements RoundRun {
  AirTrafficRun(this.deck) {
    _reset();
  }

  static const scoreVersion = 1;
  static const advanceAction = ChoiceRun.advanceAction;
  static const checkAction = '+';
  static const editLimit = 200;
  static const _planeBase = 0x0C00;
  static String holdAction(int plane) =>
      String.fromCharCode(_planeBase + plane);

  final AirTrafficDeck deck;
  final _holds = <int>[];
  var _round = 0;
  var _edits = 0;
  var _totalCorrect = 0;
  var _reviewing = false;

  Airspace get space => deck.spaces[round];
  List<int> get holds => List.unmodifiable(_holds);
  Conflict? get conflict => space.conflict(_holds);
  int get edits => _edits;
  bool get exhausted => _edits >= editLimit;
  int get totalCorrect => _totalCorrect;

  @override
  int get round => _round;
  @override
  int get roundCount => deck.spaces.length;
  @override
  bool get reviewing => _reviewing;
  @override
  bool get correct => reviewing && space.safe(_holds);
  @override
  bool get complete => reviewing && round + 1 == roundCount;
  @override
  int get points => (100 * totalCorrect / roundCount).round();

  @override
  bool canApply(String action) {
    if (reviewing) return action == advanceAction && !complete;
    if (action == checkAction) return true;
    if (exhausted || action.length != 1) return false;
    final plane = action.codeUnitAt(0) - _planeBase;
    return plane >= 0 && plane < _holds.length;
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
        final plane = action.codeUnitAt(0) - _planeBase;
        _holds[plane] = (_holds[plane] + 1) % (space.maxHold + 1);
    }
    return true;
  }

  void _reset() {
    _holds
      ..clear()
      ..addAll(List.filled(space.planes.length, 0));
    _edits = 0;
  }
}
