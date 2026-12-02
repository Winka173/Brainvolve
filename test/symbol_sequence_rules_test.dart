import 'package:cognivia/games/logic/symbol_sequence_rules.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test(
    '3,000 decks prove all operator phases and one next symbol independently',
    () {
      for (final tier in SymbolSequenceTier.values) {
        for (var seed = 1; seed <= 1000; seed++) {
          final deck = SymbolSequenceDeck(seed: seed, tier: tier);
          final repeat = SymbolSequenceDeck(seed: seed, tier: tier);
          expect(deck.puzzles, hasLength(tier.rounds));
          for (final (index, puzzle) in deck.puzzles.indexed) {
            final same = repeat.puzzles[index];
            expect(puzzle.shown, same.shown);
            expect(puzzle.options, same.options);
            final inferred = List.generate(
              tier.period,
              (_) => tier.operators.toSet(),
            );
            for (
              var transition = 0;
              transition < puzzle.shown.length - 1;
              transition++
            ) {
              final current = puzzle.shown[transition];
              final next = puzzle.shown[transition + 1];
              inferred[transition % tier.period].removeWhere(
                (operator) => _oracle(current, operator) != next,
              );
            }
            for (final possible in inferred) {
              expect(possible, hasLength(1));
            }
            final nextStep =
                inferred[(puzzle.shown.length - 1) % tier.period].single;
            final next = _oracle(puzzle.shown.last, nextStep);
            expect(puzzle.options, hasLength(tier.choices));
            expect(puzzle.options.toSet(), hasLength(tier.choices));
            expect(
              puzzle.options.where((symbol) => symbol == next),
              hasLength(1),
            );
            expect(puzzle.options[puzzle.answerIndex], next);
            expect(
              puzzle.options.any(
                (other) =>
                    other.shape == next.shape &&
                    other.turns == next.turns &&
                    other.filled != next.filled,
              ),
              isTrue,
            );
          }
        }
      }
    },
  );

  test(
    'practice grades the rotated tile without treating fill as orientation',
    () {
      final run = SymbolSequenceRun(const SymbolSequenceDeck.practice());
      expect(run.apply('2'), isTrue);
      expect(run.complete, isTrue);
      expect(run.points, 0);
      final solved = SymbolSequenceRun(const SymbolSequenceDeck.practice());
      expect(solved.apply('0'), isTrue);
      expect(solved.complete, isTrue);
      expect(solved.points, 100);
    },
  );
}

SymbolForm _oracle(SymbolForm tile, SymbolTransform transform) {
  final cycle = [...SequenceSymbol.values, ...SequenceSymbol.values];
  final orientation = (tile.turns + transform.turns) & 3;
  final fill = transform.invert ? !tile.filled : tile.filled;
  return (
    shape: cycle[tile.shape.index + transform.shift],
    turns: orientation,
    filled: fill,
  );
}
