import 'package:cognivia/games/patterns/sequence_evolution_rules.dart';
import 'package:flutter_test/flutter_test.dart';

/// Predicts the next step only from the three shown steps.
String predict(SequenceEvolutionPuzzle p) {
  final steps = p.shown;
  final next = <String>[];
  for (final symbol in steps.first.map((m) => m.symbol)) {
    final track = [
      for (final s in steps) s.firstWhere((m) => m.symbol == symbol),
    ];
    final move = (track[1].slot - track[0].slot) % p.slots;
    expect((track[2].slot - track[1].slot) % p.slots, move);
    final colours = [for (final m in track) m.colour];
    // A cycle of one or two colours, shown at least once fully.
    expect(colours[2], colours[0]);
    final colour = colours[1];
    next.add(
      '${symbol.index}@${(track[2].slot + move) % p.slots}:${colour.index}',
    );
  }
  return (next..sort()).join(' ');
}

void main() {
  test('3,000 seeded decks are determined by the three shown steps', () {
    for (final tier in SequenceEvolutionTier.values) {
      var alternating = 0;
      for (var seed = 1; seed <= 1000; seed++) {
        final deck = SequenceEvolutionDeck(seed: seed * 269, tier: tier);
        final repeat = SequenceEvolutionDeck(seed: seed * 269, tier: tier);
        expect(deck.puzzles, hasLength(tier.rounds));
        for (final (index, puzzle) in deck.puzzles.indexed) {
          expect(
            stateKey(puzzle.answer),
            stateKey(repeat.puzzles[index].answer),
          );
          expect(puzzle.rules, hasLength(tier.markers));
          for (final rule in puzzle.rules) {
            final move = rule.step <= tier.slots ~/ 2
                ? rule.step
                : tier.slots - rule.step;
            expect(move, inInclusiveRange(1, tier.maxStep));
            if (rule.colours.length == 2) alternating++;
          }
          for (final state in [...puzzle.shown, puzzle.answer]) {
            expect(state.map((m) => m.slot).toSet(), hasLength(tier.markers));
          }
          final want = predict(puzzle);
          final matching = [
            for (final (i, choice) in puzzle.choices.indexed)
              if (stateKey(choice) == want) i,
          ];
          expect(matching, [puzzle.answerIndex]);
          expect(puzzle.choices.map(stateKey).toSet(), hasLength(tier.choices));
        }
      }
      expect(alternating > 0, tier.recolour);
    }
  });

  test('the practice marker moves one slot each step', () {
    final run = SequenceEvolutionRun(SequenceEvolutionDeck.practice());
    expect(run.puzzle.answer.single.slot, 3);
    expect(run.puzzle.answerIndex, 0);
  });
}
