import 'package:cognivia/games/math/equation_builder_rules.dart';
import 'package:cognivia/games/math/target_number_rules.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test(
    '3,000 decks have exact feasible proofs using every provided tile once',
    () {
      const multiply = EquationOperator.multiply;
      const divide = EquationOperator.divide;
      for (final tier in TargetNumberTier.values) {
        for (var seed = 1; seed <= 1000; seed++) {
          final deck = TargetNumberDeck(seed: seed, tier: tier);
          final duplicate = TargetNumberDeck(seed: seed, tier: tier);
          expect(deck.puzzles, hasLength(tier.rounds));
          final targets = <String>{};
          for (final (index, puzzle) in deck.puzzles.indexed) {
            final proof = _evaluate(puzzle.witness);
            expect(
              puzzle.witness.label,
              duplicate.puzzles[index].witness.label,
            );
            expect(puzzle.tiles, duplicate.puzzles[index].tiles);
            expect(puzzle.tiles.length, tier.tiles);
            expect(proof.leaves..sort(), [...puzzle.tiles]..sort());
            expect(proof.operators.every(tier.operators.contains), isTrue);
            expect(
              proof.numerator * puzzle.target.denominator,
              puzzle.target.numerator * proof.denominator,
            );
            expect(
              proof.operators.contains(multiply),
              tier != TargetNumberTier.starter,
            );
            expect(
              proof.operators.contains(divide),
              tier == TargetNumberTier.advanced,
            );
            targets.add(puzzle.target.toString());
          }
          expect(targets.length, greaterThan(1));
        }
      }
    },
  );

  test(
    'an alternate full expression reaches a target and an undo restores both operands',
    () {
      final run = TargetNumberRun(TargetNumberDeck.practice());
      expect(run.apply(TargetNumberRun.checkAction), isFalse);
      _combine(run, 1, EquationOperator.add, 0);
      expect(run.lanes[1]!.value.toString(), '11');
      expect(run.lanes[0], isNull);
      expect(run.apply(TargetNumberRun.undoAction), isTrue);
      expect(run.lanes[0]!.value.toString(), '3');
      expect(run.lanes[1]!.value.toString(), '8');
      _combine(run, 1, EquationOperator.add, 0);
      _combine(run, 2, EquationOperator.subtract, 3);
      _combine(run, 1, EquationOperator.subtract, 2);
      expect(run.answer!.label, '((8 + 3) − (4 − 2))');
      expect(run.answer!.label, isNot(run.puzzle.witness.label));
      expect(run.apply(TargetNumberRun.checkAction), isTrue);
      expect(run.correct, isTrue);
      expect(run.points, 100);
    },
  );

  test(
    'a zero divisor is disabled without destroying the current selection',
    () {
      final deck = Iterable.generate(
        20,
        (index) =>
            TargetNumberDeck(seed: index + 1, tier: TargetNumberTier.advanced),
      ).firstWhere((deck) => deck.puzzles.first.tiles.toSet().length < 6);
      final run = TargetNumberRun(deck);
      final tiles = run.puzzle.tiles;
      final left = tiles.indexWhere(
        (number) => tiles.indexOf(number) != tiles.lastIndexOf(number),
      );
      final right = tiles.lastIndexOf(tiles[left]);
      _combine(run, left, EquationOperator.subtract, right);
      final first = run.lanes.indexWhere(
        (expression) =>
            expression != null && expression.value.numerator != BigInt.zero,
      );
      expect(run.apply(TargetNumberRun.tileAction(first)), isTrue);
      expect(run.apply(TargetNumberRun.tileAction(left)), isTrue);
      expect(
        run.apply(TargetNumberRun.operationAction(EquationOperator.divide)),
        isFalse,
      );
      expect(run.first, first);
      expect(run.second, left);
      expect(run.remaining, 5);
    },
  );
}

void _combine(
  TargetNumberRun run,
  int left,
  EquationOperator operation,
  int right,
) {
  expect(run.apply(TargetNumberRun.tileAction(left)), isTrue);
  expect(run.apply(TargetNumberRun.tileAction(right)), isTrue);
  expect(run.apply(TargetNumberRun.operationAction(operation)), isTrue);
}

typedef _Proof = ({
  BigInt numerator,
  BigInt denominator,
  List<int> leaves,
  Set<EquationOperator> operators,
});

_Proof _evaluate(TargetExpression tree) {
  if (tree.isLeaf) {
    final number = int.parse(tree.label);
    return (
      numerator: BigInt.from(number),
      denominator: BigInt.one,
      leaves: [number],
      operators: {},
    );
  }
  final a = _evaluate(tree.left!);
  final b = _evaluate(tree.right!);
  final operation = tree.operator!;
  final (numerator, denominator) = switch (operation) {
    EquationOperator.add => (
      a.numerator * b.denominator + b.numerator * a.denominator,
      a.denominator * b.denominator,
    ),
    EquationOperator.subtract => (
      a.numerator * b.denominator - b.numerator * a.denominator,
      a.denominator * b.denominator,
    ),
    EquationOperator.multiply => (
      a.numerator * b.numerator,
      a.denominator * b.denominator,
    ),
    EquationOperator.divide => (
      a.numerator * b.denominator,
      a.denominator * b.numerator,
    ),
  };
  expect(denominator, isNot(BigInt.zero));
  return (
    numerator: numerator,
    denominator: denominator,
    leaves: [...a.leaves, ...b.leaves],
    operators: {...a.operators, ...b.operators, operation},
  );
}
