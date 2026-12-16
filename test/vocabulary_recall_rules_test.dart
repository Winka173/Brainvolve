import 'package:cognivia/games/language/vocabulary_recall_rules.dart';
import 'package:flutter_test/flutter_test.dart';

import 'language_seeds.dart';

void main() {
  test('content items are well formed and normalised', () {
    for (final language in definitionItems.languages) {
      final items = definitionItems[language]!;
      expect(items.length, greaterThanOrEqualTo(16));
      expect({for (final i in items) i.sentence}, hasLength(items.length));
      for (final item in items) {
        expect(item.distractors, hasLength(3));
        expect({item.answer, ...item.distractors}, hasLength(4));
        for (final text in [item.sentence, item.answer, ...item.distractors]) {
          expect(text, isNotEmpty);
          expect(text.runes.any((r) => r >= 0x300 && r <= 0x36f), isFalse);
        }
      }
    }
  });

  test('3,000 seeded decks per language offer the answer once', () {
    for (final language in definitionItems.languages) {
      for (final tier in VocabularyRecallTier.values) {
        for (var seed = 1; seed <= seedsFor(language, 1000); seed++) {
          final deck = VocabularyRecallDeck(seed: seed * 127, tier: tier);
          final questions = deck.build(language);
          final again = deck.build(language);
          expect(questions, hasLength(tier.rounds));
          expect({for (final q in questions) q.item}, hasLength(tier.rounds));
          for (final (i, q) in questions.indexed) {
            expect(q.choices, again[i].choices);
            expect(q.choices, hasLength(tier.choices));
            expect(q.choices.where((c) => c == q.item.answer), hasLength(1));
            expect(
              q.choices
                  .where((c) => c != q.item.answer)
                  .every(q.item.distractors.contains),
              isTrue,
            );
          }
        }
      }
    }
  });

  test('the language is the first replayed action', () {
    final run = VocabularyRecallRun(
      VocabularyRecallDeck(seed: 61, tier: VocabularyRecallTier.advanced),
    );
    expect(run.apply(ContentLanguage.vietnamese.action), isTrue);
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
