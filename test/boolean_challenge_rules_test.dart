import 'package:cognivia/games/logic/boolean_challenge_rules.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test(
    '3,000 decks balance outcomes and every variable can affect the expression',
    () {
      for (final tier in BooleanChallengeTier.values) {
        for (var seed = 1; seed <= 1000; seed++) {
          final deck = BooleanChallengeDeck(seed: seed, tier: tier);
          expect(deck.puzzles, hasLength(tier.rounds));
          expect(
            deck.puzzles.where((puzzle) => puzzle.answerIndex == 0),
            hasLength(tier.rounds ~/ 2),
          );
          for (final puzzle in deck.puzzles) {
            final limit = 1 << puzzle.variables;
            final table = [
              for (var mask = 0; mask < limit; mask++)
                _independent(puzzle.expression, mask),
            ];
            expect(table.toSet(), {0, 1});
            expect(puzzle.answerIndex, 1 - table[puzzle.assignment]);
            for (var index = 0; index < puzzle.variables; index++) {
              expect(
                Iterable<int>.generate(
                  limit,
                ).any((mask) => table[mask] != table[mask ^ (1 << index)]),
                isTrue,
              );
            }
          }
        }
      }
    },
  );

  test('practice uses a negated operand', () {
    final run = BooleanChallengeRun(const BooleanChallengeDeck.practice());
    expect(run.apply('0'), isTrue);
    expect(run.complete, isTrue);
    expect(run.points, 100);
  });
}

int _independent(BooleanExpression expression, int assignment) =>
    switch (expression) {
      BooleanVariable(:final index) => (assignment ~/ (1 << index)) % 2,
      BooleanNot(:final child) => 1 - _independent(child, assignment),
      BooleanOperation(:final operator, :final left, :final right) => _table(
        operator,
      )[2 * _independent(left, assignment) + _independent(right, assignment)],
    };

List<int> _table(BooleanOperator operator) => switch (operator) {
  BooleanOperator.and => const [0, 0, 0, 1],
  BooleanOperator.or => const [0, 1, 1, 1],
  BooleanOperator.xor => const [0, 1, 1, 0],
  BooleanOperator.implies => const [1, 1, 0, 1],
};
