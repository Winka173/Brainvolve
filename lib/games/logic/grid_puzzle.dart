import 'dart:math' as math;

import '../framework/choice_run.dart';

/// A grid puzzle with one solution. Cells hold small integers; 0 is empty.
abstract class GridPuzzle {
  int get rows;
  int get cols;

  /// Values a player cell can take, 0 through `states - 1`.
  int get states;

  /// Fixed values shown from the start (null marks a player cell).
  List<int?> get givens;

  /// The unique solution, one value per cell.
  List<int> get solution;

  /// Whether [value] in [cell] counts as right (a marker such as a cross may
  /// stand for an empty cell).
  bool accepts(int cell, int value) => value == solution[cell];
}

/// How taps edit a cell.
enum GridInput {
  /// Each tap moves the cell to its next state.
  cycle,

  /// A tap selects the cell; a value key sets it.
  pad,
}

/// A run over several grid puzzles, with one-character actions so sessions
/// store them as a string:
/// - a cell character ([cellAction]) cycles or selects a cell,
/// - a value character ([valueAction]) sets the selected cell (pad input),
/// - [undoAction] reverts the last edit, [restartAction] clears the grid,
/// - [checkAction] grades the grid, [advanceAction] moves on.
final class GridPuzzleRun<P extends GridPuzzle> implements RoundRun {
  GridPuzzleRun(List<P> puzzles, {this.input = GridInput.cycle})
    : puzzles = List.unmodifiable(puzzles);

  static const advanceAction = ChoiceRun.advanceAction;
  static const checkAction = '.';
  static const undoAction = '{';
  static const restartAction = '}';
  static const maxEditsPerPuzzle = 400;
  static String cellAction(int cell) => String.fromCharCode(48 + cell);
  static String valueAction(int value) => String.fromCharCode(112 + value);

  final List<P> puzzles;
  final GridInput input;
  final _scores = <double>[];
  var _round = 0;
  var _edits = 0;
  var _reviewing = false;
  int? _selected;
  late List<int> _cells = _fresh();
  final _history = <(int, int)>[];

  P get puzzle => puzzles[_round];
  List<int> get cells => List.unmodifiable(_cells);
  int? get selected => _selected;
  bool get canUndo => _history.isNotEmpty;
  bool isGiven(int cell) => puzzle.givens[cell] != null;
  bool cellRight(int cell) => puzzle.accepts(cell, _cells[cell]);
  int get solvedCount => _scores.where((s) => s == 1).length;

  List<int> _fresh() => [for (final g in puzzles[_round].givens) g ?? 0];

  @override
  int get round => _round;
  @override
  int get roundCount => puzzles.length;
  @override
  bool get reviewing => _reviewing;
  @override
  bool get correct => reviewing && _scores.last == 1;
  @override
  bool get complete => reviewing && round + 1 == roundCount;

  /// A solved grid is worth 1; otherwise half the share of the work that is
  /// right. Cells that are right when left alone (no star, no lamp) are not
  /// work, so an untouched grid scores nothing.
  @override
  int get points =>
      (100 * _scores.fold(0.0, (a, b) => a + b) / roundCount).round();

  @override
  bool canApply(String action) {
    if (action.length != 1) return false;
    if (action == advanceAction) return reviewing && !complete;
    if (reviewing) return false;
    if (action == checkAction) return true;
    if (_edits >= maxEditsPerPuzzle) return false;
    if (action == undoAction) return _history.isNotEmpty;
    if (action == restartAction) return _history.isNotEmpty;
    final code = action.codeUnitAt(0);
    final cell = code - 48;
    if (cell >= 0 && cell < puzzle.rows * puzzle.cols && code < 112) {
      return !isGiven(cell);
    }
    final value = code - 112;
    return input == GridInput.pad &&
        value >= 0 &&
        value < puzzle.states &&
        _selected != null;
  }

  @override
  bool apply(String action) {
    if (!canApply(action)) return false;
    switch (action) {
      case advanceAction:
        _round++;
        _edits = 0;
        _selected = null;
        _history.clear();
        _cells = _fresh();
        _reviewing = false;
      case checkAction:
        final player = [
          for (var i = 0; i < _cells.length; i++)
            if (!isGiven(i)) i,
        ];
        final right = player.where(cellRight).length;
        final free = player.where((i) => puzzle.accepts(i, 0)).length;
        _scores.add(
          right == player.length
              ? 1
              : .5 * math.max(0, right - free) / (player.length - free),
        );
        _selected = null;
        _reviewing = true;
      case undoAction:
        _edits++;
        final (cell, old) = _history.removeLast();
        _cells[cell] = old;
      case restartAction:
        _edits++;
        _history.clear();
        _cells = _fresh();
      default:
        _edits++;
        final code = action.codeUnitAt(0);
        if (code < 112) {
          final cell = code - 48;
          if (input == GridInput.cycle) {
            _history.add((cell, _cells[cell]));
            _cells[cell] = (_cells[cell] + 1) % puzzle.states;
          } else {
            _selected = cell;
          }
        } else {
          final cell = _selected!;
          _history.add((cell, _cells[cell]));
          _cells[cell] = code - 112;
        }
    }
    return true;
  }
}
