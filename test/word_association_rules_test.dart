import 'package:cognivia/games/language/word_association_rules.dart';
import 'package:flutter_test/flutter_test.dart';

import 'language_seeds.dart';

void main() {
  test('content relations are unambiguous and normalised', () {
    for (final language in associations.languages) {
      final facts = associations[language]!;
      expect(facts.length, greaterThanOrEqualTo(30));
      final relations = {for (final f in facts) f.relation};
      expect(relations, hasLength(5));
      for (final relation in relations) {
        final group = [
          for (final f in facts)
            if (f.relation == relation) f,
        ];
        expect(group.length, greaterThanOrEqualTo(6));
        expect({for (final f in group) f.word}, hasLength(group.length));
        expect({for (final f in group) f.answer}, hasLength(group.length));
        expect({for (final f in group) f.phrase}, hasLength(1));
      }
      for (final f in facts) {
        for (final text in [f.word, f.answer, f.phrase]) {
          expect(text, isNotEmpty);
          expect(text.runes.any((r) => r >= 0x300 && r <= 0x36f), isFalse);
        }
      }
    }
  });

  test('3,000 seeded decks per language offer one stated answer', () {
    for (final language in associations.languages) {
      final facts = associations[language]!;
      for (final tier in WordAssociationTier.values) {
        for (var seed = 1; seed <= seedsFor(language, 1000); seed++) {
          final deck = WordAssociationDeck(seed: seed * 137, tier: tier);
          final questions = deck.build(language);
          final again = deck.build(language);
          expect(questions, hasLength(tier.rounds));
          expect({for (final q in questions) q.fact}, hasLength(tier.rounds));
          for (final (i, q) in questions.indexed) {
            expect(q.choices, again[i].choices);
            expect(q.choices, hasLength(tier.choices));
            expect(q.choices.toSet(), hasLength(tier.choices));
            final fitting = [
              for (final c in q.choices)
                if (facts.any(
                  (f) =>
                      f.relation == q.fact.relation &&
                      f.word == q.fact.word &&
                      f.answer == c,
                ))
                  c,
            ];
            expect(fitting, [q.fact.answer]);
            final sameRelation = {
              for (final f in facts)
                if (f.relation == q.fact.relation) f.answer,
            };
            expect(q.choices.every(sameRelation.contains), isTrue);
          }
        }
      }
    }
  });

  test('the language is the first replayed action', () {
    final run = WordAssociationRun(
      WordAssociationDeck(seed: 61, tier: WordAssociationTier.advanced),
    );
    expect(run.apply(ContentLanguage.english.action), isTrue);
    for (var round = 0; round < run.roundCount; round++) {
      if (round > 0) expect(run.apply(LanguageChoiceRun.advanceAction), isTrue);
      final answer = run.puzzle.answerIndex;
      final choice = round == 0
          ? (answer + 1) % run.puzzle.optionCount
          : answer;
      expect(run.apply(LanguageChoiceRun.answerAction(choice)), isTrue);
    }
    expect(run.points, 92);
  });
}
