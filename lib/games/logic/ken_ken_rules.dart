import '../framework/seeded_random.dart';
import 'grid_puzzle.dart';
import 'latin_square.dart';

/// KenKen: fill each row and column with 1..n once each; the numbers in a
/// cage combine with its operation to make its target.
enum KenKenTier {
  starter(4, 2, 3),
  standard(5, 2, 3),
  advanced(6, 1, 4);

  const KenKenTier(this.size, this.rounds, this.maxCage);

  final int size;
  final int rounds;
  final int maxCage;
}

enum CageOp { equals, add, subtract, multiply, divide }

typedef KenKenCage = ({List<int> cells, CageOp op, int target});

bool cageHolds(KenKenCage cage, List<int> values) {
  switch (cage.op) {
    case CageOp.equals:
      return values.single == cage.target;
    case CageOp.add:
      return values.fold(0, (a, b) => a + b) == cage.target;
    case CageOp.multiply:
      return values.fold(1, (a, b) => a * b) == cage.target;
    case CageOp.subtract:
      return (values[0] - values[1]).abs() == cage.target;
    case CageOp.divide:
      final big = values[0] > values[1] ? values[0] : values[1];
      final small = values[0] > values[1] ? values[1] : values[0];
      return big == small * cage.target;
  }
}

bool _cagePossible(KenKenCage cage, List<int> g) {
  final values = [for (final c in cage.cells) g[c]];
  final filled = values.where((v) => v != 0).toList();
  if (filled.length == values.length) return cageHolds(cage, values);
  switch (cage.op) {
    case CageOp.add:
      return filled.fold(0, (a, b) => a + b) +
              (values.length - filled.length) <=
          cage.target;
    case CageOp.multiply:
      final product = filled.fold(1, (a, b) => a * b);
      return cage.target % product == 0;
    default:
      return true;
  }
}

final class KenKenPuzzle extends GridPuzzle {
  KenKenPuzzle._(this.size, List<int> solution, List<KenKenCage> cages)
    : solution = List.unmodifiable(solution),
      cages = List.unmodifiable(cages),
      cageOf = List.unmodifiable(_index(size, cages));

  final int size;
  @override
  final List<int> solution;
  final List<KenKenCage> cages;

  /// The cage index of every cell.
  final List<int> cageOf;

  static List<int> _index(int n, List<KenKenCage> cages) {
    final out = List.filled(n * n, -1);
    for (final (i, cage) in cages.indexed) {
      for (final c in cage.cells) {
        out[c] = i;
      }
    }
    return out;
  }

  @override
  int get rows => size;
  @override
  int get cols => size;
  @override
  int get states => size + 1;
  @override
  List<int?> get givens => List.filled(size * size, null);
}

int kenKenSolutions(int n, List<KenKenCage> cages) {
  final cageOf = KenKenPuzzle._index(n, cages);
  return latinSolutions(
    n,
    List.filled(n * n, 0),
    (g, cell) => _cagePossible(cages[cageOf[cell]], g),
  );
}

final class KenKenDeck {
  KenKenDeck({required int seed, required this.tier})
    : puzzles = _cached(seed, tier);

  KenKenDeck.practice()
    : tier = KenKenTier.starter,
      puzzles = List.unmodifiable([_make(SeededRandom(2), 4, 3)]);

  static const gameId = 'LOG27';
  static const generatorVersion = 1;
  static const maxSeed = SeededRandom.maxSeed;

  final KenKenTier tier;
  final List<KenKenPuzzle> puzzles;

  static final _cache = <(int, KenKenTier), List<KenKenPuzzle>>{};

  static List<KenKenPuzzle> _cached(int seed, KenKenTier tier) {
    RangeError.checkValueInInterval(seed, 1, maxSeed, 'seed');
    final key = (seed, tier);
    final hit = _cache.remove(key) ?? _generate(seed, tier);
    _cache[key] = hit;
    if (_cache.length > 6) _cache.remove(_cache.keys.first);
    return hit;
  }

  static List<KenKenPuzzle> _generate(int seed, KenKenTier tier) {
    final random = SeededRandom(seed);
    return List.unmodifiable([
      for (var i = 0; i < tier.rounds; i++)
        _make(random, tier.size, tier.maxCage),
    ]);
  }

  /// Random cages grown over a random Latin square, kept once the cages
  /// allow just that one square.
  static KenKenPuzzle _make(SeededRandom random, int n, int maxCage) {
    while (true) {
      final s = randomLatinSquare(n, random);
      final owner = List.filled(n * n, -1);
      final groups = <List<int>>[];
      final order = List.generate(n * n, (i) => i);
      random.shuffle(order);
      for (final start in order) {
        if (owner[start] >= 0) continue;
        final size = 1 + random.next(maxCage);
        final group = [start];
        owner[start] = groups.length;
        while (group.length < size) {
          final options = <int>[
            for (final c in group)
              for (final nb in [
                if (c % n > 0) c - 1,
                if (c % n < n - 1) c + 1,
                if (c >= n) c - n,
                if (c < n * n - n) c + n,
              ])
                if (owner[nb] < 0) nb,
          ];
          if (options.isEmpty) break;
          final next = options[random.next(options.length)];
          owner[next] = groups.length;
          group.add(next);
        }
        groups.add(group..sort());
      }
      // At most one single-cell cage per row of the grid on average.
      if (groups.where((g) => g.length == 1).length > n) continue;
      final cages = [for (final g in groups) _cage(g, s, random)];
      if (kenKenSolutions(n, cages) == 1) {
        return KenKenPuzzle._(n, s, cages);
      }
    }
  }

  static KenKenCage _cage(List<int> cells, List<int> s, SeededRandom random) {
    final v = [for (final c in cells) s[c]];
    if (v.length == 1) return (cells: cells, op: CageOp.equals, target: v[0]);
    if (v.length == 2) {
      final big = v[0] > v[1] ? v[0] : v[1];
      final small = v[0] > v[1] ? v[1] : v[0];
      final options = [
        (CageOp.subtract, big - small),
        if (big % small == 0) (CageOp.divide, big ~/ small),
        (CageOp.add, big + small),
        (CageOp.multiply, big * small),
      ];
      final (op, target) = options[random.next(options.length)];
      return (cells: cells, op: op, target: target);
    }
    return random.next(2) == 0
        ? (cells: cells, op: CageOp.add, target: v.fold(0, (a, b) => a + b))
        : (
            cells: cells,
            op: CageOp.multiply,
            target: v.fold(1, (a, b) => a * b),
          );
  }
}

typedef KenKenRun = GridPuzzleRun<KenKenPuzzle>;

const kenKenScoreVersion = 1;
