import '../framework/seeded_random.dart';
import 'grid_puzzle.dart';
import 'latin_square.dart';

/// Futoshiki: fill each row and column with 1..n once each, obeying the
/// greater-than signs between neighbouring cells.
enum FutoshikiTier {
  starter(4, 2),
  standard(5, 2),
  advanced(6, 1);

  const FutoshikiTier(this.size, this.rounds);

  final int size;
  final int rounds;
}

/// A sign saying the value in [small] is less than the value in [big];
/// the two cells are side by side or one above the other.
typedef FutoshikiSign = ({int small, int big});

final class FutoshikiPuzzle extends GridPuzzle {
  FutoshikiPuzzle._(
    this.size,
    List<int> solution,
    List<int?> givens,
    List<FutoshikiSign> signs,
  ) : solution = List.unmodifiable(solution),
      givens = List.unmodifiable(givens),
      signs = List.unmodifiable(signs);

  final int size;
  @override
  final List<int> solution;
  @override
  final List<int?> givens;
  final List<FutoshikiSign> signs;

  @override
  int get rows => size;
  @override
  int get cols => size;
  @override
  int get states => size + 1;
}

bool _signsHold(List<FutoshikiSign> signs, List<int> g, int cell) {
  for (final s in signs) {
    if (s.small != cell && s.big != cell) continue;
    final a = g[s.small], b = g[s.big];
    if (a != 0 && b != 0 && a >= b) return false;
  }
  return true;
}

/// Counts solutions of a Futoshiki layout (up to 2).
int futoshikiSolutions(int n, List<int> givens, List<FutoshikiSign> signs) =>
    latinSolutions(n, givens, (g, cell) => _signsHold(signs, g, cell));

final class FutoshikiDeck {
  FutoshikiDeck({required int seed, required this.tier})
    : puzzles = _cached(seed, tier);

  FutoshikiDeck.practice()
    : tier = FutoshikiTier.starter,
      puzzles = List.unmodifiable([_make(SeededRandom(9), 4)]);

  static const gameId = 'LOG24';
  static const generatorVersion = 1;
  static const maxSeed = SeededRandom.maxSeed;

  final FutoshikiTier tier;
  final List<FutoshikiPuzzle> puzzles;

  static final _cache = <(int, FutoshikiTier), List<FutoshikiPuzzle>>{};

  static List<FutoshikiPuzzle> _cached(int seed, FutoshikiTier tier) {
    RangeError.checkValueInInterval(seed, 1, maxSeed, 'seed');
    final key = (seed, tier);
    final hit = _cache.remove(key) ?? _generate(seed, tier);
    _cache[key] = hit;
    if (_cache.length > 6) _cache.remove(_cache.keys.first);
    return hit;
  }

  static List<FutoshikiPuzzle> _generate(int seed, FutoshikiTier tier) {
    final random = SeededRandom(seed);
    return List.unmodifiable([
      for (var i = 0; i < tier.rounds; i++) _make(random, tier.size),
    ]);
  }

  /// Starts from every sign and every digit, then removes them in random
  /// order while the solution stays unique.
  static FutoshikiPuzzle _make(SeededRandom random, int n) {
    final solution = randomLatinSquare(n, random);
    final signs = <FutoshikiSign>[];
    for (var i = 0; i < n * n; i++) {
      for (final j in [if (i % n < n - 1) i + 1, if (i ~/ n < n - 1) i + n]) {
        signs.add(
          solution[i] < solution[j] ? (small: i, big: j) : (small: j, big: i),
        );
      }
    }
    final givens = [...solution];
    final items = [
      for (var i = 0; i < n * n; i++) ('g', i),
      for (var i = 0; i < signs.length; i++) ('s', i),
    ];
    random.shuffle(items);
    final kept = List.filled(signs.length, true);
    List<FutoshikiSign> live() => [
      for (var i = 0; i < signs.length; i++)
        if (kept[i]) signs[i],
    ];
    for (final (kind, index) in items) {
      if (kind == 'g') {
        final keep = givens[index];
        givens[index] = 0;
        if (futoshikiSolutions(n, givens, live()) != 1) givens[index] = keep;
      } else {
        kept[index] = false;
        if (futoshikiSolutions(n, givens, live()) != 1) kept[index] = true;
      }
    }
    return FutoshikiPuzzle._(n, solution, [
      for (final v in givens) v == 0 ? null : v,
    ], live());
  }
}

typedef FutoshikiRun = GridPuzzleRun<FutoshikiPuzzle>;

const futoshikiScoreVersion = 1;
