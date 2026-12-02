import '../framework/choice_run.dart';
import '../framework/seeded_random.dart';
import 'exact_fraction.dart';

enum EquationBuilderTier {
  starter(4, 2, 2),
  standard(5, 3, 2),
  advanced(6, 3, 3);

  const EquationBuilderTier(this.rounds, this.leftTerms, this.rightTerms);
  final int rounds;
  final int leftTerms;
  final int rightTerms;
}

enum EquationOperator {
  add('+'),
  subtract('−'),
  multiply('×'),
  divide('÷');

  const EquationOperator(this.symbol);
  final String symbol;
}

final class EquationToken {
  const EquationToken.number(int value) : number = value, operator = null;
  const EquationToken.operation(EquationOperator value)
    : number = null,
      operator = value;

  final int? number;
  final EquationOperator? operator;
  bool get isNumber => number != null;
}

final class EquationPuzzle {
  EquationPuzzle(
    Iterable<EquationToken> tiles,
    Iterable<int> example,
    this.leftLength,
  ) : tiles = List.unmodifiable(tiles),
      example = List.unmodifiable(example);

  final List<EquationToken> tiles;
  final List<int> example;
  final int leftLength;

  bool needsNumber(int slot) =>
      slot < leftLength ? slot.isEven : (slot - leftLength).isEven;

  ({ExactFraction? left, ExactFraction? right}) values(List<int> order) => (
    left: evaluate(
      order.take(leftLength).map((index) => tiles[index]).toList(),
    ),
    right: evaluate(
      order.skip(leftLength).map((index) => tiles[index]).toList(),
    ),
  );

  static ExactFraction? evaluate(List<EquationToken> pieces) {
    if (pieces.isEmpty || pieces.length.isEven || !pieces.first.isNumber) {
      return null;
    }
    var term = ExactFraction(pieces.first.number!);
    var positive = true;
    var result = ExactFraction(0);
    for (var index = 1; index + 1 < pieces.length; index += 2) {
      final op = pieces[index].operator;
      final value = pieces[index + 1].number;
      if (op == null || value == null) return null;
      final operand = ExactFraction(value);
      switch (op) {
        case EquationOperator.multiply:
          term *= operand;
        case EquationOperator.divide:
          if (value == 0) return null;
          term /= operand;
        case EquationOperator.add || EquationOperator.subtract:
          result = positive ? result + term : result - term;
          positive = op == EquationOperator.add;
          term = operand;
      }
    }
    return positive ? result + term : result - term;
  }
}

final class EquationBuilderDeck {
  EquationBuilderDeck({required int seed, required EquationBuilderTier tier})
    : puzzles = _generate(seed, tier);

  EquationBuilderDeck.practice()
    : puzzles = List.unmodifiable([
        EquationPuzzle(
          const [
            EquationToken.number(5),
            EquationToken.operation(EquationOperator.add),
            EquationToken.number(8),
            EquationToken.number(2),
            EquationToken.operation(EquationOperator.subtract),
            EquationToken.number(1),
          ],
          const [0, 1, 3, 2, 4, 5],
          3,
        ),
      ]);

  static const gameId = 'MAT06';
  static const generatorVersion = 1;
  static const maxSeed = SeededRandom.maxSeed;

  final List<EquationPuzzle> puzzles;

  static List<EquationPuzzle> _generate(int seed, EquationBuilderTier tier) {
    RangeError.checkValueInInterval(seed, 1, maxSeed, 'seed');
    final random = SeededRandom(seed);
    return List.unmodifiable([
      for (var round = 0; round < tier.rounds; round++) _puzzle(random, tier),
    ]);
  }

