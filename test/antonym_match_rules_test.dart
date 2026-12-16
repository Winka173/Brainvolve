import 'package:cognivia/games/language/antonym_match_rules.dart';
import 'package:flutter_test/flutter_test.dart';

import 'language_seeds.dart';

void main() {
  test('content pairs are disjoint, normalised and big enough', () {
    for (final language in antonymPairs.languages) {
      final groups = antonymPairs[language]!;
      expect(groups.length, greaterThanOrEqualTo(40));
      final seen = <String>{};
      for (final group in groups) {
        expect(group.length, greaterThanOrEqualTo(2));
        for (final word in group) {
          expect(word, isNotEmpty);
          // Precomposed letters only: no combining diacritics.
          expect(word.runes.any((r) => r >= 0x300 && r <= 0x36f), isFalse);
          expect(seen.add(word), isTrue, reason: '$word appears twice');
        }
      }
    }
  });

  test(
    '3,000 seeded decks in each language have one opposite per question',
    () {
      for (final language in antonymPairs.languages) {
        final groupOf = <String, int>{
          for (final (i, g) in antonymPairs[language]!.indexed)
            for (final w in g) w: i,
        };
        for (final tier in AntonymMatchTier.values) {
          for (var seed = 1; seed <= seedsFor(language, 1000); seed++) {
            final deck = AntonymMatchDeck(seed: seed * 139, tier: tier);
            final questions = deck.build(language);
            final again = deck.build(language);
            expect(questions, hasLength(tier.rounds));
            expect({
              for (final q in questions) groupOf[q.word],
            }, hasLength(tier.rounds));
            for (final (i, q) in questions.indexed) {
              expect(q.choices, again[i].choices);
              expect(q.choices, hasLength(tier.choices));
              expect(q.choices.toSet(), hasLength(tier.choices));
              expect(q.choices.contains(q.word), isFalse);
              final same = [
                for (final c in q.choices)
                  if (groupOf[c] == groupOf[q.word]) c,
              ];
              expect(same, [q.answer]);
              expect(q.answerIndex, q.choices.indexOf(q.answer));
            }
          }
        }
      }
    },
  );

  test('the language is the first replayed action', () {
    final run = AntonymMatchRun(
      AntonymMatchDeck(seed: 61, tier: AntonymMatchTier.advanced),
    );
    expect(run.language, isNull);
    expect(run.canApply(LanguageChoiceRun.answerAction(0)), isFalse);
    expect(run.apply(ContentLanguage.vietnamese.action), isTrue);
    expect(run.language, ContentLanguage.vietnamese);
    expect(run.canApply(ContentLanguage.english.action), isFalse);
    for (var round = 0; round < run.roundCount; round++) {
      if (round > 0) expect(run.apply(LanguageChoiceRun.advanceAction), isTrue);
      final answer = run.puzzle.answerIndex;
      final choice = round == 0
          ? (answer + 1) % run.puzzle.optionCount
          : answer;
      expect(run.apply(LanguageChoiceRun.answerAction(choice)), isTrue);
      expect(run.correct, round != 0);
    }
    expect(run.points, 92);
  });
}
