import 'package:cognivia/games/framework/cue_recall_run.dart';
import 'package:cognivia/games/language/word_builder_rules.dart';
import 'package:cognivia/games/memory/story_recall_rules.dart';
import 'package:flutter_test/flutter_test.dart';

import 'language_seeds.dart';

void main() {
  test(
    'each localized story supports every question with one textual fact',
    () {
      for (final language in StoryRecallDeck.languages) {
        for (final tier in StoryRecallTier.values) {
          for (var seed = 1; seed <= seedsFor(language, 1000); seed++) {
            final deck = StoryRecallDeck(
              seed: seed,
              tier: tier,
              language: language,
            );
            expect(deck.rounds.length, tier.rounds);
            expect(
              deck.rounds.map((story) => story.title).toSet(),
              hasLength(tier.rounds),
            );
            for (final story in deck.rounds) {
              expect(story.paragraphs, hasLength(tier.depth));
              expect(story.questions, hasLength(tier.depth));
              for (final (index, question) in story.questions.indexed) {
                final source = story.paragraphs[question.paragraph];
                final solution = question.options[question.answer];
                expect(
                  question.options.toSet(),
                  hasLength(question.options.length),
                );
                expect(source.toLowerCase(), contains(solution.toLowerCase()));
                expect(question.paragraph, index);
                for (final distractor in question.options.where(
                  (text) => text != solution,
                )) {
                  expect(
                    story.paragraphs.join(' ').toLowerCase(),
                    isNot(contains(distractor.toLowerCase())),
                  );
                }
              }
            }
          }
        }
      }
    },
  );

  test(
    'the passage stays hidden after delay and only the question answer is graded',
    () {
      final run = StoryRecallRun(
        StoryRecallDeck.practice(WordLanguage.vietnamese),
      );
      expect(run.apply('0'), isFalse);
      expect(run.apply(StoryRecallRun.hideAction), isTrue);
      expect(run.apply('0'), isFalse);
      expect(run.apply(StoryRecallRun.askAction), isTrue);
      expect(run.apply(StoryRecallRun.askAction), isFalse);
      final correct = run.current.answer;
      expect(run.apply('$correct'), isTrue);
      expect(run.apply('$correct'), isFalse);
      expect(run.points, 100);
      expect(run.complete, isTrue);
      expect(run.apply(CueRecallRun.advanceAction), isFalse);
    },
  );
}
