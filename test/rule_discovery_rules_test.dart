import 'package:cognivia/games/logic/rule_discovery_rules.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('3,000 decks expose one valid hypothesis and balanced unseen items', () {
    for (final tier in RuleDiscoveryTier.values) {
      final hypotheses = RuleDiscoveryDeck.hypotheses(tier);
      final signatures = [
        for (final rule in hypotheses)
          Iterable.generate(
            1 << tier.traits,
          ).map((profile) => _independent(rule, profile) ? 1 : 0).join(),
      ];
      expect(signatures.toSet(), hasLength(hypotheses.length));
      final expected = switch (tier) {
        RuleDiscoveryTier.starter => 6,
        RuleDiscoveryTier.standard => 80,
        RuleDiscoveryTier.advanced => 310,
      };
      expect(hypotheses, hasLength(expected));
      for (var seed = 1; seed <= 1000; seed++) {
        final deck = RuleDiscoveryDeck(seed: seed, tier: tier);
        expect(deck.puzzles, hasLength(tier.rounds));
        expect(
          deck.puzzles.map((item) => item.answer.relation).toSet(),
          tier.relations.toSet(),
        );
        expect(
          deck.puzzles.map((item) => item.answer).toSet(),
          hasLength(tier.rounds),
        );
        for (final puzzle in deck.puzzles) {
          final answer = puzzle.answer;
          final examples = puzzle.examples.map((example) => example.profile);
          expect(examples.toSet(), hasLength(puzzle.examples.length));
          expect(puzzle.examples.map((example) => example.fits).toSet(), {
            false,
            true,
          });
          final tests = puzzle.profiles;
          expect(tests.toSet(), hasLength(tier.probes));
          expect(tests.toSet().intersection(examples.toSet()), isEmpty);
          expect(
            tests.where((test) => _independent(answer, test)),
            hasLength(tier.probes ~/ 2),
          );
          expect(
            hypotheses.where(
              (rule) => puzzle.examples.every(
                (entry) => _independent(rule, entry.profile) == entry.fits,
              ),
            ),
            [answer],
          );
        }
      }
    }
  });

  test(
    'explicit classification enables review and scores each unseen item',
    () {
      final run = RuleDiscoveryRun(RuleDiscoveryDeck.practice());
      expect(run.apply('+'), isFalse);
      expect(run.apply('4'), isFalse);
      expect(run.apply('0'), isTrue);
      expect(run.apply('1'), isTrue);
      expect(run.response(0), isTrue);
      expect(run.apply('3'), isTrue);
      expect(run.apply('+'), isTrue);
      expect(run.complete, isTrue);
      expect(run.matches, 1);
      expect(run.points, 50);
    },
  );
}

bool _independent(DiscoveryRule rule, int profile) {
  var completed = 0;
  for (final (index, term) in rule.terms.indexed) {
    final trait = (profile ~/ (1 << term.trait.index)) % 2 == 1;
    if (trait == term.choice) completed += 1 << index;
  }
  return switch (rule.relation) {
    DiscoveryRelation.one => completed == 1,
    DiscoveryRelation.both => completed == 3,
    DiscoveryRelation.either => const {1, 2, 3}.contains(completed),
    DiscoveryRelation.exactlyOne => const {1, 2}.contains(completed),
    DiscoveryRelation.majority => const {3, 5, 6, 7}.contains(completed),
  };
}