  static EquationPuzzle _puzzle(SeededRandom random, EquationBuilderTier tier) {
    final leftSign = random.next(2) == 0
        ? EquationOperator.add
        : EquationOperator.subtract;
    final rightSign = random.next(2) == 0
        ? EquationOperator.add
        : EquationOperator.subtract;
    final result = 6 + random.next(17);
    final a = 2 + random.next(5);
    final b = 2 + random.next(5);
    final product = a * b;
    late final List<EquationToken> left;
    late final List<EquationToken> right;
    switch (tier) {
      case EquationBuilderTier.starter:
        left = _pair(random, result, leftSign);
        right = _pair(random, result, rightSign);
      case EquationBuilderTier.standard:
        final target = result + product;
        left = [
          EquationToken.number(
            leftSign == EquationOperator.add ? result : target + product,
          ),
          EquationToken.operation(leftSign),
          EquationToken.number(a),
          const EquationToken.operation(EquationOperator.multiply),
          EquationToken.number(b),
        ];
        right = _pair(random, target, rightSign);
      case EquationBuilderTier.advanced:
        final addition = rightSign == EquationOperator.add;
        final extra = 1 + random.next(addition ? 10 : product - 2);
        final target = addition ? product + extra : product - extra;
        final quotient = 1 + random.next(target - 1);
        final divisor = 2 + random.next(8);
        left = [
          EquationToken.number(divisor * quotient),
          const EquationToken.operation(EquationOperator.divide),
          EquationToken.number(divisor),
          const EquationToken.operation(EquationOperator.add),
          EquationToken.number(target - quotient),
        ];
        right = [
          EquationToken.number(a),
          const EquationToken.operation(EquationOperator.multiply),
          EquationToken.number(b),
          EquationToken.operation(rightSign),
          EquationToken.number(extra),
        ];
    }
    final tiles = [...left, ...right];
    final ids = List.generate(tiles.length, (index) => index);
    random.shuffle(ids);
    return EquationPuzzle(
      ids.map((index) => tiles[index]),
      Iterable<int>.generate(tiles.length).map(ids.indexOf),
      left.length,
    );
  }

  static List<EquationToken> _pair(
    SeededRandom random,
    int target,
    EquationOperator operation,
  ) {
    final add = operation == EquationOperator.add;
    final small = 1 + random.next(add ? target - 1 : 9);
    return [
      EquationToken.number(add ? target - small : target + small),
      EquationToken.operation(operation),
      EquationToken.number(small),
    ];
  }
}

final class EquationBuilderRun implements RoundRun {
  EquationBuilderRun(this.deck) {
    _reset();
  }

  static const scoreVersion = 1;
  static const clearAction = 'x';
  static const checkAction = '+';
  static const advanceAction = ChoiceRun.advanceAction;
  static String slotAction(int slot) => '$slot';
  static String tileAction(int tile) => String.fromCharCode(97 + tile);

  final EquationBuilderDeck deck;
  late List<int?> _slots;
  var _round = 0;
  var _active = 0;
  var _hits = 0;
  var _reviewing = false;
  ExactFraction? _left;
  ExactFraction? _right;

  EquationPuzzle get puzzle => deck.puzzles[round];
  List<int?> get slots => List.unmodifiable(_slots);
  int get active => _active;
  int get hits => _hits;
  ExactFraction? get leftValue => _left;
  ExactFraction? get rightValue => _right;

  @override
  int get round => _round;
  @override
  int get roundCount => deck.puzzles.length;
  @override
  bool get reviewing => _reviewing;
  @override
  bool get complete => reviewing && round + 1 == roundCount;
  @override
  bool get correct => reviewing && leftValue != null && leftValue == rightValue;
  @override
  int get points => (100 * hits / roundCount).round();

  @override
  bool canApply(String action) {
    if (reviewing) return action == advanceAction && !complete;
    if (action == clearAction) return _slots[active] != null;
    if (action == checkAction) return !_slots.contains(null);
    if (action.length != 1) return false;
    final slot = int.tryParse(action);
    if (slot != null && slot >= 0 && slot < _slots.length && slot != active) {
      return true;
    }
    final index = action.codeUnitAt(0) - 97;
    return index >= 0 &&
        index < _slots.length &&
        _slots[active] != index &&
        puzzle.tiles[index].isNumber == puzzle.needsNumber(active);
  }

  @override
  bool apply(String action) {
    if (!canApply(action)) return false;
    switch (action) {
      case advanceAction:
        _round++;
        _reset();
      case checkAction:
        final result = puzzle.values(_slots.cast<int>());
        _left = result.left;
        _right = result.right;
        _reviewing = true;
        if (correct) _hits++;
      case clearAction:
        _slots[active] = null;
      default:
        final slot = int.tryParse(action);
        if (slot != null) {
          _active = slot;
        } else {
          final index = action.codeUnitAt(0) - 97;
          final previous = _slots.indexOf(index);
          if (previous >= 0) _slots[previous] = null;
          _slots[active] = index;
          final next = _slots.indexOf(null);
          if (next >= 0) _active = next;
        }
    }
    return true;
  }

  void _reset() {
    _active = 0;
    _reviewing = false;
    _left = null;
    _right = null;
    _slots = List.filled(puzzle.tiles.length, null);
  }
}
