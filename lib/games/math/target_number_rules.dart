import '../framework/choice_run.dart';
import '../framework/seeded_random.dart';
import 'equation_builder_rules.dart';
import 'exact_fraction.dart';

enum TargetNumberTier {
  starter(4, 4, 2),
  standard(5, 5, 3),
  advanced(6, 6, 4);

  const TargetNumberTier(this.rounds, this.tiles, this.operationCount);

  final int rounds;
  final int tiles;
  final int operationCount;
  Iterable<EquationOperator> get operators =>
      EquationOperator.values.take(operationCount);
}

final class TargetExpression {
  TargetExpression.leaf(int number)
    : value = ExactFraction(number),
      left = null,
      right = null,
      operator = null;

  const TargetExpression._(this.value, this.left, this.right, this.operator);

  final ExactFraction value;
  final TargetExpression? left;
  final TargetExpression? right;
  final EquationOperator? operator;

  bool get isLeaf => operator == null;

  String get label => isLeaf
      ? targetNumberLabel(value)
      : '(${left!.label} ${operator!.symbol} ${right!.label})';

  TargetExpression? combine(
    EquationOperator operation,
    TargetExpression other,
  ) {
    final result = switch (operation) {
      EquationOperator.add => value + other.value,
      EquationOperator.subtract => value - other.value,
      EquationOperator.multiply => value * other.value,
      EquationOperator.divide =>
        other.value.numerator == BigInt.zero ? null : value / other.value,
    };
    return result == null
        ? null
        : TargetExpression._(result, this, other, operation);
  }
}

String targetNumberLabel(ExactFraction value) =>
    value.toString().replaceFirst('-', '−');

final class TargetNumberPuzzle {
  TargetNumberPuzzle(this.tier, Iterable<int> given, this.witness)
    : tiles = List.unmodifiable(given);

  final TargetNumberTier tier;
  final List<int> tiles;
  final TargetExpression witness;
  ExactFraction get target => witness.value;
}

final class TargetNumberDeck {
  TargetNumberDeck({required int seed, required TargetNumberTier tier})
    : puzzles = _generate(seed, tier);

  TargetNumberDeck.practice()
    : puzzles = List.unmodifiable([
        TargetNumberPuzzle(
          TargetNumberTier.starter,
          [3, 8, 4, 2],
          _apply(
            EquationOperator.add,
            _apply(
              EquationOperator.subtract,
              TargetExpression.leaf(8),
              TargetExpression.leaf(4),
            ),
            _apply(
              EquationOperator.add,
              TargetExpression.leaf(3),
              TargetExpression.leaf(2),
            ),
          ),
        ),
      ]);

  static const gameId = 'MAT15';
  static const generatorVersion = 1;
  static const maxSeed = SeededRandom.maxSeed;
  final List<TargetNumberPuzzle> puzzles;

  static List<TargetNumberPuzzle> _generate(int seed, TargetNumberTier tier) {
    RangeError.checkValueInInterval(seed, 1, maxSeed, 'seed');
    final random = SeededRandom(seed);
    return List.unmodifiable([
      for (var round = 0; round < tier.rounds; round++)
        _puzzle(tier, random, round),
    ]);
  }

  static TargetNumberPuzzle _puzzle(
    TargetNumberTier tier,
    SeededRandom random,
    int round,
  ) {
    final largest = tier == TargetNumberTier.starter ? 15 : 30;
    final numbers = [
      10 + random.next(largest - 9),
      2 + random.next(7),
      7 + random.next(10),
      2 + random.next(5),
      if (tier.tiles >= 5) 2 + random.next(9),
      if (tier.tiles >= 6) 2 + random.next(6),
    ];
    final variant = round % 3;
    if (tier == TargetNumberTier.advanced &&
        variant == 1 &&
        numbers[0] == numbers[1] * numbers[3]) {
      numbers[0]--;
    }
    final terms = numbers.map(TargetExpression.leaf).toList();
    final a = terms[0], b = terms[1], c = terms[2], d = terms[3];
    const add = EquationOperator.add;
    const sub = EquationOperator.subtract;
    const mul = EquationOperator.multiply;
    const div = EquationOperator.divide;
    final witness = switch (tier) {
      TargetNumberTier.starter => switch (variant) {
        0 => _apply(add, _apply(sub, a, b), _apply(add, c, d)),
        1 => _apply(sub, _apply(add, a, c), _apply(add, b, d)),
        _ => _apply(sub, _apply(add, b, d), _apply(add, a, c)),
      },
      TargetNumberTier.standard => switch (variant) {
        0 => _apply(
          add,
          _apply(mul, _apply(sub, a, b), c),
          _apply(add, d, terms[4]),
        ),
        1 => _apply(
          sub,
          _apply(mul, a, _apply(add, b, d)),
          _apply(add, c, terms[4]),
        ),
        _ => _apply(
          mul,
          _apply(sub, a, b),
          _apply(add, c, _apply(sub, terms[4], d)),
        ),
      },
      TargetNumberTier.advanced => switch (variant) {
        0 => _apply(
          div,
          _apply(add, _apply(mul, a, b), _apply(sub, c, d)),
          _apply(add, terms[4], terms[5]),
        ),
        1 => _apply(
          mul,
          _apply(sub, _apply(div, a, b), d),
          _apply(add, c, _apply(add, terms[4], terms[5])),
        ),
        _ => _apply(
          sub,
          _apply(div, _apply(add, a, c), b),
          _apply(mul, d, _apply(add, terms[4], terms[5])),
        ),
      },
    };
    random.shuffle(numbers);
    return TargetNumberPuzzle(tier, numbers, witness);
  }
}

