import '../framework/choice_run.dart';
import '../framework/seeded_random.dart';

enum SubtractionTier {
  starter(magnitude: 9, rounds: 8, negativeQuestions: 0, borrowQuestions: 0),
  standard(magnitude: 99, rounds: 10, negativeQuestions: 2, borrowQuestions: 5),
  advanced(
    magnitude: 999,
    rounds: 12,
    negativeQuestions: 4,
    borrowQuestions: 8,
  );

  const SubtractionTier({
    required this.magnitude,
    required this.rounds,
    required this.negativeQuestions,
    required this.borrowQuestions,
  });

  final int magnitude;
  final int rounds;
  final int negativeQuestions;
  final int borrowQuestions;
}

final class SubtractionQuestion implements ChoiceQuestion {
  const SubtractionQuestion._(
    this.left,
    this.right,
    this.borrows,
    this.choices,
    this.answerIndex,
  );

  static const practice = SubtractionQuestion._(42, 17, 1, [35, 25, 29, 31], 1);

  final int left;
  final int right;
  final int borrows;
  final List<int> choices;
  @override
  final int answerIndex;

  int get answer => left - right;
  @override
  int get optionCount => choices.length;

  @override
  String toString() => '$left − $right';
}

final class SubtractionDeck {
  SubtractionDeck({required int seed, required SubtractionTier tier})
    : puzzles = _generate(seed, tier);

  const SubtractionDeck.practice()
    : puzzles = const [SubtractionQuestion.practice];

  static const gameId = 'MAT02';
  static const generatorVersion = 1;
  static const maxSeed = SeededRandom.maxSeed;

  final List<SubtractionQuestion> puzzles;

  static List<SubtractionQuestion> _generate(int seed, SubtractionTier tier) {
    if (seed < 1 || seed > maxSeed) throw ArgumentError.value(seed, 'seed');
    final random = SeededRandom(seed);
    final signed = List.generate(
      tier.rounds,
      (index) => index < tier.negativeQuestions,
    );
    final borrowed = List.generate(
      tier.rounds,
      (index) => index < tier.borrowQuestions,
    );
    random.shuffle(signed);
    random.shuffle(borrowed);
    final used = <(int, int)>{};
    return List.unmodifiable([
      for (var round = 0; round < tier.rounds; round++)
        _build(random, tier, signed[round], borrowed[round], used),
    ]);
  }

  static SubtractionQuestion _build(
    SeededRandom random,
    SubtractionTier tier,
    bool negative,
    bool needsBorrow,
    Set<(int, int)> used,
  ) {
    final maximum = tier.magnitude;
    final minimum = tier == SubtractionTier.starter ? 1 : (maximum + 1) ~/ 10;
    final leadStart = random.next(maximum - minimum + 1);
    for (var offset = 0; offset <= maximum - minimum; offset++) {
      final larger = minimum + (leadStart + offset) % (maximum - minimum + 1);
      final smallStart = random.next(larger);
      for (var attempt = 0; attempt < larger; attempt++) {
        final smaller = (smallStart + attempt) % larger;
        final borrows = _countBorrows(larger, smaller);
        if ((borrows > 0) != needsBorrow) continue;
        final left = negative ? smaller : larger;
        final right = negative ? larger : smaller;
        if (!used.add((left, right))) continue;
        final answer = left - right;
        final distractors =
            {
                  -answer,
                  answer + 1,
                  answer - 1,
                  answer + 10,
                  answer - 10,
                  left + right,
                }
                .where(
                  (value) =>
                      value != answer &&
                      (tier != SubtractionTier.starter || value >= 0),
                )
                .toList();
        random.shuffle(distractors);
        final choices = [answer, ...distractors.take(3)];
        random.shuffle(choices);
        return SubtractionQuestion._(
          left,
          right,
          borrows,
          List.unmodifiable(choices),
          choices.indexOf(answer),
        );
      }
    }
    throw StateError('Subtraction profile exhausted.');
  }

  static int _countBorrows(int larger, int smaller) {
    var incoming = 0;
    var count = 0;
    for (; larger != 0; larger ~/= 10, smaller ~/= 10) {
      incoming = larger % 10 - incoming < smaller % 10 ? 1 : 0;
      count += incoming;
    }
    return count;
  }
}

final class SubtractionRun extends ChoiceRun<SubtractionQuestion> {
  SubtractionRun(this.deck) : super(deck.puzzles);

  final SubtractionDeck deck;
  static const scoreVersion = 1;
  static const advanceAction = ChoiceRun.advanceAction;
}
