import '../framework/choice_run.dart';
import '../framework/seeded_random.dart';

enum SwitchingRule { parity, magnitude }

enum SwitchingTier {
  starter(10, 4),
  standard(14, 8),
  advanced(18, 13);

  const SwitchingTier(this.rounds, this.switches);
  final int rounds;
  final int switches;
}

final class SwitchingQuestion implements ChoiceQuestion {
  const SwitchingQuestion(this.rule, this.number, this.switched);

  final SwitchingRule rule;
  final int number;
  final bool switched;

  @override
  int get answerIndex => switch (rule) {
    SwitchingRule.parity => number.isOdd ? 1 : 0,
    SwitchingRule.magnitude => number > 10 ? 1 : 0,
  };

  @override
  int get optionCount => 2;

  @override
  bool operator ==(Object other) =>
      other is SwitchingQuestion &&
      (other.rule, other.number, other.switched) == (rule, number, switched);

  @override
  int get hashCode => Object.hash(rule, number, switched);
}

final class SwitchingDeck {
  SwitchingDeck({required int seed, required SwitchingTier tier})
    : puzzles = _generate(seed, tier);

  const SwitchingDeck.practice()
    : puzzles = const [
        SwitchingQuestion(SwitchingRule.parity, 13, false),
        SwitchingQuestion(SwitchingRule.magnitude, 8, true),
      ];

  static const gameId = 'MUL09';
  static const generatorVersion = 1;
  static const maxSeed = SeededRandom.maxSeed;

  final List<SwitchingQuestion> puzzles;

  static const _values = [
    1,
    2,
    3,
    4,
    5,
    6,
    7,
    8,
    9,
    11,
    12,
    13,
    14,
    15,
    16,
    17,
    18,
    19,
  ];

  static List<SwitchingQuestion> _generate(int seed, SwitchingTier tier) {
    if (seed < 1 || seed > maxSeed) throw ArgumentError.value(seed, 'seed');
    final random = SeededRandom(seed);
    final values = [..._values];
    random.shuffle(values);
    final order = [for (var round = 1; round < tier.rounds; round++) round];
    random.shuffle(order);
    final switchAt = order.take(tier.switches).toSet();
    var rule = SwitchingRule.values[random.next(2)];
    final puzzles = <SwitchingQuestion>[];
    for (var round = 0; round < tier.rounds; round++) {
      final switching = switchAt.contains(round);
      if (switching) rule = SwitchingRule.values[1 - rule.index];
      puzzles.add(SwitchingQuestion(rule, values[round], switching));
    }
    return List.unmodifiable(puzzles);
  }
}

final class SwitchingRun extends ChoiceRun<SwitchingQuestion> {
  SwitchingRun(this.deck) : super(deck.puzzles);

  final SwitchingDeck deck;
  static const scoreVersion = 1;
  static const advanceAction = ChoiceRun.advanceAction;

  int _switchCorrect = 0;
  int get switchCorrect => _switchCorrect;
  int get repeatCorrect => totalCorrect - switchCorrect;
  int get switchTotal =>
      deck.puzzles.where((question) => question.switched).length;
  int get repeatTotal => roundCount - switchTotal;

  @override
  bool answer(int choice) {
    if (!super.answer(choice)) return false;
    if (correct && puzzle.switched) _switchCorrect++;
    return true;
  }
}
