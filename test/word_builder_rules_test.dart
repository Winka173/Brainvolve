import 'package:characters/characters.dart';
import 'package:cognivia/games/language/word_builder_rules.dart';
import 'package:flutter_test/flutter_test.dart';

import 'language_seeds.dart';

void main() {
  bool fits(String word, List<String> tiles) {
    final remaining = tiles.toList();
    for (final letter in word.characters) {
      if (!remaining.remove(letter)) return false;
    }
    return true;
  }

  List<int> select(String word, List<String> tiles) {
    final used = <int>{};
    return [
      for (final letter in word.characters)
        tiles.indexed
            .firstWhere((tile) => tile.$2 == letter && used.add(tile.$1))
            .$1,
    ];
  }

  test(
    '3,000 seeds per locale produce solvable boards with an independent tile oracle',
    () {
      for (final language in WordBoard.languages) {
        for (final tier in WordTier.values) {
          final racks = <String>{};
          for (var seed = 1; seed <= seedsFor(language, 1000); seed++) {
            final board = WordBoard.generate(
              seed: seed,
              tier: tier,
              language: language,
            );
            final replay = WordBoard.generate(
              seed: seed,
              tier: tier,
              language: language,
            );
            expect(board.tiles, replay.tiles);
            expect(board.tiles.length, tier.tiles);
            expect(
              board.tiles.every((tile) => tile.characters.length == 1),
              isTrue,
            );
            expect(board.solutions.length, greaterThanOrEqualTo(tier.goal));
            final solutions = WordBoard.catalogue(language)
                .where(
                  (word) =>
                      word.characters.length >= board.minimum &&
                      fits(word, board.tiles),
                )
                .toSet();
            expect(board.solutions, solutions);
            racks.add((board.tiles.toList()..sort()).join());
          }
          expect(racks.length, greaterThanOrEqualTo(5));
        }
      }
    },
  );

  test(
    'accented letters are exact, reuse and replacement guesses do not count',
    () {
      final chosen =
          List.generate(
            80,
            (index) => WordBoard.generate(
              seed: index + 1,
              tier: WordTier.standard,
              language: WordLanguage.vietnamese,
            ),
          ).firstWhere(
            (board) => board.tiles.any(
              (tile) => tile.runes.any((point) => point > 127),
            ),
          );
      final round = WordRound(chosen);
      final answer = chosen.solutions.firstWhere(
        (word) => word.runes.any((point) => point > 127),
      );
      final indices = select(answer, chosen.tiles);
      expect(
        () => round.submit([indices.first, indices.first]),
        throwsArgumentError,
      );
      expect(round.submit([indices.first]), WordGuess.tooShort);
      expect(round.submit(indices), WordGuess.accepted);
      expect(round.submit(indices), WordGuess.repeated);
      expect(round.words, [answer]);
    },
  );

  test(
    'checkpointing a partial word round scores unique accepted words only',
    () {
      final run = WordRun(
        seed: 8,
        tier: WordTier.starter,
        language: WordLanguage.english,
      );
      final board = run.round.board;
      expect(
        run.round.submit(select(board.solutions.first, board.tiles)),
        WordGuess.accepted,
      );
      run.advance();
      expect(run.found, 1);
      expect(run.answered, 1);
      while (!run.complete) {
        for (final word in run.round.board.solutions.take(run.tier.goal)) {
          run.round.submit(select(word, run.round.board.tiles));
        }
        run.advance();
      }
      expect(run.points, 83);
      expect(() => run.advance(), throwsStateError);
    },
  );
}
