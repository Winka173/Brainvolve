import 'package:cognivia/games/language/word_builder_rules.dart';
import 'package:cognivia/games/memory/face_name_rules.dart';
import 'package:flutter_test/flutter_test.dart';

import 'language_seeds.dart';

void main() {
  test(
    '6,000 bilingual decks retain unique and fully matchable identities',
    () {
      for (final language in FaceNameDeck.languages) {
        for (final tier in FaceNameTier.values) {
          for (var seed = 1; seed <= seedsFor(language, 1000); seed++) {
            final deck = FaceNameDeck(
              seed: seed,
              tier: tier,
              language: language,
            );
            final again = FaceNameDeck(
              seed: seed,
              tier: tier,
              language: language,
            );
            expect(deck.puzzles, hasLength(tier.rounds));
            expect(deck.delay.inSeconds, tier.delaySeconds);
            for (final (index, round) in deck.puzzles.indexed) {
              final identities = round.study
                  .map((pair) => pair.portrait.id)
                  .toSet();
              final assigned = round.study.map((pair) => pair.name).toSet();
              expect(identities, hasLength(tier.pairs));
              expect(assigned, hasLength(tier.pairs));
              expect(round.options.toSet(), hasLength(tier.options));
              expect(round.options.toSet().containsAll(assigned), isTrue);
              expect(
                round.query.map((pair) => pair.portrait.id).toSet(),
                identities,
              );
              expect(
                round.query
                    .map((pair) => ('${pair.portrait.id}', pair.name))
                    .toSet(),
                round.study
                    .map((pair) => ('${pair.portrait.id}', pair.name))
                    .toSet(),
              );
              final familyCounts = <PortraitHair, int>{};
              for (final pair in round.study) {
                familyCounts.update(
                  pair.portrait.hair,
                  (count) => count + 1,
                  ifAbsent: () => 1,
                );
              }
              expect(
                familyCounts.values.where((count) => count == 2),
                hasLength(tier.similarPairs),
              );
              expect(familyCounts.values.every((count) => count <= 2), isTrue);
              expect(again.puzzles[index].options, round.options);
              expect(
                again.puzzles[index].query.map((pair) => pair.name),
                round.query.map((pair) => pair.name),
              );
            }
          }
        }
      }
    },
  );

  test('a name can be used once and exact paired assignments earn credit', () {
    final run = FaceNameRun(FaceNameDeck.practice(WordLanguage.vietnamese));
    expect(run.canApply('0'), isFalse);
    expect(run.apply(FaceNameRun.hideAction), isTrue);
    expect(run.apply('0'), isFalse);
    expect(run.apply(FaceNameRun.revealAction), isTrue);
    expect(run.apply(FaceNameRun.submitAction), isFalse);
    final correct = run.puzzle.options.indexOf(run.current.name);
    expect(run.apply('$correct'), isTrue);
    expect(run.apply('$correct'), isFalse);
    expect(run.apply(FaceNameRun.undoAction), isTrue);
    expect(run.apply('$correct'), isTrue);
    final wrong = run.puzzle.options.indexWhere(
      (name) => name != run.current.name && name != run.puzzle.options[correct],
    );
    expect(run.apply('$wrong'), isTrue);
    expect(run.apply(FaceNameRun.submitAction), isTrue);
    expect(run.roundHits, 1);
    expect(run.points, 50);
    expect(run.complete, isTrue);
    expect(run.correct, isFalse);
  });

  test('all query portraits can be matched without consuming a wrong name', () {
    final run = FaceNameRun(
      FaceNameDeck(
        seed: 32,
        tier: FaceNameTier.advanced,
        language: WordLanguage.english,
      ),
    );
    for (var round = 0; round < run.roundCount; round++) {
      expect(run.apply(FaceNameRun.hideAction), isTrue);
      expect(run.apply(FaceNameRun.revealAction), isTrue);
      for (final pair in run.puzzle.query) {
        final slot = run.puzzle.options.indexOf(pair.name);
        expect(run.apply('$slot'), isTrue);
      }
      expect(run.apply(FaceNameRun.submitAction), isTrue);
      if (!run.complete) {
        expect(run.apply(FaceNameRun.advanceAction), isTrue);
      }
    }
    expect(run.points, 100);
  });
}
