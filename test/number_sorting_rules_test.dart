import 'package:cognivia/games/math/exact_fraction.dart';
import 'package:cognivia/games/math/number_sorting_rules.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test(
    '3,000 decks match independently parsed rational order and tie spacing',
    () {
      final notations = <SortedNotation>{};
      for (final tier in NumberSortingTier.values) {
        for (var seed = 1; seed <= 1000; seed++) {
          final deck = NumberSortingDeck(seed: seed, tier: tier);
          final run = NumberSortingRun(deck);
          expect(deck.boards.length, tier.rounds);
          for (final board in deck.boards) {
            expect(board, hasLength(tier.cards));
            final labels = board.map((value) => value.label('.')).toList();
            expect(labels.toSet(), hasLength(tier.cards));
            final parsed = labels.map(_parse).toList();
            expect(parsed, board.map((value) => value.exact));
            expect(
              parsed.toSet(),
              hasLength(
                tier.cards - (tier == NumberSortingTier.starter ? 0 : 1),
              ),
            );
            notations.addAll(board.map((value) => value.notation));
            var independentlyInverted = 0;
            for (var left = 0; left < parsed.length - 1; left++) {
              for (var right = left + 1; right < parsed.length; right++) {
                if (_compare(parsed[left], parsed[right]) > 0) {
                  independentlyInverted++;
                }
              }
            }
            expect(independentlyInverted, greaterThan(0));
            expect(run.inversions, independentlyInverted);
            final expected = List.generate(board.length, (index) => index)
              ..sort((a, b) => _compare(parsed[a], parsed[b]));
            for (final (to, id) in expected.indexed) {
              final from = run.order.indexOf(id);
              if (from != to) {
                expect(
                  run.apply(NumberSortingRun.moveAction(from, to)),
                  isTrue,
                );
              }
            }
            expect(run.apply(NumberSortingRun.checkAction), isTrue);
            expect(run.correct, isTrue);
            if (!run.complete) {
              expect(run.apply(NumberSortingRun.advanceAction), isTrue);
            }
          }
          expect(run.points, 100);
        }
      }
      expect(notations, SortedNotation.values.toSet());
    },
  );

  test(
    'either order of equivalent cards grades correctly and review freezes moves',
    () {
      final run = NumberSortingRun(const NumberSortingDeck.practice());
      expect(run.apply('!'), isFalse);
      expect(run.apply(NumberSortingRun.moveAction(0, 0)), isFalse);
      expect(run.apply(NumberSortingRun.moveAction(0, 7)), isFalse);
      expect(run.apply(NumberSortingRun.moveAction(2, 0)), isTrue);
      expect(run.apply(NumberSortingRun.moveAction(4, 1)), isTrue);
      expect(run.apply(NumberSortingRun.moveAction(4, 2)), isTrue);
      expect(run.apply(NumberSortingRun.moveAction(4, 3)), isTrue);
      expect(run.order, [2, 4, 3, 1, 0]);
      expect(run.apply(NumberSortingRun.checkAction), isTrue);
      expect(run.correct, isTrue);
      expect(run.apply(NumberSortingRun.moveAction(2, 3)), isFalse);
      expect(run.apply(NumberSortingRun.advanceAction), isFalse);
      expect(run.points, 100);
      final other = NumberSortingRun(const NumberSortingDeck.practice());
      for (final (from, to) in [(2, 0), (4, 1), (3, 2), (4, 3)]) {
        expect(other.apply(NumberSortingRun.moveAction(from, to)), isTrue);
      }
      expect(other.order, [2, 4, 1, 3, 0]);
      expect(other.apply(NumberSortingRun.checkAction), isTrue);
      expect(other.correct, isTrue);
    },
  );
}

ExactFraction _parse(String label) {
  final normalized = label.replaceFirst('−', '-');
  if (normalized.contains('/')) {
    final parts = normalized.split('/');
    return ExactFraction(int.parse(parts[0]), int.parse(parts[1]));
  }
  if (normalized.contains('.')) {
    final places = normalized.length - normalized.indexOf('.') - 1;
    final denominator = List.filled(
      places,
      10,
    ).fold(1, (product, value) => product * value);
    return ExactFraction(
      int.parse(normalized.replaceFirst('.', '')),
      denominator,
    );
  }
  return ExactFraction(int.parse(normalized));
}

int _compare(ExactFraction a, ExactFraction b) =>
    (a.numerator * b.denominator).compareTo(b.numerator * a.denominator);