TargetExpression _apply(
  EquationOperator operation,
  TargetExpression left,
  TargetExpression right,
) => left.combine(operation, right)!;

final class TargetNumberRun implements RoundRun {
  TargetNumberRun(this.deck) {
    _reset();
  }

  static const scoreVersion = 1;
  static const advanceAction = ChoiceRun.advanceAction;
  static const undoAction = 'u';
  static const checkAction = '=';
  static const _tiles = 'abcdef';
  static const _operations = 'jklm';

  static String tileAction(int lane) => _tiles[lane];
  static String operationAction(EquationOperator operation) =>
      _operations[operation.index];

  final TargetNumberDeck deck;
  late List<TargetExpression?> _lanes;
  final _undo = <List<TargetExpression?>>[];
  var _round = 0;
  var _hits = 0;
  var _reviewing = false;
  int? _first;
  int? _second;

  TargetNumberPuzzle get puzzle => deck.puzzles[round];
  List<TargetExpression?> get lanes => List.unmodifiable(_lanes);
  int? get first => _first;
  int? get second => _second;
  int get hits => _hits;
  int get remaining => _lanes.length - _undo.length;
  TargetExpression? get answer =>
      remaining == 1 ? _lanes.nonNulls.single : null;

  @override
  int get round => _round;
  @override
  int get roundCount => deck.puzzles.length;
  @override
  bool get reviewing => _reviewing;
  @override
  bool get complete => reviewing && round + 1 == roundCount;
  @override
  bool get correct => reviewing && answer?.value == puzzle.target;
  @override
  int get points => (100 * hits / roundCount).round();

  @override
  bool canApply(String action) {
    if (reviewing) return action == advanceAction && !complete;
    if (action == undoAction) return _undo.isNotEmpty;
    if (action == checkAction) return remaining == 1;
    if (action.length != 1) return false;
    final lane = _tiles.indexOf(action);
    if (lane >= 0) {
      return remaining > 1 && lane < _lanes.length && _lanes[lane] != null;
    }
    final operation = _operations.indexOf(action);
    if (operation < 0 ||
        operation >= puzzle.tier.operationCount ||
        first == null ||
        second == null) {
      return false;
    }
    return operation != EquationOperator.divide.index ||
        _lanes[second!]!.value.numerator != BigInt.zero;
  }

  @override
  bool apply(String action) {
    if (!canApply(action)) return false;
    switch (action) {
      case advanceAction:
        _round++;
        _reset();
      case checkAction:
        _reviewing = true;
        if (correct) _hits++;
      case undoAction:
        _lanes = _undo.removeLast();
        _clearSelection();
      default:
        final lane = _tiles.indexOf(action);
        if (lane >= 0) {
          _select(lane);
        } else {
          final operation =
              EquationOperator.values[_operations.indexOf(action)];
          _undo.add([..._lanes]);
          _lanes[first!] = _lanes[first!]!.combine(operation, _lanes[second!]!);
          _lanes[second!] = null;
          _clearSelection();
        }
    }
    return true;
  }

  void _select(int lane) {
    if (lane == first) {
      _first = second;
      _second = null;
    } else if (lane == second) {
      _second = null;
    } else if (first == null) {
      _first = lane;
    } else {
      _second = lane;
    }
  }

  void _clearSelection() {
    _first = null;
    _second = null;
  }

  void _reset() {
    _lanes = puzzle.tiles
        .map<TargetExpression?>(TargetExpression.leaf)
        .toList();
    _undo.clear();
    _clearSelection();
    _reviewing = false;
  }
}
