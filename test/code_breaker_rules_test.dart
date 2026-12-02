import 'package:cognivia/games/logic/code_breaker_rules.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test(
    'opening clues admit the secret and a bounded number of legal candidates',
    () {
      for (final tier in CodeBreakerTier.values) {
        for (var seed = 1; seed <= 1000; seed++) {
          final puzzle = CodeBreakerDeck(seed: seed, tier: tier).puzzle;
          final legal = CodeBreakerPuzzle.legalCodes(tier);
          expect(legal, contains(puzzle.secret));
          expect(puzzle.clues, isNotEmpty);
          expect(
            puzzle.clues.map((item) => item.code).toSet(),
            hasLength(puzzle.clues.length),
          );
          for (final clue in puzzle.clues) {
            expect(clue.code, isNot(puzzle.secret));
            expect(clue.feedback, _score(clue.code, puzzle.secret));
            expect(legal, contains(clue.code));
          }
          final compatible = legal
              .where(
                (code) => puzzle.clues.every(
                  (clue) => _score(clue.code, code) == clue.feedback,
                ),
              )
              .toList();
          expect(compatible, contains(puzzle.secret));
          expect(compatible.length, inInclusiveRange(2, tier.attempts));
        }
      }
    },
  );

  test('exact matches leave duplicate symbols available only once', () {
    expect(CodeBreakerPuzzle.compare('abbbb', 'baabc'), (
      exact: 1,
      misplaced: 2,
    ));
    expect(CodeBreakerPuzzle.compare('aaaaa', 'baabc'), (
      exact: 2,
      misplaced: 0,
    ));
    expect(() => CodeBreakerPuzzle.compare('az', 'ab'), throwsArgumentError);
  });

  test(
    'practice rejects duplicate symbols and awards the score only for a legal solution',
    () {
      final run = CodeBreakerRun(const CodeBreakerDeck.practice());
      expect(run.apply('b'), isTrue);
      expect(run.apply('b'), isFalse);
      expect(run.apply('a'), isTrue);
      expect(run.apply(CodeBreakerRun.submitAction), isFalse);
      expect(run.apply('c'), isTrue);
      expect(run.apply(CodeBreakerRun.submitAction), isTrue);
      expect(run.complete, isTrue);
      expect(run.guesses.single.feedback, (exact: 3, misplaced: 0));
      expect(run.points, 100);
    },
  );

  test('exhausting the budget gives zero and no further entries', () {
    final run = CodeBreakerRun(const CodeBreakerDeck.practice());
    final excluded = {
      run.puzzle.secret,
      ...run.puzzle.clues.map((item) => item.code),
    };
    final misses = CodeBreakerPuzzle.legalCodes(
      CodeBreakerTier.starter,
    ).where((code) => !excluded.contains(code)).take(run.puzzle.tier.attempts);
    for (final guess in misses) {
      for (final symbol in guess.split('')) {
        expect(run.apply(symbol), isTrue);
      }
      expect(run.apply(CodeBreakerRun.submitAction), isTrue);
    }
    expect(run.complete, isTrue);
    expect(run.solved, isFalse);
    expect(run.guesses, hasLength(5));
    expect(run.points, 0);
    expect(run.apply('c'), isFalse);
  });
}

CodeFeedback _score(String guess, String secret) {
  var exact = 0;
  final available = <int>[];
  final uncertain = <int>[];
  for (var slot = 0; slot < guess.length; slot++) {
    final left = guess.codeUnitAt(slot);
    final right = secret.codeUnitAt(slot);
    if (left == right) {
      exact++;
    } else {
      available.add(right);
      uncertain.add(left);
    }
  }
  var misplaced = 0;
  for (final symbol in uncertain) {
    if (available.remove(symbol)) misplaced++;
  }
  return (exact: exact, misplaced: misplaced);
}
