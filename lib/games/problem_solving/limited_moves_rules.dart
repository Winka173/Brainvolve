import '../framework/choice_run.dart';
import '../framework/seeded_random.dart';

enum LimitedMovesTier {
  starter(rounds: 4, size: 3, presses: 3, slack: 2),
  standard(rounds: 4, size: 4, presses: 5, slack: 1),
  advanced(rounds: 4, size: 5, presses: 7, slack: 0);

  const LimitedMovesTier({
    required this.rounds,
    required this.size,
    required this.presses,
    required this.slack,
  });

  final int rounds;
  final int size;

  /// Random presses used to build each board.
  final int presses;

  /// Moves allowed beyond the fewest possible.
  final int slack;
}

/// Lights flipped by pressing [cell]: itself and its four neighbours.
List<int> flips(int cell, int n) {
  final r = cell ~/ n, c = cell % n;
  return [
    cell,
    if (r > 0) cell - n,
    if (r < n - 1) cell + n,
    if (c > 0) cell - 1,
    if (c < n - 1) cell + 1,
  ];
}

/// The fewest presses that switch every light in [lit] off, solved exactly
/// over GF(2) by Gaussian elimination, trying every free variable choice;
/// null when no set of presses works.
List<int>? fewestPresses(List<bool> lit, int n) {
  final cells = n * n;
  // Row i: which presses flip light i, plus whether light i is on.
  final rows = [
    for (var i = 0; i < cells; i++)
      [for (var p = 0; p < cells; p++) flips(p, n).contains(i), lit[i]],
  ];
  final pivots = <int>[];
  var row = 0;
  for (var col = 0; col < cells && row < cells; col++) {
    final found = [
      for (var r = row; r < cells; r++)
        if (rows[r][col]) r,
    ];
    if (found.isEmpty) continue;
    final swap = rows[found.first];
    rows[found.first] = rows[row];
    rows[row] = swap;
    for (var r = 0; r < cells; r++) {
      if (r != row && rows[r][col]) {
        for (var k = col; k <= cells; k++) {
          rows[r][k] = rows[r][k] != rows[row][k];
        }
      }
    }
    pivots.add(col);
    row++;
  }
  for (var r = row; r < cells; r++) {
    if (rows[r][cells]) return null;
  }
  final free = [
    for (var c = 0; c < cells; c++)
      if (!pivots.contains(c)) c,
  ];
  List<int>? best;
  for (var mask = 0; mask < 1 << free.length; mask++) {
    final x = List.filled(cells, false);
    for (final (k, c) in free.indexed) {
      x[c] = mask >> k & 1 == 1;
    }
    for (final (r, col) in pivots.indexed) {
      var v = rows[r][cells];
      for (final c in free) {
        if (rows[r][c] && x[c]) v = !v;
      }
      x[col] = v;
    }
    final presses = [
      for (var c = 0; c < cells; c++)
        if (x[c]) c,
    ];
    if (best == null || presses.length < best.length) best = presses;
  }
  return best;
}

final class LightsBoard {
  LightsBoard(this.size, Iterable<bool> lit, this.budget)
    : lit = List.unmodifiable(lit);

  final int size;
  final List<bool> lit;

  /// Most moves allowed.
  final int budget;
}

final class LimitedMovesDeck {
  LimitedMovesDeck({required int seed, required this.tier})
    : boards = _generate(seed, tier);

  LimitedMovesDeck.practice()
    : tier = LimitedMovesTier.starter,
      boards = List.unmodifiable([
        LightsBoard(3, [
          for (var i = 0; i < 9; i++) flips(4, 3).contains(i),
        ], 1),
      ]);

  static const gameId = 'PRB15';
  static const generatorVersion = 1;
  static const maxSeed = SeededRandom.maxSeed;

  final LimitedMovesTier tier;
  final List<LightsBoard> boards;

  static List<LightsBoard> _generate(int seed, LimitedMovesTier tier) {
    if (seed < 1 || seed > maxSeed) throw ArgumentError.value(seed, 'seed');
    final random = SeededRandom(seed);
    return List.unmodifiable([
      for (var round = 0; round < tier.rounds; round++) _build(random, tier),
    ]);
  }

  /// Presses random cells on a dark board, so the lit board is solvable; the
  /// budget is the exact fewest presses plus the tier's slack.
  static LightsBoard _build(SeededRandom random, LimitedMovesTier tier) {
    final n = tier.size;
    while (true) {
      final lit = List.filled(n * n, false);
      final cells = [for (var i = 0; i < n * n; i++) i];
      random.shuffle(cells);
      for (final p in cells.take(tier.presses)) {
        for (final f in flips(p, n)) {
          lit[f] = !lit[f];
        }
      }
      final best = fewestPresses(lit, n);
      if (best == null || best.length < tier.presses - 1) continue;
      return LightsBoard(n, lit, best.length + tier.slack);
    }
  }
}

final class LimitedMovesRun implements RoundRun {
  LimitedMovesRun(this.deck) {
    _reset();
  }

  static const scoreVersion = 1;
  static const advanceAction = ChoiceRun.advanceAction;
  static const giveUpAction = '+';
  static const undoAction = 'z';
  static const restartAction = 'c';
  static const editLimit = 300;
  static const _cellBase = 0x0C00;
  static String pressAction(int cell) => String.fromCharCode(_cellBase + cell);

  final LimitedMovesDeck deck;
  final _lit = <bool>[];
  final _presses = <int>[];
  var _round = 0;
  var _edits = 0;
  var _totalCorrect = 0;
  var _reviewing = false;
  var _solved = false;

  LightsBoard get board => deck.boards[round];
  List<bool> get lit => List.unmodifiable(_lit);
  int get moves => _presses.length;
  int get left => board.budget - moves;
  int get edits => _edits;
  bool get exhausted => _edits >= editLimit;
  int get totalCorrect => _totalCorrect;

  @override
  int get round => _round;
  @override
  int get roundCount => deck.boards.length;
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
    if (action == undoAction || action == restartAction) {
      return _presses.isNotEmpty;
    }
    if (action.length != 1 || left <= 0) return false;
    final cell = action.codeUnitAt(0) - _cellBase;
    return cell >= 0 && cell < _lit.length;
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
      case undoAction:
        _edits++;
        _press(_presses.removeLast());
      case restartAction:
        _edits++;
        _presses.clear();
        _lit.setAll(0, board.lit);
      default:
        _edits++;
        final cell = action.codeUnitAt(0) - _cellBase;
        _presses.add(cell);
        _press(cell);
        if (!_lit.contains(true)) {
          _reviewing = true;
          _solved = true;
          _totalCorrect++;
        }
    }
    return true;
  }

  void _press(int cell) {
    for (final f in flips(cell, board.size)) {
      _lit[f] = !_lit[f];
    }
  }

  void _reset() {
    _lit
      ..clear()
      ..addAll(board.lit);
    _presses.clear();
    _edits = 0;
    _solved = false;
  }
}
