import '../framework/seeded_random.dart';
import 'grid_puzzle.dart';
import 'nonogram_pictures.dart';

/// Nonogram: fill cells so each row and column matches its run clues; the
/// finished grid is the silhouette of a game illustration.
enum NonogramTier {
  starter(5, 2),
  standard(6, 2),
  advanced(8, 2);

  const NonogramTier(this.size, this.rounds);

  final int size;
  final int rounds;
}

/// Run lengths of filled cells along a line.
List<int> nonogramClue(Iterable<int> line) {
  final runs = <int>[];
  var n = 0;
  for (final v in line) {
    if (v == 1) {
      n++;
    } else if (n > 0) {
      runs.add(n);
      n = 0;
    }
  }
  if (n > 0) runs.add(n);
  return runs;
}

final class NonogramPuzzle extends GridPuzzle {
  NonogramPuzzle(this.picture)
    : solution = List.unmodifiable(picture.bits.split('').map(int.parse));

  /// Cell states: empty, filled, crossed out (a note meaning empty).
  static const empty = 0, filled = 1, crossed = 2;

  final NonogramPicture picture;
  @override
  final List<int> solution;

  @override
  int get rows => picture.size;
  @override
  int get cols => picture.size;
  @override
  int get states => 3;
  @override
  List<int?> get givens => List.filled(rows * cols, null);

  @override
  bool accepts(int cell, int value) =>
      (value == filled) == (solution[cell] == filled);

  List<int> rowClue(int r) =>
      nonogramClue(solution.sublist(r * cols, (r + 1) * cols));
  List<int> colClue(int c) =>
      nonogramClue([for (var r = 0; r < rows; r++) solution[r * cols + c]]);

  /// Whether a line of the player's grid already matches its clue.
  bool lineDone(List<int> cells, int index, {required bool row}) {
    final line = row
        ? cells.sublist(index * cols, (index + 1) * cols)
        : [for (var r = 0; r < rows; r++) cells[r * cols + index]];
    final want = row ? rowClue(index) : colClue(index);
    final have = nonogramClue(line);
    if (want.length != have.length) return false;
    for (var i = 0; i < want.length; i++) {
      if (want[i] != have[i]) return false;
    }
    return true;
  }
}

final class NonogramDeck {
  NonogramDeck({required int seed, required this.tier})
    : puzzles = _generate(seed, tier);

  NonogramDeck.practice()
    : tier = NonogramTier.starter,
      puzzles = List.unmodifiable([
        NonogramPuzzle(nonogramPictures.firstWhere((p) => p.size == 5)),
      ]);

  static const gameId = 'LOG21';
  static const generatorVersion = 1;
  static const maxSeed = SeededRandom.maxSeed;

  final NonogramTier tier;
  final List<NonogramPuzzle> puzzles;

  static List<NonogramPuzzle> _generate(int seed, NonogramTier tier) {
    RangeError.checkValueInInterval(seed, 1, maxSeed, 'seed');
    final random = SeededRandom(seed);
    final pool = [
      for (final p in nonogramPictures)
        if (p.size == tier.size) p,
    ];
    random.shuffle(pool);
    return List.unmodifiable(pool.take(tier.rounds).map(NonogramPuzzle.new));
  }
}

typedef NonogramRun = GridPuzzleRun<NonogramPuzzle>;

/// Score version for Nonogram runs.
const nonogramScoreVersion = 1;
