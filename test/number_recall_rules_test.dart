import 'package:cognivia/games/memory/number_recall_rules.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test(
    '3,000 decks verify bounded distinct digit strings and real leading zeros',
    () {
      for (final tier in NumberRecallTier.values) {
        for (var seed = 1; seed <= 1000; seed++) {
          final deck = NumberRecallDeck(seed: seed, tier: tier);
          final regenerated = NumberRecallDeck(seed: seed, tier: tier);
          expect(deck.strings, regenerated.strings);
          expect(deck.strings.toSet(), hasLength(tier.rounds));
          expect(deck.strings.any((digits) => digits.startsWith('0')), isTrue);
          expect(deck.exposure.inMilliseconds, tier.exposureMs);
          for (final digits in deck.strings) {
            expect(digits, matches(RegExp(r'^[0-9]+$')));
            expect(
              digits.length,
              inInclusiveRange(tier.shortest, tier.longest),
            );
            final groups = NumberRecallDeck.groups(digits);
            expect(groups.join(), digits);
            expect(groups.length, digits.length <= 6 ? 2 : 3);
            expect(groups.every((group) => group.length >= 2), isTrue);
          }
        }
      }
    },
  );

  test('the zero is a position, with exact length and per-digit credit', () {
    final practice = NumberRecallDeck.practice();
    expect(practice.strings.single, '0472');
    final wrong = NumberRecallRun(practice);
    expect(wrong.apply('0472'), isFalse);
    expect(wrong.apply(NumberRecallRun.hideAction), isTrue);
    expect(wrong.apply('472'), isFalse);
    expect(wrong.apply('0472 '), isFalse);
    expect(wrong.apply('0-72'), isFalse);
    expect(wrong.apply('0473'), isTrue);
    expect(wrong.currentHits, 3);
    expect(wrong.points, 75);
    expect(wrong.perfect, 0);
    expect(wrong.apply('0472'), isFalse);

    final perfect = NumberRecallRun(practice);
    expect(perfect.apply(NumberRecallRun.hideAction), isTrue);
    expect(perfect.apply('0472'), isTrue);
    expect(perfect.answer, '0472');
    expect(perfect.perfect, 1);
    expect(perfect.complete, isTrue);
    expect(perfect.points, 100);
  });

  test('a new round has fresh exposure and one durable grade', () {
    final deck = NumberRecallDeck(seed: 17, tier: NumberRecallTier.standard);
    final run = NumberRecallRun(deck);
    expect(
      () => NumberRecallDeck(seed: -1, tier: NumberRecallTier.standard),
      throwsRangeError,
    );
    for (final digits in deck.strings) {
      expect(run.digits, digits);
      expect(run.answer, isNull);
      expect(run.apply(NumberRecallRun.advanceAction), isFalse);
      expect(run.apply(NumberRecallRun.hideAction), isTrue);
      expect(run.apply(NumberRecallRun.hideAction), isFalse);
      expect(run.apply(digits), isTrue);
      if (!run.complete) {
        expect(run.apply(NumberRecallRun.advanceAction), isTrue);
      }
    }
    expect(run.hits, run.opportunities);
    expect(run.perfect, run.roundCount);
  });
}
