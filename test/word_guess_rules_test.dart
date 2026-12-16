import 'package:characters/characters.dart';
import 'package:cognivia/games/framework/seeded_random.dart';
import 'package:cognivia/games/language/word_builder_rules.dart';
import 'package:cognivia/games/language/word_guess_rules.dart';
import 'package:flutter_test/flutter_test.dart';

import 'language_seeds.dart';

/// Independent oracle for letter colours: count answer letters, take exact
/// matches out first, then hand out "elsewhere" left to right.
List<LetterMark> _oracle(String guess, String answer) {
  final g = guess.characters.toList(), a = answer.characters.toList();
  final out = <LetterMark>[];
  final pool = <String>[
    for (var i = 0; i < a.length; i++)
      if (g[i] != a[i]) a[i],
  ];
  for (var i = 0; i < g.length; i++) {
    if (g[i] == a[i]) {
      out.add(LetterMark.correct);
    } else if (pool.remove(g[i])) {
      out.add(LetterMark.present);
    } else {
      out.add(LetterMark.absent);
    }
  }
  return out;
}

void main() {
  test('answers come only from the everyday word list', () {
    for (final language in WordBoard.languages) {
      for (final tier in WordGuessTier.values) {
        for (var seed = 1; seed <= seedsFor(language, 200); seed++) {
          final deck = WordGuessDeck(
            seed: seed,
            tier: tier,
            language: language,
          );
          for (final a in deck.answers) {
            expect(WordBoard.commonWords(language), contains(a));
          }
        }
      }
    }
  });

  test('letter marks match the oracle, including repeated letters', () {
    expect(
      markGuess('speed'.characters.toList(), 'abide'.characters.toList()),
      [
        LetterMark.absent,
        LetterMark.absent,
        LetterMark.present,
        LetterMark.absent,
        LetterMark.present,
      ],
    );
    final random = SeededRandom(5);
    const letters = 'aabce';
    for (var i = 0; i < 20000; i++) {
      String word() =>
          List.generate(5, (_) => letters[random.next(letters.length)]).join();
      final g = word(), a = word();
      expect(
        markGuess(g.characters.toList(), a.characters.toList()),
        _oracle(g, a),
        reason: '$g vs $a',
      );
    }
  });

  test('decks draw distinct lexicon words of the tier length', () {
    for (final language in WordBoard.languages) {
      final lexicon = WordBoard.lexicon(language);
      for (final tier in WordGuessTier.values) {
        for (var seed = 1; seed <= seedsFor(language, 500); seed++) {
          final deck = WordGuessDeck(
            seed: seed,
            tier: tier,
            language: language,
          );
          expect(deck.answers, hasLength(tier.rounds));
          expect(deck.answers.toSet(), hasLength(tier.rounds));
          for (final answer in deck.answers) {
            expect(lexicon, contains(answer));
            expect(answer.characters.length, tier.length(language));
            expect(deck.keyboard, containsAll(answer.characters.toSet()));
          }
        }
      }
    }
  });

  test('solving on the first guess scores 100 and missing scores 0', () {
    for (final language in WordBoard.languages) {
      final deck = WordGuessDeck.practice(language);
      final win = WordGuessRun(deck, 6);
      for (final letter in deck.answers.single.characters) {
        expect(win.apply(letter), isTrue);
      }
      expect(win.canApply(deck.keyboard.first), isFalse);
      expect(win.apply(WordGuessRun.submitAction), isTrue);
      expect(win.complete, isTrue);
      expect(win.points, 100);

      final miss = WordGuessRun(deck, 2);
      final wrong = deck.keyboard.firstWhere(
        (l) => !deck.answers.single.characters.contains(l),
      );
      for (var row = 0; row < 2; row++) {
        for (var i = 0; i < deck.length; i++) {
          miss.apply(wrong);
        }
        expect(miss.apply(WordGuessRun.deleteAction), isTrue);
        expect(miss.canApply(WordGuessRun.submitAction), isFalse);
        miss.apply(wrong);
        miss.apply(WordGuessRun.submitAction);
      }
      expect(miss.complete, isTrue);
      expect(miss.solved, isFalse);
      expect(miss.points, 0);
      expect(miss.keyMarks[wrong], LetterMark.absent);
    }
  });

  test('a word found on the last guess is worth half', () {
    final deck = WordGuessDeck.practice(WordLanguage.english);
    final run = WordGuessRun(deck, 3);
    for (final word in ['dog', 'pig', 'cat']) {
      for (final l in word.characters) {
        run.apply(l);
      }
      run.apply(WordGuessRun.submitAction);
    }
    expect(run.results, [3]);
    expect(run.points, 50);
  });
}
