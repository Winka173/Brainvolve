import '../framework/seeded_random.dart';
import 'grid_puzzle.dart';

/// Light Up (Akari): place bulbs in white cells so every white cell is lit.
/// A bulb lights its row and column until a black cell; no bulb may shine
/// on another; a numbered black cell touches exactly that many bulbs.
enum AkariTier {
  starter(5, 2),
  standard(6, 2),
  advanced(7, 1);

  const AkariTier(this.size, this.rounds);

  final int size;
  final int rounds;
}

/// Black cells: -1 without a number, 0..4 with that number.
typedef AkariWalls = Map<int, int>;

final class AkariPuzzle extends GridPuzzle {
  AkariPuzzle._(this.size, this.walls, Set<int> bulbs)
    : solution = List.unmodifiable([
        for (var i = 0; i < size * size; i++)
          walls.containsKey(i) ? wall : (bulbs.contains(i) ? bulb : empty),
      ]);

  /// Cell states: empty, bulb, a dot meaning "no bulb here"; walls are
  /// given cells with [wall].
  static const empty = 0, bulb = 1, dot = 2, wall = 3;

  final int size;
  final AkariWalls walls;
  @override
  final List<int> solution;

  @override
  int get rows => size;
  @override
  int get cols => size;
  @override
  int get states => 3;
  @override
  List<int?> get givens => [
    for (var i = 0; i < size * size; i++) walls.containsKey(i) ? wall : null,
  ];

  @override
  bool accepts(int cell, int value) =>
      walls.containsKey(cell) || (value == bulb) == (solution[cell] == bulb);

  /// White cells a bulb in [cell] would light, itself included.
  List<int> sight(int cell) => akariSight(size, walls, cell);

  /// Whether [cell] is lit by a bulb in [cells].
  bool lit(List<int> cells, int cell) =>
      sight(cell).any((c) => cells[c] == bulb);
}

List<int> akariSight(int n, AkariWalls walls, int cell) {
  final out = [cell];
  final r0 = cell ~/ n, c0 = cell % n;
  for (final (dr, dc) in const [(0, 1), (0, -1), (1, 0), (-1, 0)]) {
    var r = r0 + dr, c = c0 + dc;
    while (r >= 0 &&
        c >= 0 &&
        r < n &&
        c < n &&
        !walls.containsKey(r * n + c)) {
      out.add(r * n + c);
      r += dr;
      c += dc;
    }
  }
  return out;
}

List<int> _around(int n, int cell) {
  final r = cell ~/ n, c = cell % n;
  return [
    if (r > 0) cell - n,
    if (r < n - 1) cell + n,
    if (c > 0) cell - 1,
    if (c < n - 1) cell + 1,
  ];
}

/// Counts bulb layouts (up to 2) that satisfy every rule.
int akariSolutions(int n, AkariWalls walls) {
  final white = [
    for (var i = 0; i < n * n; i++)
      if (!walls.containsKey(i)) i,
  ];
  final sight = {for (final w in white) w: akariSight(n, walls, w)};
  // 1 bulb, 0 no bulb, -1 undecided.
  final state = List.filled(n * n, -1);
  var count = 0;
  bool feasible() {
    for (final MapEntry(key: cell, value: number) in walls.entries) {
      if (number < 0) continue;
      var bulbs = 0, open = 0;
      for (final a in _around(n, cell)) {
        if (walls.containsKey(a)) continue;
        if (state[a] == 1) bulbs++;
        if (state[a] == -1) open++;
      }
      if (bulbs > number || bulbs + open < number) return false;
    }
    // Every white cell must still be lightable.
    for (final w in white) {
      var possible = false;
      for (final s in sight[w]!) {
        if (state[s] != 0) {
          possible = true;
          break;
        }
      }
      if (!possible) return false;
    }
    return true;
  }

  void go(int k) {
    if (count > 1 || !feasible()) return;
    if (k == white.length) {
      count++;
      return;
    }
    final cell = white[k];
    // A bulb is allowed only where no bulb already shines.
    final seen = sight[cell]!.skip(1).any((s) => state[s] == 1);
    if (!seen) {
      state[cell] = 1;
      go(k + 1);
    }
    state[cell] = 0;
    go(k + 1);
    state[cell] = -1;
  }

  go(0);
  return count;
}

final class AkariDeck {
  AkariDeck({required int seed, required this.tier})
    : puzzles = _cached(seed, tier);

  AkariDeck.practice()
    : tier = AkariTier.starter,
      puzzles = List.unmodifiable([_make(SeededRandom(6), 5)]);

  static const gameId = 'LOG26';
  static const generatorVersion = 1;
  static const maxSeed = SeededRandom.maxSeed;

  final AkariTier tier;
  final List<AkariPuzzle> puzzles;

  static final _cache = <(int, AkariTier), List<AkariPuzzle>>{};

  static List<AkariPuzzle> _cached(int seed, AkariTier tier) {
    RangeError.checkValueInInterval(seed, 1, maxSeed, 'seed');
    final key = (seed, tier);
    final hit = _cache.remove(key) ?? _generate(seed, tier);
    _cache[key] = hit;
    if (_cache.length > 6) _cache.remove(_cache.keys.first);
    return hit;
  }

  static List<AkariPuzzle> _generate(int seed, AkariTier tier) {
    final random = SeededRandom(seed);
    return List.unmodifiable([
      for (var i = 0; i < tier.rounds; i++) _make(random, tier.size),
    ]);
  }

  /// Random walls, a greedy lighting, every wall numbered, then numbers
  /// dropped while the answer stays unique.
  static AkariPuzzle _make(SeededRandom random, int n) {
    while (true) {
      final cells = List.generate(n * n, (i) => i);
      random.shuffle(cells);
      final wallCells = cells.take((n * n * .22).round()).toSet();
      final walls = <int, int>{for (final w in wallCells) w: -1};
      final bulbs = <int>{};
      final litCells = <int>{};
      final order = [
        for (final c in cells)
          if (!walls.containsKey(c)) c,
      ];
      for (final c in order) {
        if (litCells.contains(c)) continue;
        bulbs.add(c);
        litCells.addAll(akariSight(n, walls, c));
      }
      for (final w in wallCells) {
        walls[w] = _around(n, w).where(bulbs.contains).length;
      }
      if (akariSolutions(n, walls) != 1) continue;
      final numbered = [...wallCells]..sort();
      random.shuffle(numbered);
      for (final w in numbered) {
        final keep = walls[w]!;
        walls[w] = -1;
        if (akariSolutions(n, walls) != 1) walls[w] = keep;
      }
      return AkariPuzzle._(n, Map.unmodifiable(walls), bulbs);
    }
  }
}

typedef AkariRun = GridPuzzleRun<AkariPuzzle>;

const akariScoreVersion = 1;
