import 'package:cognivia/games/math/fraction_match_rules.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test(
    '3,000 decks contain distinct rendered labels and exact match quotas',
    () {
      for (final tier in FractionMatchTier.values) {
        for (var seed = 1; seed <= 1000; seed++) {
          final deck = FractionMatchDeck(seed: seed, tier: tier);
          final copy = FractionMatchDeck(seed: seed, tier: tier);
          expect(deck.panels.length, tier.rounds);
          for (final (index, panel) in deck.panels.indexed) {
            final target = panel.target;
            expect(target.denominator, inInclusiveRange(2, tier.denominator));
            expect(target.numerator, greaterThan(0));
            expect(panel.cards.length, tier.cards);
            final fraction = _parse(target.label());
            final labels = <String>{target.label()};
            final matches = <int>{};
            final decimal = <bool>[];
            for (final (slot, card) in panel.cards.indexed) {
              final label = card.label();
              expect(labels.add(label), isTrue);
              expect(label, copy.panels[index].cards[slot].label());
              final (a, b) = _parse(label);
              expect(a * card.denominator, b * card.numerator);
              final equal = a * fraction.$2 == b * fraction.$1;
              if (equal) matches.add(slot);
              if (card.notation == FractionNotation.decimal) {
                expect(
                  card.label(decimalSeparator: ','),
                  label.replaceAll('.', ','),
                );
                decimal.add(equal);
              }
            }
            expect(matches, panel.answers);
            expect(matches.length, tier.matches);
            if (tier == FractionMatchTier.advanced) {
              expect(decimal, unorderedEquals([true, false]));
              expect(
                panel.cards.any(
                  (card) =>
                      card.notation == FractionNotation.mixed &&
                      card.label().contains(' '),
                ),
                isTrue,
              );
            } else {
              expect(decimal, isEmpty);
            }
          }
        }
      }
    },
  );

  test(
    'exact equivalence permits fractions and decimals and distinguishes close values',
    () {
      final run = FractionMatchRun(FractionMatchDeck.practice());
      expect(run.panel.answers, {0, 2});
      expect(run.apply('01'), isFalse);
      expect(run.apply('0'), isTrue);
      expect(run.apply('0'), isTrue);
      expect(run.marked, isEmpty);
      expect(run.apply('2'), isTrue);
      expect(run.apply('1'), isTrue);
      expect(run.apply(FractionMatchRun.checkAction), isTrue);
      expect(run.complete, isTrue);
      expect((run.matches, run.misses, run.extras, run.points), (1, 1, 1, 0));
      expect(run.apply(FractionMatchRun.advanceAction), isFalse);
      expect(const FractionCard(3, 2, FractionNotation.mixed).label(), '1 1/2');
      expect(
        const FractionCard(
          1,
          8,
          FractionNotation.decimal,
        ).label(decimalSeparator: ','),
        '0,125',
      );
    },
  );
}

(int, int) _parse(String label) {
  if (label.contains('.')) {
    final pieces = label.split('.');
    final decimals = pieces[1];
    final scale = switch (decimals.length) {
      1 => 10,
      2 => 100,
      _ => 1000,
    };
    return (int.parse(pieces[0]) * scale + int.parse(decimals), scale);
  }
  final pieces = label.split(' ');
  final ratio = pieces.last.split('/');
  final denominator = ratio.length == 1 ? 1 : int.parse(ratio.last);
  final quotient = pieces.length == 1 ? 0 : int.parse(pieces.first);
  return (quotient * denominator + int.parse(ratio.first), denominator);
}
