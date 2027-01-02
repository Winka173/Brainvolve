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

/// Every order of the heights 1..n with what is seen of it from both ends.
final _lines = <int, List<({List<int> heights, int start, int end})>>{};

List<({List<int> heights, int start, int end})> _linesOf(int n) =>
    _lines[n] ??= () {
      final out = <({List<int> heights, int start, int end})>[];
      final line = <int>[];
      void go() {
        if (line.length == n) {
          out.add((
            heights: List.unmodifiable(line),
            start: visibleCount(line),
            end: visibleCount(line.reversed),
          ));
          return;
        }
        for (var h = 1; h <= n; h++) {
          if (line.contains(h)) continue;
          line.add(h);
          go();
          line.removeLast();
        }
      }

      go();
      return out;
    }();

/// Counts solutions (up to 2). Whole rows are placed from the top, each only
/// where it fits its givens, its own clues and the columns above it.
int skyscraperSolutions(int n, List<int> givens, SkylineClues clues) {
  // For a column, whether [height] can stand in [row] under its clues: a low
  // count from one end keeps tall buildings away from the other.
  bool fits(int row, int column, int height) {
    final given = givens[row * n + column];
    if (given != 0 && given != height) return false;
    final top = clues.top[column], bottom = clues.bottom[column];
    return (top == 0 || height <= n - top + 1 + row) &&
        (bottom == 0 || height <= n - bottom + n - row);
  }

  final rows = [
    for (var r = 0; r < n; r++)
      [
        for (final line in _linesOf(n))
          if ((clues.left[r] == 0 || clues.left[r] == line.start) &&
              (clues.right[r] == 0 || clues.right[r] == line.end) &&
              Iterable<int>.generate(
                n,
              ).every((c) => fits(r, c, line.heights[c])))
            line.heights,
      ],
  ];
  if (rows.any((row) => row.isEmpty)) return 0;

  final used = List.filled(n, 0); // Heights in each column, as bits.
  final placed = <List<int>>[];
  // Columns read from the top as they grow, one entry per row.
  final tallest = List.generate(n + 1, (_) => List.filled(n, 0));
  final seen = List.generate(n + 1, (_) => List.filled(n, 0));
  var count = 0;
  void go(int r) {
    if (r == n) {
      for (var c = 0; c < n; c++) {
        final clue = clues.bottom[c];
        if (clue == 0) continue;
        if (visibleCount([for (final row in placed.reversed) row[c]]) != clue) {
          return;
        }
      }
      count++;
      return;
    }
    for (final heights in rows[r]) {
      var ok = true;
      for (var c = 0; ok && c < n; c++) {
        final h = heights[c];
        ok = used[c] & 1 << h == 0;
        final higher = h > tallest[r][c];
        final tall = tallest[r + 1][c] = higher ? h : tallest[r][c];
        final visible = seen[r + 1][c] = seen[r][c] + (higher ? 1 : 0);
        final clue = clues.top[c];
        // At most one more is seen per height still to come above [tall].
        if (clue != 0 && (visible > clue || visible + n - tall < clue)) {
          ok = false;
        }
      }
      if (!ok) continue;
      for (var c = 0; c < n; c++) {
        used[c] |= 1 << heights[c];
      }
      placed.add(heights);
      go(r + 1);
      placed.removeLast();
      for (var c = 0; c < n; c++) {
        used[c] &= ~(1 << heights[c]);
      }
      if (count >= 2) return;
    }
  }

  go(0);
  return count;
}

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
