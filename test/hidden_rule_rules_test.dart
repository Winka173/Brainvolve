import 'package:cognivia/games/patterns/hidden_rule_rules.dart';
import 'package:flutter_test/flutter_test.dart';

/// A card as three feature labels, so rules are tested as label predicates.
Set<String> labels(FlashCard c) => {
  's${c.shape.index}',
  'c${c.colour.index}',
  'n${c.count}',
};

/// Every rule in the grammar written independently as sets of labels.
List<(Set<String>, bool)> grammar(RuleGrammar g) {
  final all = [
    for (var i = 0; i < 4; i++) 's$i',
    for (var i = 0; i < 4; i++) 'c$i',
    for (var n = 1; n <= 3; n++) 'n$n',
  ];
  return [
    for (final f in all) ({f}, false),
    if (g != RuleGrammar.single)
      for (final a in all)
        for (final b in all)
          if (a.compareTo(b) < 0 && a[0] != b[0]) ({a, b}, false),
    if (g == RuleGrammar.either)
      for (final a in all)
        for (final b in all)
          if (a.compareTo(b) < 0) ({a, b}, true),
  ];
}

bool holds((Set<String>, bool) rule, FlashCard card) => rule.$2
    ? rule.$1.any(labels(card).contains)
    : rule.$1.every(labels(card).contains);

void main() {
  test(
    '3,000 seeded decks settle every choice under every consistent rule',
    () {
      for (final tier in HiddenRuleTier.values) {
        final rules = grammar(tier.grammar);
        for (var seed = 1; seed <= 1000; seed++) {
          final deck = HiddenRuleDeck(seed: seed * 277, tier: tier);
          final repeat = HiddenRuleDeck(seed: seed * 277, tier: tier);
          expect(deck.puzzles, hasLength(tier.rounds));
          for (final (index, puzzle) in deck.puzzles.indexed) {
            expect(puzzle.choices, repeat.puzzles[index].choices);
            expect(puzzle.follow, hasLength(tier.evidence));
            expect(puzzle.breaks, hasLength(tier.evidence));
            final shown = {
              ...puzzle.follow,
              ...puzzle.breaks,
              ...puzzle.choices,
            };
            expect(shown, hasLength(2 * tier.evidence + tier.choices));
            final consistent = [
              for (final rule in rules)
                if (puzzle.follow.every((c) => holds(rule, c)) &&
                    !puzzle.breaks.any((c) => holds(rule, c)))
                  rule,
            ];
            expect(consistent, isNotEmpty);
            final fitting = [
              for (final (i, card) in puzzle.choices.indexed)
                if (consistent.every((rule) => holds(rule, card))) i,
            ];
            final rejected = [
              for (final (i, card) in puzzle.choices.indexed)
                if (consistent.every((rule) => !holds(rule, card))) i,
            ];
            expect(fitting, [puzzle.answerIndex]);
            expect(rejected, hasLength(tier.choices - 1));
          }
        }
      }
    },
  );

  test('the practice rule is amber colour', () {
    final run = HiddenRuleRun(HiddenRuleDeck.practice());
    expect(run.puzzle.answerIndex, 0);
    expect(run.apply(HiddenRuleRun.answerAction(0)), isTrue);
    expect(run.correct, isTrue);
  });
}
