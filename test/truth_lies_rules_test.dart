import 'package:cognivia/games/logic/truth_lies_rules.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('3,000 decks have a unique solution under independent truth tables', () {
    for (final tier in TruthLiesTier.values) {
      final solutions = <int>{};
      for (var seed = 1; seed <= 1000; seed++) {
        final deck = TruthLiesDeck(seed: seed, tier: tier);
        final repeat = TruthLiesDeck(seed: seed, tier: tier);
        expect(deck.puzzles, hasLength(tier.rounds));
        for (final (index, puzzle) in deck.puzzles.indexed) {
          expect(puzzle.speakerCount, tier.speakers);
          final masks = [
            for (var mask = 0; mask < 1 << puzzle.speakerCount; mask++)
              if (_consistent(puzzle, mask)) mask,
          ];
          expect(masks, [puzzle.solution]);
          solutions.add(puzzle.solution);
          expect(puzzle.solution, repeat.puzzles[index].solution);
          expect(
            puzzle.clauses.map(
              (clause) => (clause.kind, clause.first, clause.second),
            ),
            repeat.puzzles[index].clauses.map(
              (clause) => (clause.kind, clause.first, clause.second),
            ),
          );
          expect(
            puzzle.clauses.where((clause) => clause.second != null).length,
            greaterThanOrEqualTo(tier.minimumBinary),
          );
          if (tier == TruthLiesTier.advanced) {
            expect(
              puzzle.clauses.any(
                (clause) => clause.kind == TruthClauseKind.implication,
              ),
              isTrue,
            );
          }
          for (final (speaker, clause) in puzzle.clauses.indexed) {
            expect(clause.first, isNot(speaker));
            expect(clause.second, isNot(speaker));
            expect(clause.second, isNot(clause.first));
          }
        }
      }
      expect(solutions.length, greaterThan(4));
    }
  });

  test('only full labels receive a review, with a grade per speaker', () {
    final run = TruthLiesRun(const TruthLiesDeck.practice());
    expect(run.apply(TruthLiesRun.gradeAction), isFalse);
    expect(run.apply(TruthLiesRun.label(0, true)), isTrue);
    expect(run.apply(TruthLiesRun.label(0, true)), isFalse);
    expect(run.apply(TruthLiesRun.label(1, false)), isTrue);
    expect(run.apply(TruthLiesRun.label(2, true)), isTrue);
    expect(run.apply(TruthLiesRun.gradeAction), isTrue);
    expect(run.complete, isTrue);
    expect(run.roundHits, 2);
    expect(run.points, 67);
  });
}

bool _consistent(TruthPuzzle puzzle, int mask) {
  final roles = List.generate(
    puzzle.speakerCount,
    (speaker) => (mask ~/ (1 << speaker)).isOdd,
  );
  for (final (speaker, clause) in puzzle.clauses.indexed) {
    final first = roles[clause.first] ? 1 : 0;
    final other = clause.second;
    final second = (other != null && roles[other]) ? 1 : 0;
    final reported = switch (clause.kind) {
      TruthClauseKind.truthful => first == 1,
      TruthClauseKind.liar => first == 0,
      TruthClauseKind.both => first + second == 2,
      TruthClauseKind.either => first + second >= 1,
      TruthClauseKind.exactlyOne => first + second == 1,
      TruthClauseKind.neither => first + second == 0,
      TruthClauseKind.implication => first <= second,
    };
    if (reported != roles[speaker]) return false;
  }
  return true;
}
