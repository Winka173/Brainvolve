import 'package:cognivia/games/language/sentence_order_rules.dart';
import 'package:flutter_test/flutter_test.dart';

import 'language_seeds.dart';

void main() {
  test('every accepted order uses the same fragments', () {
    for (final language in sentences.languages) {
      final items = sentences[language]!;
      expect(items.length, greaterThanOrEqualTo(20));
      for (final item in items) {
        final base = [...item.fragments]..sort();
        expect(item.fragments.length, inInclusiveRange(3, 6));
        expect(item.fragments.toSet(), hasLength(item.fragments.length));
        for (final order in item.orders) {
          expect([...order]..sort(), base);
          for (final piece in order) {
            expect(piece, isNotEmpty);
            expect(piece.runes.any((r) => r >= 0x300 && r <= 0x36f), isFalse);
          }
        }
      }
    }
  });

  test('3,000 seeded decks per language start out of order', () {
    for (final language in sentences.languages) {
      for (final tier in SentenceOrderTier.values) {
        for (var seed = 1; seed <= seedsFor(language, 1000); seed++) {
          final deck = SentenceOrderDeck(seed: seed * 131, tier: tier);
          final puzzles = deck.build(language);
          final again = deck.build(language);
          expect(puzzles, hasLength(tier.rounds));
          expect({for (final p in puzzles) p.item}, hasLength(tier.rounds));
          for (final (i, p) in puzzles.indexed) {
            expect(p.shuffled, again[i].shuffled);
            expect([...p.shuffled]..sort(), [...p.item.fragments]..sort());
            expect(p.item.accepts(p.shuffled), isFalse);
          }
        }
      }
    }
  });

  test('any accepted order is graded correct', () {
    final run = SentenceOrderRun(
      SentenceOrderDeck(seed: 61, tier: SentenceOrderTier.advanced),
    );
    expect(run.apply(ContentLanguage.english.action), isTrue);
    for (var round = 0; round < run.roundCount; round++) {
      if (round > 0) expect(run.apply(SentenceOrderRun.advanceAction), isTrue);
      final p = run.puzzle;
      // Use the last accepted order, so alternatives are exercised.
      final target = round == 0 ? p.shuffled : p.item.orders.last;
      final used = <int>{};
      for (final piece in target) {
        final i = [
          for (var k = 0; k < p.shuffled.length; k++)
            if (p.shuffled[k] == piece && !used.contains(k)) k,
        ].first;
        used.add(i);
        expect(run.apply(SentenceOrderRun.pieceAction(i)), isTrue);
      }
      expect(run.apply(SentenceOrderRun.checkAction), isTrue);
      expect(run.correct, round != 0);
    }
    expect(run.points, 90);
  });
}
