import '../framework/choice_run.dart';
import '../framework/seeded_random.dart';
import '../memory/memory_matrix_rules.dart';

enum FocusShiftRule { shape, texture, quantity, frame }

enum FocusShiftTier {
  starter(8, 2, 6, 3),
  standard(10, 3, 8, 6),
  advanced(14, 4, 10, 10);

  const FocusShiftTier(this.rounds, this.rules, this.cards, this.switches);

  final int rounds;
  final int rules;
  final int cards;
  final int switches;
}

typedef FocusShiftCard = ({
  MatrixShape shape,
  MatrixTexture texture,
  int quantity,
  int frame,
});
typedef FocusCriterion = ({FocusShiftRule rule, int value});

final class FocusShiftTrial implements ChoiceQuestion {
  FocusShiftTrial(this.current, this.old, Iterable<FocusShiftCard> cards)
    : cards = List.unmodifiable(cards);

  final FocusCriterion current;
  final FocusCriterion? old;
  final List<FocusShiftCard> cards;

  bool get switched => old != null && old!.rule != current.rule;

  @override
  int get optionCount => cards.length;
  @override
  int get answerIndex => cards.indexWhere((card) => matches(card, current));

  static bool matches(FocusShiftCard card, FocusCriterion criterion) =>
      value(card, criterion.rule) == criterion.value;

  static int value(FocusShiftCard card, FocusShiftRule rule) => switch (rule) {
    FocusShiftRule.shape => card.shape.index,
    FocusShiftRule.texture => card.texture.index,
    FocusShiftRule.quantity => card.quantity,
    FocusShiftRule.frame => card.frame,
  };
}

final class FocusShiftDeck {
  FocusShiftDeck({required int seed, required FocusShiftTier tier})
    : trials = _generate(seed, tier);

  FocusShiftDeck.practice() : trials = _practice;

  static const gameId = 'ATT07';
  static const generatorVersion = 1;
  static const maxSeed = SeededRandom.maxSeed;

  final List<FocusShiftTrial> trials;

  static final _allCards = [
    for (final shape in MatrixShape.values)
      for (final texture in MatrixTexture.values)
        for (var count = 1; count <= 3; count++)
          for (var frame = 1; frame <= 2; frame++)
            (shape: shape, texture: texture, quantity: count, frame: frame),
  ];
  static final _practice = List<FocusShiftTrial>.unmodifiable([
    FocusShiftTrial(
      (rule: FocusShiftRule.shape, value: MatrixShape.square.index),
      null,
      const [
        (
          shape: MatrixShape.circle,
          texture: MatrixTexture.dots,
          quantity: 2,
          frame: 1,
        ),
        (
          shape: MatrixShape.square,
          texture: MatrixTexture.outline,
          quantity: 1,
          frame: 2,
        ),
        (
          shape: MatrixShape.diamond,
          texture: MatrixTexture.stripes,
          quantity: 2,
          frame: 1,
        ),
      ],
    ),
    FocusShiftTrial(
      (rule: FocusShiftRule.texture, value: MatrixTexture.stripes.index),
      (rule: FocusShiftRule.shape, value: MatrixShape.square.index),
      const [
        (
          shape: MatrixShape.triangle,
          texture: MatrixTexture.stripes,
          quantity: 2,
          frame: 1,
        ),
        (
          shape: MatrixShape.circle,
          texture: MatrixTexture.dots,
          quantity: 2,
          frame: 2,
        ),
        (
          shape: MatrixShape.square,
          texture: MatrixTexture.outline,
          quantity: 1,
          frame: 2,
        ),
      ],
    ),
  ]);

  static List<FocusShiftTrial> _generate(int seed, FocusShiftTier tier) {
    RangeError.checkValueInInterval(seed, 1, maxSeed, 'seed');
    final random = SeededRandom(seed);
    final available = FocusShiftRule.values.take(tier.rules).toList();
    random.shuffle(available);
    final turns = List.generate(tier.rounds - 1, (index) => index + 1);
    random.shuffle(turns);
    final switchAt = turns.take(tier.switches).toSet();
    var ruleIndex = 0;
    FocusCriterion? previous;
    final trials = <FocusShiftTrial>[];
    for (var round = 0; round < tier.rounds; round++) {
      if (switchAt.contains(round)) {
        ruleIndex = ruleIndex < tier.rules - 1 ? ruleIndex + 1 : 0;
      }
      final rule = available[ruleIndex];
      final reference = _allCards[random.next(_allCards.length)];
      final cue = (rule: rule, value: FocusShiftTrial.value(reference, rule));
      final old = previous;
      final oldCriterion = old?.rule == rule ? null : old;
      final eligible = _allCards.where(
        (card) =>
            oldCriterion == null ||
            !FocusShiftTrial.matches(card, oldCriterion),
      );
      final correct = eligible
          .where((card) => FocusShiftTrial.matches(card, cue))
          .toList();
      final wrong = eligible
          .where((card) => !FocusShiftTrial.matches(card, cue))
          .toList();
      random.shuffle(wrong);
      final cards = [
        correct[random.next(correct.length)],
        ...wrong.take(tier.cards - (oldCriterion == null ? 1 : 2)),
      ];
      if (oldCriterion != null) {
        final lures = _allCards
            .where(
              (card) =>
                  FocusShiftTrial.matches(card, oldCriterion) &&
                  !FocusShiftTrial.matches(card, cue),
            )
            .toList();
        cards.add(lures[random.next(lures.length)]);
      }
      random.shuffle(cards);
      trials.add(FocusShiftTrial(cue, old, cards));
      previous = cue;
    }
    return List.unmodifiable(trials);
  }
}

final class FocusShiftRun extends ChoiceRun<FocusShiftTrial> {
  FocusShiftRun(FocusShiftDeck deck) : super(deck.trials);

  static const scoreVersion = 1;
  static const advanceAction = ChoiceRun.advanceAction;

  var _switchedTotal = 0;
  var _switchedCorrect = 0;
  var _steadyTotal = 0;
  var _steadyCorrect = 0;

  int get switchedTotal => _switchedTotal;
  int get switchedCorrect => _switchedCorrect;
  int get steadyTotal => _steadyTotal;
  int get steadyCorrect => _steadyCorrect;

  @override
  bool answer(int choice) {
    if (!super.answer(choice)) return false;
    if (puzzle.switched) {
      _switchedTotal++;
      if (correct) _switchedCorrect++;
    } else {
      _steadyTotal++;
      if (correct) _steadyCorrect++;
    }
    return true;
  }
}
