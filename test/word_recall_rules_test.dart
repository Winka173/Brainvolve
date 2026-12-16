import 'package:characters/characters.dart';
import 'package:cognivia/games/language/word_builder_rules.dart';
import 'package:cognivia/games/memory/word_recall_rules.dart';
import 'package:flutter_test/flutter_test.dart';

import 'language_seeds.dart';

void main() {
  test(
    '6,000 bilingual decks use deterministic unique prompts from their own lexicon',
    () {
      for (final language in WordBoard.languages) {
        for (final tier in WordRecallTier.values) {
          for (var seed = 1; seed <= seedsFor(language, 1000); seed++) {
            final deck = WordRecallDeck(
              seed: seed,
              tier: tier,
              language: language,
            );
            final again = WordRecallDeck(
              seed: seed,
              tier: tier,
              language: language,
            );
            expect(deck.rounds, again.rounds);
            expect(deck.rounds, hasLength(tier.rounds));
            for (final round in deck.rounds) {
              final sizes = <String, int>{};
              for (final word in round) {
                sizes.update(
                  word.characters.first,
                  (value) => value + 1,
                  ifAbsent: () => 1,
                );
              }
              expect(
                sizes.values.where((value) => value >= 2).length,
                greaterThanOrEqualTo(tier.similarPairs),
              );
            }
            final words = deck.rounds.expand((round) => round).toList();
            expect(words, hasLength(tier.rounds * tier.words));
            expect(words.toSet(), hasLength(words.length));
            expect(
              words.map((word) => RecallSpelling.key(word, language)).toSet(),
              hasLength(words.length),
            );
            expect(WordBoard.lexicon(language).containsAll(words), isTrue);
          }
        }
      }
    },
  );

  test(
    'recall accepts Vietnamese canonical variants and preserves accent differences',
    () {
      const language = WordLanguage.vietnamese;
      final run = WordRecallRun(WordRecallDeck.practice(language));
      expect(run.apply('lúa'), isFalse);
      expect(run.apply(WordRecallRun.hideAction), isTrue);
      expect(run.apply(WordRecallRun.beginAction), isTrue);
      expect(RecallSpelling.clean(' Me\u0300O ', language), 'me\u0300o');
      expect(run.apply('me\u0300o'), isTrue);
      expect(run.apply('mèo'), isFalse);
      expect(run.apply('lua'), isTrue);
      expect(run.apply('thuye\u0302\u0300n'), isTrue);
      expect(run.apply(WordRecallRun.finishAction), isTrue);
      expect(run.recalled, {'mèo', 'thuyền'});
      expect(run.points, 67);
      expect(RecallSpelling.clean('hai từ', language), isNull);
      expect(RecallSpelling.clean('m\u0300eo', language), isNull);
      expect(
        RecallSpelling.clean('encyclopedia', WordLanguage.english),
        isNull,
      );
    },
  );
}
