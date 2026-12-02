import 'package:cognivia/games/math/equation_builder_rules.dart';
import 'package:cognivia/games/math/exact_fraction.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test(
    '3,000 decks contain a full equal-side solution with the advertised operators',
    () {
      const termCounts = [(2, 2), (3, 2), (3, 3)];
      for (final (tierIndex, tier) in EquationBuilderTier.values.indexed) {
        final expected = termCounts[tierIndex];
        final observed = <EquationOperator>{};
        for (var seed = 1; seed <= 1000; seed++) {
          final deck = EquationBuilderDeck(seed: seed, tier: tier);
          final copy = EquationBuilderDeck(seed: seed, tier: tier);
          expect(deck.puzzles.length, tier.rounds);
          for (final (round, puzzle) in deck.puzzles.indexed) {
            final tiles = puzzle.tiles;
            final order = puzzle.example;
            expect(order.toSet(), {for (var i = 0; i < tiles.length; i++) i});
            expect(puzzle.leftLength, 2 * expected.$1 - 1);
            expect(tiles.length, 2 * (expected.$1 + expected.$2) - 2);
            expect(order, copy.puzzles[round].example);
            expect(
              tiles.map((item) => (item.number, item.operator)),
              copy.puzzles[round].tiles.map(
                (item) => (item.number, item.operator),
              ),
            );
            for (final (slot, index) in order.indexed) {
              final token = tiles[index];
              expect(puzzle.needsNumber(slot), token.isNumber);
              if (token.operator case final operator?) observed.add(operator);
              if (token.number case final number?) {
                expect(number, greaterThan(0));
              }
            }
            final left = _integerOracle(
              order.take(puzzle.leftLength).map((i) => tiles[i]).toList(),
            );
            final right = _integerOracle(
              order.skip(puzzle.leftLength).map((i) => tiles[i]).toList(),
            );
            expect(left, greaterThan(0));
            expect(left, right);
            expect(puzzle.values(order), (
              left: ExactFraction(left),
              right: ExactFraction(right),
            ));
          }
        }
        expect(observed.contains(EquationOperator.multiply), tierIndex >= 1);
        expect(observed.contains(EquationOperator.divide), tierIndex == 2);
      }
    },
  );

  test(
    'the exact parser respects precedence and accepts fractional equality',
    () {
      const n = EquationToken.number;
      const divide = EquationToken.operation(EquationOperator.divide);
      const multiply = EquationToken.operation(EquationOperator.multiply);
      const add = EquationToken.operation(EquationOperator.add);
      const subtract = EquationToken.operation(EquationOperator.subtract);
      expect(
        EquationPuzzle.evaluate([n(3), add, n(4), multiply, n(5)]),
        ExactFraction(23),
      );
      expect(
        EquationPuzzle.evaluate([n(1), divide, n(3), multiply, n(3)]),
        ExactFraction(1),
      );
      expect(
        EquationPuzzle.evaluate([n(1), subtract, n(4), divide, n(6)]),
        ExactFraction(1, 3),
      );
      expect(EquationPuzzle.evaluate([n(1), divide, n(0)]), isNull);
      expect(EquationPuzzle.evaluate([n(1), n(2), n(3)]), isNull);
      expect(ExactFraction(8, -12).toString(), '-2/3');
    },
  );

  test('the run accepts an alternate arrangement and prevents tile reuse', () {
    final run = EquationBuilderRun(EquationBuilderDeck.practice());
    const check = EquationBuilderRun.checkAction;
    const clear = EquationBuilderRun.clearAction;
    String tile(int index) => EquationBuilderRun.tileAction(index);
    expect(run.apply(check), isFalse);
    expect(run.apply(tile(1)), isFalse);
    expect(run.apply(tile(3)), isTrue);
    expect(run.active, 1);
    expect(run.apply('0'), isTrue);
    expect(run.apply(clear), isTrue);
    for (final index in [3, 1, 0, 2, 4, 5]) {
      expect(run.apply(tile(index)), isTrue);
    }
    expect(run.apply(check), isTrue);
    expect(
      (run.leftValue, run.rightValue),
      (ExactFraction(7), ExactFraction(7)),
    );
    expect(run.correct, isTrue);
    expect(run.complete, isTrue);
    expect(run.points, 100);
    expect(run.apply(check), isFalse);
  });
}

int _integerOracle(List<EquationToken> pieces) {
  final spaced = [...pieces];
  for (var index = 1; index < spaced.length; index += 2) {
    final op = spaced[index].operator;
    if (op != EquationOperator.multiply && op != EquationOperator.divide) {
      continue;
    }
    final lhs = spaced[index - 1].number!;
    final rhs = spaced[index + 1].number!;
    if (op == EquationOperator.divide) expect(lhs % rhs, 0);
    final answer = op == EquationOperator.divide ? lhs ~/ rhs : lhs * rhs;
    spaced.replaceRange(index - 1, index + 2, [EquationToken.number(answer)]);
    index -= 2;
  }
  var sum = spaced.first.number!;
  for (var index = 1; index < spaced.length; index += 2) {
    final value = spaced[index + 1].number!;
    sum += spaced[index].operator == EquationOperator.add ? value : -value;
  }
  return sum;
}
