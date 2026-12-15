import '../framework/seeded_random.dart';
import 'grid_puzzle.dart';
import 'latin_square.dart';

/// Skyscrapers: place buildings of heights 1..n once per row and column;
/// a number at the edge says how many buildings are seen from that side
/// (taller ones hide shorter ones behind them).
enum SkyscrapersTier {
  starter(4, 2, false),
  standard(5, 2, false),
  advanced(5, 2, true);

  const SkyscrapersTier(this.size, this.rounds, this.fewClues);

  final int size;
  final int rounds;

  /// Whether edge clues are thinned out to the fewest that keep one answer.
  final bool fewClues;
}

/// How many buildings are visible looking along [line] from its start.
int visibleCount(Iterable<int> line) {
  var tallest = 0, seen = 0;
  for (final h in line) {
    if (h > tallest) {
      tallest = h;
      seen++;
    }
  }
  return seen;
}

/// Edge clues, 0 where there is no clue: top and bottom per column, left
/// and right per row.
typedef SkylineClues = ({
  List<int> top,
  List<int> bottom,
  List<int> left,
  List<int> right,
});

bool _cluesHold(SkylineClues clues, int n, List<int> g, int cell) {
  final r = cell ~/ n, c = cell % n;
  // Checks one line read through index(k) for k in 0..n-1.
  bool line(int Function(int k) at, int fromStart, int fromEnd) {
    var tallest = 0, seen = 0, full = true;
    for (var k = 0; k < n; k++) {
      final v = at(k);
      if (v == 0) {
        full = false;
        break;
      }
      if (v > tallest) {
        tallest = v;
        seen++;
      }
    }
    if (fromStart != 0 && (full ? seen != fromStart : seen > fromStart)) {
      return false;
    }
    tallest = 0;
    seen = 0;
    for (var k = n - 1; k >= 0; k--) {
      final v = at(k);
      if (v == 0) break;
      if (v > tallest) {
        tallest = v;
        seen++;
      }
    }
    if (fromEnd != 0 && (full ? seen != fromEnd : seen > fromEnd)) {
      return false;
    }
    return true;
  }

  return line((k) => g[r * n + k], clues.left[r], clues.right[r]) &&
      line((k) => g[k * n + c], clues.top[c], clues.bottom[c]);
}

/// Counts solutions (up to 2).
int skyscraperSolutions(int n, List<int> givens, SkylineClues clues) =>
    latinSolutions(n, givens, (g, cell) => _cluesHold(clues, n, g, cell));

final class SkyscrapersPuzzle extends GridPuzzle {
  SkyscrapersPuzzle._(
    this.size,
    List<int> solution,
    List<int?> givens,
    this.clues,
  ) : solution = List.unmodifiable(solution),
      givens = List.unmodifiable(givens);

  final int size;
  @override
  final List<int> solution;
  @override
  final List<int?> givens;
  final SkylineClues clues;

  @override
  int get rows => size;
  @override
  int get cols => size;
  @override
  int get states => size + 1;
}

final class SkyscrapersDeck {
  SkyscrapersDeck({required int seed, required this.tier})
    : puzzles = _cached(seed, tier);

  SkyscrapersDeck.practice()
    : tier = SkyscrapersTier.starter,
      puzzles = List.unmodifiable([_make(SeededRandom(4), 4, false)]);

  static const gameId = 'LOG25';
  static const generatorVersion = 1;
  static const maxSeed = SeededRandom.maxSeed;

  final SkyscrapersTier tier;
  final List<SkyscrapersPuzzle> puzzles;

  static final _cache = <(int, SkyscrapersTier), List<SkyscrapersPuzzle>>{};

  static List<SkyscrapersPuzzle> _cached(int seed, SkyscrapersTier tier) {
    RangeError.checkValueInInterval(seed, 1, maxSeed, 'seed');
    final key = (seed, tier);
    final hit = _cache.remove(key) ?? _generate(seed, tier);
    _cache[key] = hit;
    if (_cache.length > 6) _cache.remove(_cache.keys.first);
    return hit;
  }

  static List<SkyscrapersPuzzle> _generate(int seed, SkyscrapersTier tier) {
    final random = SeededRandom(seed);
    return List.unmodifiable([
      for (var i = 0; i < tier.rounds; i++)
        _make(random, tier.size, tier.fewClues),
    ]);
  }

  /// All edge clues first; digits are added until the answer is unique,
  /// then (for [fewClues]) clues and digits are removed while it stays
  /// unique.
  static SkyscrapersPuzzle _make(SeededRandom random, int n, bool fewClues) {
    final s = randomLatinSquare(n, random);
    List<int> rowAt(int r) => s.sublist(r * n, r * n + n);
    List<int> colAt(int c) => [for (var r = 0; r < n; r++) s[r * n + c]];
    final top = [for (var c = 0; c < n; c++) visibleCount(colAt(c))];
    final bottom = [
      for (var c = 0; c < n; c++) visibleCount(colAt(c).reversed),
    ];
    final left = [for (var r = 0; r < n; r++) visibleCount(rowAt(r))];
    final right = [for (var r = 0; r < n; r++) visibleCount(rowAt(r).reversed)];
    SkylineClues clues() =>
        (top: top, bottom: bottom, left: left, right: right);
    final givens = List.filled(n * n, 0);
    final cells = List.generate(n * n, (i) => i);
    random.shuffle(cells);
    for (final cell in cells) {
      if (skyscraperSolutions(n, givens, clues()) == 1) break;
      givens[cell] = s[cell];
    }
    final items = [
      for (var i = 0; i < n; i++) ...[
        (top, i),
        (bottom, i),
        (left, i),
        (right, i),
      ],
    ];
    random.shuffle(items);
    for (final (list, i) in fewClues ? items : const <(List<int>, int)>[]) {
      final keep = list[i];
      list[i] = 0;
      if (skyscraperSolutions(n, givens, clues()) != 1) list[i] = keep;
    }
    for (final cell in cells) {
      if (givens[cell] == 0) continue;
      final keep = givens[cell];
      givens[cell] = 0;
      if (skyscraperSolutions(n, givens, clues()) != 1) givens[cell] = keep;
    }
    return SkyscrapersPuzzle._(
      n,
      s,
      [for (final v in givens) v == 0 ? null : v],
      (
        top: List.unmodifiable(top),
        bottom: List.unmodifiable(bottom),
        left: List.unmodifiable(left),
        right: List.unmodifiable(right),
      ),
    );
  }
}

typedef SkyscrapersRun = GridPuzzleRun<SkyscrapersPuzzle>;

const skyscrapersScoreVersion = 1;
