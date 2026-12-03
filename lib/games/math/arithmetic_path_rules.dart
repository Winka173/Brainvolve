import '../framework/choice_run.dart';
import '../framework/seeded_random.dart';
import 'equation_builder_rules.dart';
import 'exact_fraction.dart';

enum ArithmeticPathTier {
  starter(4, 4, 6, 2),
  standard(5, 4, 8, 3),
  advanced(6, 5, 10, 4);

  const ArithmeticPathTier(this.rounds, this.size, this.moves, this.operations);
  final int rounds;
  final int size;
  final int moves;
  final int operations;
}

final class PathCalculation {
  const PathCalculation(this.operation, this.amount);

  final EquationOperator operation;
  final int amount;

  ExactFraction apply(ExactFraction value) {
    final operand = ExactFraction(amount);
    return switch (operation) {
      EquationOperator.add => value + operand,
      EquationOperator.subtract => value - operand,
      EquationOperator.multiply => value * operand,
      EquationOperator.divide => value / operand,
    };
  }
}

final class ArithmeticPathPanel {
  ArithmeticPathPanel(
    this.tier,
    this.opening,
    Iterable<PathCalculation?> cells,
    Iterable<int> witness,
  ) : cells = List.unmodifiable(cells),
      witness = List.unmodifiable(witness);

  final ArithmeticPathTier tier;
  final int opening;
  final List<PathCalculation?> cells;
  final List<int> witness;

  int get start => witness.first;
  int get goal => witness.last;
  late final ExactFraction total = evaluate(witness);

  ExactFraction evaluate(Iterable<int> route) {
    var result = ExactFraction(opening);
    for (final cell in route.skip(1)) {
      result = cells[cell]!.apply(result);
    }
    return result;
  }
}

final class ArithmeticPathDeck {
  ArithmeticPathDeck({required int seed, required ArithmeticPathTier tier})
    : panels = _generate(seed, tier);

  ArithmeticPathDeck.practice()
    : panels = List.unmodifiable([
        ArithmeticPathPanel(
          ArithmeticPathTier.starter,
          8,
          const [
            null,
            PathCalculation(EquationOperator.add, 2),
            PathCalculation(EquationOperator.subtract, 8),
            PathCalculation(EquationOperator.add, 2),
            PathCalculation(EquationOperator.subtract, 1),
            PathCalculation(EquationOperator.add, 2),
            PathCalculation(EquationOperator.add, 5),
            PathCalculation(EquationOperator.subtract, 1),
            PathCalculation(EquationOperator.add, 1),
            PathCalculation(EquationOperator.subtract, 3),
            PathCalculation(EquationOperator.add, 2),
            PathCalculation(EquationOperator.add, 1),
            PathCalculation(EquationOperator.add, 4),
            PathCalculation(EquationOperator.subtract, 4),
            PathCalculation(EquationOperator.add, 4),
            PathCalculation(EquationOperator.add, 3),
          ],
          const [0, 1, 5, 6, 10, 14, 15],
        ),
      ]);

  static const gameId = 'MAT19';
  static const generatorVersion = 1;
  static const maxSeed = SeededRandom.maxSeed;
  final List<ArithmeticPathPanel> panels;

  static List<ArithmeticPathPanel> _generate(
    int seed,
    ArithmeticPathTier tier,
  ) {
    RangeError.checkValueInInterval(seed, 1, maxSeed, 'seed');
    final random = SeededRandom(seed);
    return List.unmodifiable([
      for (var round = 0; round < tier.rounds; round++)
        _panel(tier, random, round),
    ]);
  }

