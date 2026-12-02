import 'package:cognivia/games/memory/card_match_rules.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('3,000 decks have exactly two neighbors for every chosen symbol', () {
    for (final tier in CardMatchTier.values) {
      for (var seed = 1; seed <= 1000; seed++) {
        final first = CardMatchDeck(seed: seed, tier: tier);
        final replay = CardMatchDeck(seed: seed, tier: tier);
        expect(first.cards, replay.cards);
        expect(first.cards.length, 2 * tier.pairs);
        expect(first.cards.length % tier.columns, 0);
        final counts = <CardSymbol, int>{};
        for (final card in first.cards) {
          counts.update(card, (count) => count + 1, ifAbsent: () => 1);
        }
        expect(counts, hasLength(tier.pairs));
        expect(counts.values.every((count) => count == 2), isTrue);
      }
    }
  });

  test('duplicate taps and a third reveal cannot alter a pair', () {
    final run = CardMatchRun(const CardMatchDeck.practice());
    expect(run.flip(0), isTrue);
    expect(run.flip(0), isFalse);
    expect(run.flip(1), isTrue);
    expect(run.matchedLast, isFalse);
    expect(run.flip(2), isFalse);
    expect(run.first, 0);
    expect(run.second, 1);
    expect(run.pairsMatched, 0);
    expect(run.attempts, 1);
    expect(run.continuePlaying(), isTrue);
    expect(run.isRevealed(0), isFalse);
    expect(run.isRevealed(1), isFalse);
    expect(run.continuePlaying(), isFalse);
  });

  test('a missed attempt costs efficiency and solved cards are immutable', () {
    final run = CardMatchRun(const CardMatchDeck.practice());
    expect(run.flip(0), isTrue);
    expect(run.flip(1), isTrue);
    expect(run.continuePlaying(), isTrue);
    expect(run.flip(0), isTrue);
    expect(run.flip(3), isTrue);
    expect(run.matchedLast, isTrue);
    expect(run.continuePlaying(), isTrue);
    expect(run.isMatched(0), isTrue);
    expect(run.flip(0), isFalse);
    expect(run.flip(1), isTrue);
    expect(run.flip(2), isTrue);
    expect(run.complete, isTrue);
    expect(run.points, 67);
    expect(run.pairsMatched, 2);
    expect(run.flip(0), isFalse);
  });
}
