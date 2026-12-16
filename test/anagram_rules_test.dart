import 'package:characters/characters.dart';
import 'package:cognivia/games/language/anagram_rules.dart';
import 'package:cognivia/games/language/word_builder_rules.dart';
import 'package:flutter_test/flutter_test.dart';

import 'language_seeds.dart';

void main() {
  test(
    '6,000 bilingual decks expose scrambled racks and every matching word',
    () {
      for (final language in WordBoard.languages) {
        final lexicon = WordBoard.lexicon(language);
        final index = <String, Set<String>>{};
        for (final word in lexicon) {
          (index[_key(word)] ??= {}).add(word);
        }
        for (final tier in AnagramTier.values) {
          for (var seed = 1; seed <= seedsFor(language, 1000); seed++) {
            final deck = AnagramDeck(
              seed: seed,
              tier: tier,
              language: language,
            );
            expect(deck.puzzles.length, tier.rounds);
            final again = AnagramDeck(
              seed: seed,
              tier: tier,
              language: language,
            );
            final signatures = <String>{};
            for (final (position, puzzle) in deck.puzzles.indexed) {
              expect(puzzle.tiles, again.puzzles[position].tiles);
              final tray = puzzle.tiles.join();
              expect(signatures.add(_key(tray)), isTrue);
              expect(puzzle.answers, index[_key(tray)]);
              expect(lexicon, isNot(contains(tray)));
              expect(
                puzzle.tiles.length,
                inInclusiveRange(
                  tier.minimum(language),
                  tier.maximum(language),
                ),
              );
            }
            if (tier == AnagramTier.standard) {
              expect(
                deck.puzzles.any((puzzle) => puzzle.answers.length > 1),
                isTrue,
              );
            }
          }
        }
      }
    },
  );

  test(
    'every intended answer grades correctly and tile edits are reversible',
    () {
      for (final language in WordBoard.languages) {
        final deck = AnagramDeck.practice(language);
        for (final word in deck.puzzles.single.answers) {
          final run = AnagramRun(deck);
          expect(run.apply('s'), isFalse);
          expect(run.apply('-'), isFalse);
          expect(run.apply('0'), isTrue);
          expect(run.apply('0'), isTrue);
          expect(run.selected, isEmpty);
          expect(run.apply('0'), isTrue);
          expect(run.apply('c'), isTrue);
          expect(run.apply('c'), isFalse);
          for (final letter in word.characters) {
            final slot = run.puzzle.tiles.indexed
                .firstWhere(
                  (entry) =>
                      entry.$2 == letter && !run.selected.contains(entry.$1),
                )
                .$1;
            expect(run.apply(slot.toString()), isTrue);
          }
          expect(run.word, word);
          expect(run.apply('s'), isTrue);
          expect(run.points, 100);
          expect(run.apply('s'), isFalse);
          expect(run.apply('0'), isFalse);
          expect(run.apply('-'), isFalse);
        }
      }
    },
  );

  test('invalid seeds and unavailable tile indexes are rejected', () {
    expect(
      () => AnagramDeck(
        seed: 0,
        tier: AnagramTier.starter,
        language: WordLanguage.english,
      ),
      throwsRangeError,
    );
    final run = AnagramRun(AnagramDeck.practice(WordLanguage.english));
    expect(run.canApply('7'), isFalse);
    expect(run.canApply(''), isFalse);
    expect(run.canApply('01'), isFalse);
    for (var index = 0; index < run.puzzle.tiles.length; index++) {
      expect(run.apply(index.toString()), isTrue);
    }
    expect(run.apply('s'), isTrue);
    expect(run.complete, isTrue);
    expect(run.correct, isFalse);
    expect(run.points, 0);
  });
}

String _key(String word) => (word.characters.toList()..sort()).join('|');