  static ArithmeticPathPanel _panel(
    ArithmeticPathTier tier,
    SeededRandom random,
    int round,
  ) {
    final size = tier.size;
    final count = size * size;
    final start = [
      0,
      size - 1,
      count - 1,
      count - size,
    ][(round + random.next(4)) % 4];
    final goal = count - 1 - start;
    final route = [start];
    final used = {start};

    bool extend(int cell, int remaining) {
      if (remaining == 0) return cell == goal;
      if (cell == goal) return false;
      final distance =
          (cell ~/ size - goal ~/ size).abs() +
          (cell % size - goal % size).abs();
      if (distance > remaining) return false;
      final nextCells = pathNeighbors(
        cell,
        size,
      ).where((next) => !used.contains(next)).toList();
      random.shuffle(nextCells);
      for (final next in nextCells) {
        used.add(next);
        route.add(next);
        if (extend(next, remaining - 1)) return true;
        used.remove(next);
        route.removeLast();
      }
      return false;
    }

    if (!extend(start, tier.moves)) {
      throw StateError('No arithmetic route for this board size.');
    }
    PathCalculation tile(EquationOperator operation) =>
        PathCalculation(operation, switch (operation) {
          EquationOperator.add || EquationOperator.subtract =>
            1 + random.next(tier == ArithmeticPathTier.advanced ? 11 : 7),
          EquationOperator.multiply ||
          EquationOperator.divide => 2 + random.next(4),
        });
    final cells = [
      for (var cell = 0; cell < count; cell++)
        cell == start
            ? null
            : tile(EquationOperator.values[random.next(tier.operations)]),
    ];
    final witnessSteps = route.skip(1).toList();
    random.shuffle(witnessSteps);
    for (var operation = 0; operation < tier.operations; operation++) {
      cells[witnessSteps[operation]] = tile(EquationOperator.values[operation]);
    }
    return ArithmeticPathPanel(tier, 5 + random.next(12), cells, route);
  }
}

Iterable<int> pathNeighbors(int cell, int size) sync* {
  final row = cell ~/ size;
  final column = cell % size;
  if (row > 0) yield cell - size;
  if (column > 0) yield cell - 1;
  if (column + 1 < size) yield cell + 1;
  if (row + 1 < size) yield cell + size;
}

final class ArithmeticPathRun implements RoundRun {
  ArithmeticPathRun(this.deck) {
    _route.add(panel.start);
  }

  static const scoreVersion = 1;
  static const advanceAction = ChoiceRun.advanceAction;
  static const undoAction = '!';
  static const checkAction = '+';
  static const _cells = 'abcdefghijklmnopqrstuvwxy';
  static String cellAction(int cell) => _cells[cell];

  final ArithmeticPathDeck deck;
  final _route = <int>[];
  var _round = 0;
  var _hits = 0;
  var _reviewing = false;

  ArithmeticPathPanel get panel => deck.panels[round];
  List<int> get route => List.unmodifiable(_route);
  int get position => _route.last;
  int get moves => _route.length - 1;
  int get hits => _hits;
  ExactFraction get value => panel.evaluate(_route);
  bool get atGoal => position == panel.goal;

  @override
  int get round => _round;
  @override
  int get roundCount => deck.panels.length;
  @override
  bool get reviewing => _reviewing;
  @override
  bool get complete => reviewing && round + 1 == roundCount;
  @override
  bool get correct => reviewing && atGoal && value == panel.total;
  @override
  int get points => (100 * hits / roundCount).round();

  @override
  bool canApply(String action) {
    if (reviewing) return action == advanceAction && !complete;
    if (action == undoAction) return moves > 0;
    if (action == checkAction) return moves == panel.tier.moves;
    if (action.length != 1 || moves >= panel.tier.moves) return false;
    final cell = _cells.indexOf(action);
    return pathNeighbors(position, panel.tier.size).contains(cell) &&
        !_route.contains(cell) &&
        (cell != panel.goal || moves + 1 == panel.tier.moves);
  }

  @override
  bool apply(String action) {
    if (!canApply(action)) return false;
    switch (action) {
      case advanceAction:
        _round++;
        _route.clear();
        _route.add(panel.start);
        _reviewing = false;
      case checkAction:
        _reviewing = true;
        if (correct) _hits++;
      case undoAction:
        _route.removeLast();
      default:
        _route.add(_cells.indexOf(action));
    }
    return true;
  }
}
