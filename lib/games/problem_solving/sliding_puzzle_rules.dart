import '../framework/choice_run.dart';
import '../framework/seeded_random.dart';

enum SlidingPuzzleTier {
  starter(rounds: 3, size: 3, scramble: 12),
  standard(rounds: 3, size: 3, scramble: 30),
  advanced(rounds: 3, size: 4, scramble: 30);

  const SlidingPuzzleTier({
    required this.rounds,
    required this.size,
    required this.scramble,
  });

  final int rounds;
  final int size;

  /// Random slides from the solved board used to build each puzzle.
  final int scramble;
}

/// Tiles 1 to n*n-1 and 0 for the gap, row by row.
typedef Board = List<int>;

Board solvedBoard(int size) => [for (var i = 1; i < size * size; i++) i, 0];

bool isSolved(Board board) {
  for (var i = 0; i < board.length - 1; i++) {
    if (board[i] != i + 1) return false;
  }
  return board.last == 0;
}

/// Whether [board] can reach the solved board, by the inversion-parity rule:
/// on odd widths inversions must be even; on even widths inversions plus the
/// gap's row counted from the bottom must be odd.
bool solvable(Board board, int size) {
  final tiles = [
    for (final t in board)
      if (t != 0) t,
  ];
  var inversions = 0;
  for (var i = 0; i < tiles.length; i++) {
    for (var j = i + 1; j < tiles.length; j++) {
      if (tiles[i] > tiles[j]) inversions++;
    }
  }
  if (size.isOdd) return inversions.isEven;
  final gapRowFromBottom = size - board.indexOf(0) ~/ size;
  return (inversions + gapRowFromBottom).isOdd;
}

/// Total distance of every tile from its home square: a lower bound on the
/// number of slides needed.
int manhattan(Board board, int size) {
  var total = 0;
  for (final (i, t) in board.indexed) {
    if (t == 0) continue;
    final home = t - 1;
    total += (i ~/ size - home ~/ size).abs() + (i % size - home % size).abs();
  }
  return total;
}

final class SlidingPuzzle {
  SlidingPuzzle(this.size, Iterable<int> start, this.scrambleMoves)
    : start = List.unmodifiable(start);

  final int size;
  final List<int> start;

  /// Slides used to scramble it: an upper bound on the best solution.
  final int scrambleMoves;
}

final class SlidingPuzzleDeck {
  SlidingPuzzleDeck({required int seed, required this.tier})
    : puzzles = _generate(seed, tier);

  SlidingPuzzleDeck.practice()
    : tier = SlidingPuzzleTier.starter,
      puzzles = List.unmodifiable([
        SlidingPuzzle(3, const [1, 2, 3, 4, 5, 6, 7, 0, 8], 1),
      ]);

  static const gameId = 'PRB11';
  static const generatorVersion = 1;
  static const maxSeed = SeededRandom.maxSeed;

  final SlidingPuzzleTier tier;
  final List<SlidingPuzzle> puzzles;

  static List<SlidingPuzzle> _generate(int seed, SlidingPuzzleTier tier) {
    if (seed < 1 || seed > maxSeed) throw ArgumentError.value(seed, 'seed');
    final random = SeededRandom(seed);
    return List.unmodifiable([
      for (var round = 0; round < tier.rounds; round++) _build(random, tier),
    ]);
  }

  /// Random slides from the solved board, never undoing the last one.
  static SlidingPuzzle _build(SeededRandom random, SlidingPuzzleTier tier) {
    final n = tier.size;
    while (true) {
      final board = solvedBoard(n);
      var gap = board.length - 1;
      var previous = -1;
      for (var step = 0; step < tier.scramble; step++) {
        final options = slidable(board, n).where((t) => t != previous).toList();
        final cell = options[random.next(options.length)];
        board[gap] = board[cell];
        board[cell] = 0;
        previous = gap;
        gap = cell;
      }
      // Keep only boards that still need real work.
      if (manhattan(board, n) < tier.scramble ~/ 3) continue;
      return SlidingPuzzle(n, board, tier.scramble);
    }
  }

  /// Squares whose tile can slide into the gap.
  static List<int> slidable(Board board, int n) {
    final gap = board.indexOf(0);
    final r = gap ~/ n, c = gap % n;
    return [
      if (r > 0) gap - n,
      if (c < n - 1) gap + 1,
      if (r < n - 1) gap + n,
      if (c > 0) gap - 1,
    ];
  }
}

final class SlidingPuzzleRun implements RoundRun {
  SlidingPuzzleRun(this.deck) {
    _reset();
  }

  static const scoreVersion = 1;
  static const advanceAction = ChoiceRun.advanceAction;
  static const giveUpAction = '+';
  static const restartAction = 'c';
  static const editLimit = 400;
  static const _cellBase = 0x0C00;
  static String slideAction(int cell) => String.fromCharCode(_cellBase + cell);

  final SlidingPuzzleDeck deck;
  final _board = <int>[];
  var _round = 0;
  var _edits = 0;
  var _moves = 0;
  var _totalCorrect = 0;
  var _reviewing = false;
  var _solved = false;

  SlidingPuzzle get puzzle => deck.puzzles[round];
  List<int> get board => List.unmodifiable(_board);
  int get moves => _moves;
  int get edits => _edits;
  bool get exhausted => _edits >= editLimit;
  int get totalCorrect => _totalCorrect;

  @override
  int get round => _round;
  @override
  int get roundCount => deck.puzzles.length;
  @override
  bool get reviewing => _reviewing;
  @override
  bool get correct => reviewing && _solved;
  @override
  bool get complete => reviewing && round + 1 == roundCount;
  @override
  int get points => (100 * totalCorrect / roundCount).round();

  @override
  bool canApply(String action) {
    if (reviewing) return action == advanceAction && !complete;
    if (action == giveUpAction) return true;
    if (exhausted) return false;
    if (action == restartAction) return _moves > 0;
    if (action.length != 1) return false;
    final cell = action.codeUnitAt(0) - _cellBase;
    return SlidingPuzzleDeck.slidable(_board, puzzle.size).contains(cell);
  }

  @override
  bool apply(String action) {
    if (!canApply(action)) return false;
    switch (action) {
      case advanceAction:
        _round++;
        _reviewing = false;
        _reset();
      case giveUpAction:
        _reviewing = true;
        _solved = false;
      case restartAction:
        _edits++;
        _board.setAll(0, puzzle.start);
        _moves = 0;
      default:
        _edits++;
        final cell = action.codeUnitAt(0) - _cellBase;
        final gap = _board.indexOf(0);
        _board[gap] = _board[cell];
        _board[cell] = 0;
        _moves++;
        if (isSolved(_board)) {
          _reviewing = true;
          _solved = true;
          _totalCorrect++;
        }
    }
    return true;
  }

  void _reset() {
    _board
      ..clear()
      ..addAll(puzzle.start);
    _edits = 0;
    _moves = 0;
    _solved = false;
  }
}
