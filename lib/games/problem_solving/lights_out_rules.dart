import '../framework/choice_run.dart';
import '../framework/seeded_random.dart';

/// Lights Out: pressing a light flips it and its four neighbours; turn all
/// the lights off within the press limit.
enum LightsOutTier {
  starter(3, 3, 3),
  standard(4, 2, 5),
  advanced(5, 2, 8);

  const LightsOutTier(this.size, this.rounds, this.scramble);

  final int size;
  final int rounds;

  /// Random presses used to scramble a dark board (so it is solvable).
  final int scramble;
}

List<bool> pressLight(List<bool> lights, int n, int cell) {
  final next = [...lights];
  final r = cell ~/ n, c = cell % n;
  for (final (dr, dc) in const [(0, 0), (1, 0), (-1, 0), (0, 1), (0, -1)]) {
    final nr = r + dr, nc = c + dc;
    if (nr >= 0 && nc >= 0 && nr < n && nc < n) {
      next[nr * n + nc] = !next[nr * n + nc];
    }
  }
  return next;
}

/// The fewest presses that turn every light off ("light chasing" over all
/// first-row choices), or null if there is no solution.
List<int>? fewestPresses(List<bool> lights, int n) {
  List<int>? best;
  for (var mask = 0; mask < 1 << n; mask++) {
    var board = [...lights];
    final presses = <int>[];
    for (var c = 0; c < n; c++) {
      if ((mask >> c) & 1 == 1) {
        board = pressLight(board, n, c);
        presses.add(c);
      }
    }
    for (var r = 1; r < n; r++) {
      for (var c = 0; c < n; c++) {
        if (board[(r - 1) * n + c]) {
          board = pressLight(board, n, r * n + c);
          presses.add(r * n + c);
        }
      }
    }
    if (board.every((on) => !on) &&
        (best == null || presses.length < best.length)) {
      best = presses;
    }
  }
  return best;
}

final class LightsOutBoard {
  LightsOutBoard._(this.size, List<bool> lights, this.fewest)
    : lights = List.unmodifiable(lights);

  final int size;
  final List<bool> lights;

  /// The fewest presses that solve the board.
  final int fewest;

  /// Presses allowed: the fewest plus some room to explore.
  int get limit => fewest + size + 2;
}

final class LightsOutDeck {
  LightsOutDeck({required int seed, required this.tier})
    : boards = _generate(seed, tier);

  LightsOutDeck.practice()
    : tier = LightsOutTier.starter,
      boards = List.unmodifiable([
        LightsOutBoard._(3, pressLight(List.filled(9, false), 3, 4), 1),
      ]);

  static const gameId = 'PRB16';
  static const generatorVersion = 1;
  static const maxSeed = SeededRandom.maxSeed;

  final LightsOutTier tier;
  final List<LightsOutBoard> boards;

  static List<LightsOutBoard> _generate(int seed, LightsOutTier tier) {
    RangeError.checkValueInInterval(seed, 1, maxSeed, 'seed');
    final random = SeededRandom(seed);
    final n = tier.size;
    final boards = <LightsOutBoard>[];
    while (boards.length < tier.rounds) {
      var lights = List.filled(n * n, false);
      final cells = List.generate(n * n, (i) => i);
      random.shuffle(cells);
      for (final cell in cells.take(tier.scramble)) {
        lights = pressLight(lights, n, cell);
      }
      final fewest = fewestPresses(lights, n);
      if (fewest == null || fewest.length < 2) continue;
      boards.add(LightsOutBoard._(n, lights, fewest.length));
    }
    return List.unmodifiable(boards);
  }
}

/// Single-character actions: a cell character ('0' is cell 0) presses it,
/// [undoAction] takes back the last press, [restartAction] restores the
/// board (presses used still count), [advanceAction] moves on.
final class LightsOutRun implements RoundRun {
  LightsOutRun(this.deck);

  static const scoreVersion = 1;
  static const advanceAction = ChoiceRun.advanceAction;
  static const undoAction = '{';
  static const restartAction = '}';
  static String pressAction(int cell) => String.fromCharCode(48 + cell);

  /// Presses, undos and restarts per board stay within this.
  static const maxActionsPerBoard = 300;

  final LightsOutDeck deck;
  final _scores = <double>[];
  final _presses = <int>[];
  var _round = 0;
  var _used = 0;
  var _actions = 0;
  var _reviewing = false;
  late List<bool> _lights = [...deck.boards[0].lights];

  LightsOutBoard get board => deck.boards[_round];
  List<bool> get lights => List.unmodifiable(_lights);
  int get used => _used;
  int get pressesLeft => board.limit - _used;
  bool get dark => _lights.every((on) => !on);
  int get solvedCount => _scores.where((s) => s > 0).length;

  @override
  int get round => _round;
  @override
  int get roundCount => deck.boards.length;
  @override
  bool get reviewing => _reviewing;
  @override
  bool get correct => reviewing && dark;
  @override
  bool get complete => reviewing && round + 1 == roundCount;

  /// Solving in the fewest presses is worth 1, using the whole limit 0.5,
  /// not solving 0.
  @override
  int get points =>
      (100 * _scores.fold(0.0, (a, b) => a + b) / roundCount).round();

  @override
  bool canApply(String action) {
    if (action.length != 1) return false;
    if (action == advanceAction) return reviewing && !complete;
    if (reviewing) return false;
    if (_actions >= maxActionsPerBoard) return false;
    if (action == undoAction) return _presses.isNotEmpty;
    if (action == restartAction) return _presses.isNotEmpty;
    final cell = action.codeUnitAt(0) - 48;
    return cell >= 0 && cell < board.size * board.size;
  }

  @override
  bool apply(String action) {
    if (!canApply(action)) return false;
    _actions++;
    switch (action) {
      case advanceAction:
        _round++;
        _actions = 0;
        _used = 0;
        _presses.clear();
        _lights = [...board.lights];
        _reviewing = false;
      case undoAction:
        _lights = pressLight(_lights, board.size, _presses.removeLast());
        _used--;
      case restartAction:
        _presses.clear();
        _lights = [...board.lights];
      default:
        final cell = action.codeUnitAt(0) - 48;
        _lights = pressLight(_lights, board.size, cell);
        _presses.add(cell);
        _used++;
        if (dark) {
          final extra = (_used - board.fewest).clamp(0, board.limit);
          final room = board.limit - board.fewest;
          _scores.add(1 - .5 * extra / room);
          _reviewing = true;
        } else if (_used >= board.limit) {
          _scores.add(0);
          _reviewing = true;
        }
    }
    return true;
  }
}

const lightsOutScoreVersion = LightsOutRun.scoreVersion;
