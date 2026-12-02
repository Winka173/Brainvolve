import 'package:cognivia/games/logic/balance_logic_rules.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test(
    '3,000 decks have one positive solution under independent weight enumeration',
    () {
      for (final tier in BalanceLogicTier.values) {
        final assignments = _assignments(tier.symbols, tier.maxWeight).toList();
        for (var seed = 1; seed <= 1000; seed++) {
          final deck = BalanceLogicDeck(seed: seed, tier: tier);
          expect(deck.puzzles, hasLength(tier.rounds));
          for (final puzzle in deck.puzzles) {
            expect(puzzle.equations, hasLength(tier.symbols));
            final compatible = assignments
                .where(
                  (weights) =>
                      puzzle.equations.every((row) => _balances(row, weights)),
                )
                .take(2)
                .toList();
            expect(compatible, [puzzle.weights]);
            expect(puzzle.options.toSet(), hasLength(tier.options));
            expect(
              puzzle.options[puzzle.answerIndex],
              compatible.single[puzzle.target],
            );
            if (tier == BalanceLogicTier.starter) {
              expect(
                puzzle.equations.any(
                  (row) =>
                      row.coefficients.where((factor) => factor != 0).length ==
                      1,
                ),
                isTrue,
              );
            } else {
              expect(
                puzzle.equations.every(
                  (row) =>
                      row.coefficients.any((factor) => factor > 0) &&
                      row.coefficients.any((factor) => factor < 0),
                ),
                isTrue,
              );
            }
          }
        }
      }
    },
  );

  test('practice combines balances to derive the target weight', () {
    final run = BalanceLogicRun(const BalanceLogicDeck.practice());
    expect(run.puzzle.options, [4, 5, 6]);
    expect(run.apply('1'), isTrue);
    expect(run.complete, isTrue);
    expect(run.points, 100);
    expect(run.correct, isTrue);
  });
}

Iterable<List<int>> _assignments(
  int count,
  int maximum, [
  List<int> prefix = const [],
]) sync* {
  if (prefix.length == count) {
    yield prefix;
  } else {
    for (var weight = 1; weight <= maximum; weight++) {
      yield* _assignments(count, maximum, [...prefix, weight]);
    }
  }
}

bool _balances(BalanceEquation row, List<int> weights) {
  var left = row.units < 0 ? -row.units : 0;
  var right = row.units > 0 ? row.units : 0;
  for (var symbol = 0; symbol < weights.length; symbol++) {
    final amount = row.coefficients[symbol] * weights[symbol];
    if (amount < 0) {
      right -= amount;
    } else {
      left += amount;
    }
  }
  return left == right;
}
