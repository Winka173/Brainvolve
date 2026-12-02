import 'package:cognivia/games/math/number_balance_rules.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('3,000 decks have a single equalizing pair and both operator signs', () {
    for (final tier in NumberBalanceTier.values) {
      final signatures = <String>{};
      for (var seed = 1; seed <= 1000; seed++) {
        final deck = NumberBalanceDeck(seed: seed, tier: tier);
        final copy = NumberBalanceDeck(seed: seed, tier: tier);
        final signs = <int>{};
        expect(deck.puzzles.length, tier.rounds);
        for (final (index, puzzle) in deck.puzzles.indexed) {
          final duplicate = copy.puzzles[index];
          expect(puzzle.tiles, duplicate.tiles);
          expect(puzzle.solution, duplicate.solution);
          expect(puzzle.tiles.length, tier.tiles);
          expect(puzzle.tiles.toSet().length, tier.tiles);
          expect(
            puzzle.left.coefficient.abs(),
            inInclusiveRange(1, tier.factor),
          );
          expect(
            puzzle.right.coefficient.abs(),
            inInclusiveRange(1, tier.factor),
          );
          expect(puzzle.tiles, everyElement(inInclusiveRange(1, tier.maxTile)));
          signs.add(puzzle.left.coefficient.sign);
          final answers = <BalancePair>[];
          final leftValues = [
            for (final tile in puzzle.tiles)
              puzzle.left.base + puzzle.left.coefficient * tile,
          ];
          final rightValues = [
            for (final tile in puzzle.tiles)
              puzzle.right.base + puzzle.right.coefficient * tile,
          ];
          for (final (left, a) in leftValues.indexed) {
            for (final (right, b) in rightValues.indexed) {
              if (left != right && a == b) {
                answers.add((left: left, right: right));
              }
            }
          }
          expect(answers, [puzzle.solution]);
          expect(leftValues, everyElement(greaterThan(0)));
          expect(rightValues, everyElement(greaterThan(0)));
          signatures.add(
            '${puzzle.tiles}/${puzzle.left.base}/${puzzle.right.base}',
          );
        }
        expect(signs, tier == NumberBalanceTier.starter ? {1} : {1, -1});
      }
      expect(signatures.length, greaterThan(1000));
    }
  });

  test('a placed tile moves between sides and gets checked only once', () {
    final run = NumberBalanceRun(NumberBalanceDeck.practice());
    const left = NumberBalanceRun.leftAction;
    const right = NumberBalanceRun.rightAction;
    const clear = NumberBalanceRun.clearAction;
    const check = NumberBalanceRun.checkAction;
    expect(run.apply(check), isFalse);
    expect(run.apply(clear), isFalse);
    expect(run.apply('01'), isFalse);
    expect(run.apply('1'), isTrue);
    expect(run.side, BalanceSide.right);
    expect(run.left, 1);
    expect(run.apply('1'), isTrue);
    expect(run.left, isNull);
    expect(run.right, 1);
    expect(run.side, BalanceSide.left);
    expect(run.apply(right), isTrue);
    expect(run.apply('1'), isFalse);
    expect(run.apply(clear), isTrue);
    expect(run.right, isNull);
    expect(run.apply(left), isTrue);
    expect(run.apply('1'), isTrue);
    expect(run.apply('2'), isTrue);
    expect(run.leftTotal, 12);
    expect(run.rightTotal, 12);
    expect(run.apply(check), isTrue);
    expect(run.correct, isTrue);
    expect(run.complete, isTrue);
    expect(run.apply(check), isFalse);
    expect(run.points, 100);
  });
}
