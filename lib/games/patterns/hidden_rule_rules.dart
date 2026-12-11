import '../framework/choice_run.dart';
import '../framework/seeded_random.dart';
import '../speed/flash_compare_rules.dart' show FlashAttribute, FlashCard;
import '../speed/color_rush_rules.dart' show RushCategory;

export '../speed/flash_compare_rules.dart' show FlashAttribute, FlashCard;
export '../speed/color_rush_rules.dart' show RushCategory;

enum HiddenRuleTier {
  starter(rounds: 8, grammar: RuleGrammar.single, evidence: 3, choices: 3),
  standard(rounds: 10, grammar: RuleGrammar.both, evidence: 3, choices: 4),
  advanced(rounds: 12, grammar: RuleGrammar.either, evidence: 4, choices: 4);

  const HiddenRuleTier({
    required this.rounds,
    required this.grammar,
    required this.evidence,
    required this.choices,
  });

  final int rounds;
  final RuleGrammar grammar;

  /// Cards shown that follow the rule, and the same number that break it.
  final int evidence;
  final int choices;
}

/// Rules allowed in a tier: one feature, then also two features joined by
/// "and", then also two features joined by "or".
enum RuleGrammar { single, both, either }

/// One feature of a card, such as "blue" or "two copies".
typedef Feature = (FlashAttribute, int);

bool has(FlashCard card, Feature feature) => switch (feature.$1) {
  FlashAttribute.shape => card.shape.index == feature.$2,
  FlashAttribute.colour => card.colour.index == feature.$2,
  FlashAttribute.count => card.count == feature.$2,
};

final class CardRule {
  const CardRule(this.features, {this.any = false});

  final List<Feature> features;

  /// Whether one feature is enough, instead of all of them.
  final bool any;

  bool holds(FlashCard card) => any
      ? features.any((f) => has(card, f))
      : features.every((f) => has(card, f));
}

final _features = <Feature>[
  for (var i = 0; i < 4; i++) (FlashAttribute.shape, i),
  for (var i = 0; i < 4; i++) (FlashAttribute.colour, i),
  for (var n = 1; n <= FlashCard.maxCount; n++) (FlashAttribute.count, n),
];

/// Every rule in the grammar, from simplest to most complex.
List<CardRule> grammarRules(RuleGrammar grammar) => [
  for (final f in _features) CardRule([f]),
  if (grammar != RuleGrammar.single)
    for (var i = 0; i < _features.length; i++)
      for (var j = i + 1; j < _features.length; j++)
        if (_features[i].$1 != _features[j].$1)
          CardRule([_features[i], _features[j]]),
  if (grammar == RuleGrammar.either)
    for (var i = 0; i < _features.length; i++)
      for (var j = i + 1; j < _features.length; j++)
        CardRule([_features[i], _features[j]], any: true),
];

final _deck = [
  for (final shape in RushCategory.values)
    for (final colour in RushCategory.values)
      for (var count = 1; count <= FlashCard.maxCount; count++)
        FlashCard(shape, colour, count),
];

final class HiddenRulePuzzle implements ChoiceQuestion {
  HiddenRulePuzzle(
    this.rule,
    Iterable<FlashCard> follow,
    Iterable<FlashCard> breaks,
    Iterable<FlashCard> choices,
  ) : follow = List.unmodifiable(follow),
      breaks = List.unmodifiable(breaks),
      choices = List.unmodifiable(choices);

  final CardRule rule;
  final List<FlashCard> follow;
  final List<FlashCard> breaks;
  final List<FlashCard> choices;

  @override
  int get answerIndex => choices.indexWhere(rule.holds);
  @override
  int get optionCount => choices.length;
}

final class HiddenRuleDeck {
  HiddenRuleDeck({required int seed, required HiddenRuleTier tier})
    : puzzles = _generate(seed, tier);

  HiddenRuleDeck.practice() : puzzles = List.unmodifiable([_practice()]);

  static const gameId = 'PAT12';
  static const generatorVersion = 1;
  static const maxSeed = SeededRandom.maxSeed;

  final List<HiddenRulePuzzle> puzzles;

  static HiddenRulePuzzle _practice() {
    const amber = RushCategory.amberCircle;
    const green = RushCategory.greenTriangle;
    const blue = RushCategory.blueSquare;
    const rose = RushCategory.roseDiamond;
    return HiddenRulePuzzle(
      const CardRule([(FlashAttribute.colour, 0)]),
      const [
        FlashCard(amber, amber, 1),
        FlashCard(blue, amber, 2),
        FlashCard(rose, amber, 3),
      ],
      const [
        FlashCard(amber, green, 1),
        FlashCard(blue, blue, 2),
        FlashCard(rose, rose, 3),
      ],
      const [
        FlashCard(green, amber, 2),
        FlashCard(amber, rose, 2),
        FlashCard(green, blue, 1),
      ],
    );
  }

  static List<HiddenRulePuzzle> _generate(int seed, HiddenRuleTier tier) {
    if (seed < 1 || seed > maxSeed) throw ArgumentError.value(seed, 'seed');
    final random = SeededRandom(seed);
    final rules = grammarRules(tier.grammar);
    // Each tier asks for rules of its own new kind.
    final hard = [
      for (final rule in rules)
        if (switch (tier.grammar) {
          RuleGrammar.single => true,
          RuleGrammar.both => !rule.any && rule.features.length == 2,
          RuleGrammar.either => rule.any,
        })
          rule,
    ];
    return List.unmodifiable([
      for (var round = 0; round < tier.rounds; round++)
        _build(random, tier, rules, hard),
    ]);
  }

  static HiddenRulePuzzle _build(
    SeededRandom random,
    HiddenRuleTier tier,
    List<CardRule> rules,
    List<CardRule> hard,
  ) {
    while (true) {
      final rule = hard[random.next(hard.length)];
      final yes = [
        for (final c in _deck)
          if (rule.holds(c)) c,
      ];
      final no = [
        for (final c in _deck)
          if (!rule.holds(c)) c,
      ];
      random.shuffle(yes);
      random.shuffle(no);
      if (yes.length < tier.evidence + 1) continue;
      final follow = yes.take(tier.evidence).toList();
      final breaks = no.take(tier.evidence).toList();
      final answer = yes[tier.evidence];
      final wrong = no.skip(tier.evidence).take(tier.choices - 1).toList();
      final choices = [answer, ...wrong];
      random.shuffle(choices);
      // Reject ambiguity: every rule that explains the evidence must classify
      // every choice the same way as the hidden rule.
      final consistent = [
        for (final candidate in rules)
          if (follow.every(candidate.holds) && !breaks.any(candidate.holds))
            candidate,
      ];
      final settled = choices.every(
        (card) => consistent.every((c) => c.holds(card) == rule.holds(card)),
      );
      if (settled) return HiddenRulePuzzle(rule, follow, breaks, choices);
    }
  }
}

final class HiddenRuleRun extends ChoiceRun<HiddenRulePuzzle> {
  HiddenRuleRun(this.deck) : super(deck.puzzles);

  static const scoreVersion = 1;
  static const advanceAction = ChoiceRun.advanceAction;
  static String answerAction(int index) => index.toRadixString(20);

  final HiddenRuleDeck deck;
}
