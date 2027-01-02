import '../framework/seeded_random.dart';
import 'grid_puzzle.dart';

/// Takuzu (binary puzzle): fill every cell with 0 or 1 so that no three
/// equal digits sit in a row or column, each row and column has as many
/// 0s as 1s, and no two rows or two columns are the same.
enum TakuzuTier {
  starter(4, 2),
  standard(6, 2),
  advanced(8, 1);

  const TakuzuTier(this.size, this.rounds);

  final int size;
  final int rounds;
}

/// Whether a full or partial grid (0 empty, 1 zero, 2 one) breaks a rule.
bool takuzuBroken(List<int> g, int n) {
  for (var line = 0; line < n; line++) {
    for (final row in [true, false]) {
      int at(int i) => row ? g[line * n + i] : g[i * n + line];
      var ones = 0, zeros = 0;
      for (var i = 0; i < n; i++) {
        final v = at(i);
        if (v == 1) zeros++;
        if (v == 2) ones++;
        if (i >= 2 && v != 0 && v == at(i - 1) && v == at(i - 2)) return true;
      }
      if (zeros > n ~/ 2 || ones > n ~/ 2) return true;
    }
  }
  // Complete lines must differ from each other.
  for (final row in [true, false]) {
    final seen = <String>{};
    for (var line = 0; line < n; line++) {
      final values = [
        for (var i = 0; i < n; i++) row ? g[line * n + i] : g[i * n + line],
      ];
      if (values.contains(0)) continue;
      if (!seen.add(values.join())) return true;
    }
  }
  return false;
}

/// Whether setting cell [i] broke a grid that held every rule before: only
/// its own row and column can have changed.
bool _breaks(List<int> g, int n, int i) {
  bool line(int start, int stride, int index, int lineStride) {
    var ones = 0, zeros = 0, before = 0, last = 0;
    for (var k = 0; k < n; k++) {
      final v = g[start + k * stride];
      if (v == 1) zeros++;
      if (v == 2) ones++;
      if (v != 0 && v == last && v == before) return true;
      before = last;
      last = v;
    }
    if (zeros > n ~/ 2 || ones > n ~/ 2) return true;
    if (zeros + ones < n) return false;
    // A full line must differ from the other full ones.
    for (var other = 0; other < n; other++) {
      if (other == index) continue;
      final shift = (other - index) * lineStride;
      var k = 0;
      while (k < n && g[start + k * stride] == g[start + k * stride + shift]) {
        k++;
      }
      if (k == n) return true;
    }
    return false;
  }

  final row = i ~/ n, column = i % n;
  return line(row * n, 1, row, n) || line(column, n, column, 1);
}

/// Counts completions of [givens] (up to [limit]).
int takuzuSolutions(List<int> givens, int n, {int limit = 2}) {
  final g = [...givens];
  var count = 0;
  void go(int i) {
    if (count >= limit) return;
    while (i < g.length && g[i] != 0) {
      i++;
    }
    if (i == g.length) {
      count++;
      return;
    }
    for (final v in const [1, 2]) {
      g[i] = v;
      if (!_breaks(g, n, i)) go(i + 1);
    }
    g[i] = 0;
  }

  if (!takuzuBroken(g, n)) go(0);
  return count;
}

final class TakuzuPuzzle extends GridPuzzle {
  TakuzuPuzzle._(this.size, List<int> solution, List<int?> givens)
    : solution = List.unmodifiable(solution),
      givens = List.unmodifiable(givens);

  final int size;
  @override
  final List<int> solution;
  @override
  final List<int?> givens;

  @override
  int get rows => size;
  @override
  int get cols => size;
  @override
  int get states => 3;
}

final class TakuzuDeck {
  TakuzuDeck({required int seed, required this.tier})
    : puzzles = _cached(seed, tier);

  TakuzuDeck.practice()
    : tier = TakuzuTier.starter,
      puzzles = List.unmodifiable([_make(SeededRandom(5), 4)]);

  static const gameId = 'LOG23';
  static const generatorVersion = 1;
  static const maxSeed = SeededRandom.maxSeed;

  final TakuzuTier tier;
  final List<TakuzuPuzzle> puzzles;

  /// Large grids take a moment to build and sessions replay their deck on
  /// every save, so the last few decks are kept.
  static final _cache = <(int, TakuzuTier), List<TakuzuPuzzle>>{};

  static List<TakuzuPuzzle> _cached(int seed, TakuzuTier tier) {
    final key = (seed, tier);
    final hit = _cache.remove(key) ?? _generate(seed, tier);
    _cache[key] = hit;
    if (_cache.length > 6) _cache.remove(_cache.keys.first);
    return hit;
  }

  static List<TakuzuPuzzle> _generate(int seed, TakuzuTier tier) {
    RangeError.checkValueInInterval(seed, 1, maxSeed, 'seed');
    final random = SeededRandom(seed);
    return List.unmodifiable([
      for (var i = 0; i < tier.rounds; i++) _make(random, tier.size),
    ]);
  }

  static TakuzuPuzzle _make(SeededRandom random, int n) {
    // A random full grid by randomised backtracking.
    final g = List.filled(n * n, 0);
    bool fill(int i) {
      if (i == g.length) return true;
      final order = random.next(2) == 0 ? const [1, 2] : const [2, 1];
      for (final v in order) {
        g[i] = v;
        if (!_breaks(g, n, i) && fill(i + 1)) return true;
      }
      g[i] = 0;
      return false;
    }

    fill(0);
    final solution = [...g];
    // Remove clues in random order while the solution stays unique.
    final givens = [...solution];
    final order = List.generate(n * n, (i) => i);
    random.shuffle(order);
    for (final cell in order) {
      final keep = givens[cell];
      givens[cell] = 0;
      if (takuzuSolutions(givens, n) != 1) givens[cell] = keep;
    }
    return TakuzuPuzzle._(n, solution, [
      for (final v in givens) v == 0 ? null : v,
    ]);
  }
}

typedef TakuzuRun = GridPuzzleRun<TakuzuPuzzle>;

const takuzuScoreVersion = 1;
