import '../framework/seeded_random.dart';
import 'grid_puzzle.dart';

/// Star Battle: place one star in every row, every column and every
/// coloured region; stars may not touch, not even diagonally.
enum StarBattleTier {
  starter(5, 2),
  standard(6, 2),
  advanced(7, 1);

  const StarBattleTier(this.size, this.rounds);

  final int size;
  final int rounds;
}

/// Counts star layouts (up to 2) for a region map: one star per row,
/// column and region, none touching.
int starBattleSolutions(int n, List<int> region) {
  final colUsed = List.filled(n, false);
  final regionUsed = List.filled(n, false);
  var count = 0;
  void go(int r, int previous) {
    if (count > 1) return;
    if (r == n) {
      count++;
      return;
    }
    for (var c = 0; c < n; c++) {
      if (colUsed[c] || regionUsed[region[r * n + c]]) continue;
      if (previous >= 0 && (c - previous).abs() <= 1) continue;
      colUsed[c] = regionUsed[region[r * n + c]] = true;
      go(r + 1, c);
      colUsed[c] = regionUsed[region[r * n + c]] = false;
    }
  }

  go(0, -1);
  return count;
}

final class StarBattlePuzzle extends GridPuzzle {
  StarBattlePuzzle._(this.size, List<int> region, Set<int> stars)
    : region = List.unmodifiable(region),
      solution = List.unmodifiable([
        for (var i = 0; i < size * size; i++) stars.contains(i) ? star : empty,
      ]);

  /// Cell states: empty, star, a dot meaning "no star here".
  static const empty = 0, star = 1, dot = 2;

  final int size;

  /// The region index (0..n-1) of every cell.
  final List<int> region;
  @override
  final List<int> solution;

  @override
  int get rows => size;
  @override
  int get cols => size;
  @override
  int get states => 3;
  @override
  List<int?> get givens => List.filled(size * size, null);

  @override
  bool accepts(int cell, int value) =>
      (value == star) == (solution[cell] == star);
}

final class StarBattleDeck {
  StarBattleDeck({required int seed, required this.tier})
    : puzzles = _cached(seed, tier);

  StarBattleDeck.practice()
    : tier = StarBattleTier.starter,
      puzzles = List.unmodifiable([_make(SeededRandom(8), 5)]);

  static const gameId = 'LOG28';
  static const generatorVersion = 1;
  static const maxSeed = SeededRandom.maxSeed;

  final StarBattleTier tier;
  final List<StarBattlePuzzle> puzzles;

  static final _cache = <(int, StarBattleTier), List<StarBattlePuzzle>>{};

  static List<StarBattlePuzzle> _cached(int seed, StarBattleTier tier) {
    RangeError.checkValueInInterval(seed, 1, maxSeed, 'seed');
    final key = (seed, tier);
    final hit = _cache.remove(key) ?? _generate(seed, tier);
    _cache[key] = hit;
    if (_cache.length > 6) _cache.remove(_cache.keys.first);
    return hit;
  }

  static List<StarBattlePuzzle> _generate(int seed, StarBattleTier tier) {
    final random = SeededRandom(seed);
    return List.unmodifiable([
      for (var i = 0; i < tier.rounds; i++) _make(random, tier.size),
    ]);
  }

  /// A random non-touching star layout, regions grown from each star, kept
  /// once that layout is the only one the regions allow.
  static StarBattlePuzzle _make(SeededRandom random, int n) {
    while (true) {
      // Stars: a permutation with neighbouring rows two or more apart.
      final cols = <int>[];
      bool place(int r) {
        if (r == n) return true;
        final options = List.generate(n, (c) => c)..removeWhere(cols.contains);
        random.shuffle(options);
        for (final c in options) {
          if (r > 0 && (c - cols[r - 1]).abs() <= 1) continue;
          cols.add(c);
          if (place(r + 1)) return true;
          cols.removeLast();
        }
        return false;
      }

      if (!place(0)) continue;
      final stars = {for (var r = 0; r < n; r++) r * n + cols[r]};
      for (var attempt = 0; attempt < 40; attempt++) {
        final region = List.filled(n * n, -1);
        final frontier = <int>[];
        var k = 0;
        for (final s in stars) {
          region[s] = k++;
          frontier.add(s);
        }
        // Random flood fill: grow a random region by one free neighbour.
        while (region.contains(-1)) {
          final from = frontier[random.next(frontier.length)];
          final r = from ~/ n, c = from % n;
          final free = [
            if (r > 0) from - n,
            if (r < n - 1) from + n,
            if (c > 0) from - 1,
            if (c < n - 1) from + 1,
          ].where((x) => region[x] < 0).toList();
          if (free.isEmpty) {
            frontier.remove(from);
            continue;
          }
          final next = free[random.next(free.length)];
          region[next] = region[from];
          frontier.add(next);
        }
        if (starBattleSolutions(n, region) == 1) {
          return StarBattlePuzzle._(n, region, stars);
        }
      }
    }
  }
}

typedef StarBattleRun = GridPuzzleRun<StarBattlePuzzle>;

const starBattleScoreVersion = 1;
