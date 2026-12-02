import 'package:cognivia/games/logic/set_theory_rules.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('3,000 decks agree with an independent membership oracle', () {
    for (final tier in SetTheoryTier.values) {
      for (var seed = 1; seed <= 1000; seed++) {
        final deck = SetTheoryDeck(seed: seed, tier: tier);
        final roots = <SetOperator>{};
        expect(deck.puzzles, hasLength(tier.rounds));
        for (final puzzle in deck.puzzles) {
          final universe = Set<int>.from(
            Iterable.generate(tier.elements, (i) => i + 1),
          );
          final sets = [
            for (final bits in puzzle.sets)
              universe
                  .where((element) => (bits ~/ (1 << (element - 1))) % 2 == 1)
                  .toSet(),
          ];
          final memberships = {
            for (final element in universe)
              sets.map((set) => set.contains(element)).join(','),
          };
          expect(sets, hasLength(tier.sets));
          expect(memberships, hasLength(1 << tier.sets));
          final solution = _oracle(puzzle.expression, sets, universe);
          expect(solution, isNotEmpty);
          expect(solution, hasLength(lessThan(tier.elements)));
          expect(puzzle.members(puzzle.target), unorderedEquals(solution));
          roots.addAll(_operators(puzzle.expression));
        }
        expect(
          roots,
          containsAll(
            SetOperator.values.take(tier == SetTheoryTier.advanced ? 4 : 3),
          ),
        );
      }
    }
  });

  test('grades exact membership independent of toggle order', () {
    for (final actions in ['37+', '7333+']) {
      final run = SetTheoryRun(const SetTheoryDeck.practice());
      for (final action in actions.split('')) {
        expect(run.apply(action), isTrue);
      }
      expect(run.correct, isTrue);
      expect(run.points, 100);
      expect(run.complete, isTrue);
    }
    for (final actions in ['3+', '357+', '+']) {
      final run = SetTheoryRun(const SetTheoryDeck.practice());
      for (final action in actions.split('')) {
        expect(run.apply(action), isTrue);
      }
      expect(run.points, 0);
      expect(run.correct, isFalse);
      expect(run.complete, isTrue);
    }
  });
}

Set<int> _oracle(
  SetExpression expression,
  List<Set<int>> sets,
  Set<int> universe,
) => switch (expression) {
  SetReference(:final index) => sets[index],
  SetComplement(:final child) => universe.difference(
    _oracle(child, sets, universe),
  ),
  SetOperation(:final operator, :final left, :final right) => _combine(
    operator,
    _oracle(left, sets, universe),
    _oracle(right, sets, universe),
  ),
};

Set<int> _combine(SetOperator operator, Set<int> a, Set<int> b) =>
    switch (operator) {
      SetOperator.union => a.union(b),
      SetOperator.intersection => a.intersection(b),
      SetOperator.difference => a.difference(b),
      SetOperator.symmetricDifference =>
        a.union(b).difference(a.intersection(b)),
    };

Iterable<SetOperator> _operators(SetExpression expression) sync* {
  switch (expression) {
    case SetReference():
      break;
    case SetComplement(:final child):
      yield* _operators(child);
    case SetOperation(:final operator, :final left, :final right):
      yield operator;
      yield* _operators(left);
      yield* _operators(right);
  }
}
